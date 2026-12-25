#!/usr/bin/env bash
# Install, apply and uninstall in a temporary home, then compare with the start.
# Needs gsettings, the GNOME schemas, dconf, dbus-run-session, python3, librsvg.
set -euo pipefail

if [[ "${1:-}" != --inside ]]; then
    HOME="$(mktemp -d)"
    export HOME
    trap 'rm -rf "$HOME"' EXIT
    # Never touch the real session or the real settings
    unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME
    dbus-run-session -- bash "$0" --inside
    exit
fi

INSTALL="$(cd "$(dirname "$0")/.." && pwd)/install.sh"
INTERFACE=org.gnome.desktop.interface
GTK4="$HOME/.config/gtk-4.0/gtk.css"
CURSORS="$HOME/.local/share/icons/TronLegacy_cursors/cursors"

fail() { echo "FAIL $*" >&2; exit 1; }
expect() { [[ "$2" == "$3" ]] || fail "$1: expected $3, got $2"; echo "ok   $1"; }
# dconf's database changes with every write, its content is compared separately
files() { find "$HOME" \( -type f -o -type l \) ! -path '*/dconf/*' ! -path '*/.cache/*' -exec sha256sum {} + | sort -k2; }

mkdir -p "$(dirname "$GTK4")" "$HOME/.vscode/extensions"
echo "/* mine */" > "$GTK4"
gsettings set $INTERFACE icon-theme "'My Icons'"
gtk_before="$(gsettings get $INTERFACE gtk-theme)"
files_before="$(files)"
settings_before="$(dconf dump /)"

"$INSTALL" > /dev/null
expect "plain install keeps settings" "$(dconf dump /)" "$settings_before"
expect "plain install keeps gtk.css" "$(cat "$GTK4")" "/* mine */"

"$INSTALL" --apply > /dev/null
"$INSTALL" --apply > /dev/null     # a second run must not lose the backup
expect "GTK theme set" "$(gsettings get $INTERFACE gtk-theme)" "'TronLegacy'"
expect "icon theme set" "$(gsettings get $INTERFACE icon-theme)" "'TronLegacy'"
expect "cursor theme set" "$(gsettings get $INTERFACE cursor-theme)" "'TronLegacy_cursors'"
expect "cursor file format" "$(head -c 4 "$CURSORS/default")" "Xcur"
expect "no broken links" "$(find "$HOME" -xtype l)" ""
wallpaper="$(gsettings get org.gnome.desktop.background picture-uri-dark | tr -d \')"
[[ -f "${wallpaper#file://}" ]] || fail "wallpaper $wallpaper does not exist"
while read -r file; do
    [[ -f "$file" ]] || fail "wallpaper list: $file does not exist"
done < <(sed -n 's|.*<filename[^>]*>\(.*\)</filename.*|\1|p' \
    "$HOME/.local/share/gnome-background-properties/tron-legacy.xml")
echo "ok   wallpapers exist"

"$INSTALL" --uninstall > /dev/null
expect "uninstall restores icon theme" "$(gsettings get $INTERFACE icon-theme)" "'My Icons'"
expect "uninstall restores GTK theme" "$(gsettings get $INTERFACE gtk-theme)" "$gtk_before"
expect "uninstall restores all files" "$(files)" "$files_before"

if "$INSTALL" --bogus > /dev/null 2>&1; then fail "unknown option was accepted"; fi
echo "ok   unknown option rejected"
