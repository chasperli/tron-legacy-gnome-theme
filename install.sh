#!/usr/bin/env bash
# Tron Legacy GNOME Theme installer. Installs for the current user only.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/tron-legacy"

THEME="$HOME/.themes/TronLegacy"
ICONS="$DATA/icons/TronLegacy"
CURSORS="$DATA/icons/TronLegacy_cursors"
WALLPAPERS="$DATA/backgrounds/tron-legacy"
WALLPAPER_XML="$DATA/gnome-background-properties/tron-legacy.xml"
SOURCEVIEW="$DATA/gtksourceview-5/styles/tron-legacy.xml"
PTYXIS="$DATA/org.gnome.Ptyxis/palettes/tron-legacy.palette"
VIM="$HOME/.vim/colors/tron_legacy.vim"
NVIM="$CONFIG/nvim/colors/tron_legacy.lua"
GTK4="$CONFIG/gtk-4.0/gtk.css"
EXT_UUID="tron-container-monitor@tron-legacy"
EXT_DIR="$DATA/gnome-shell/extensions/$EXT_UUID"
USER_THEME="user-theme@gnome-shell-extensions.gcampax.github.com"
MARKER="Tron Legacy: shared GTK 4 / libadwaita part"

INTERFACE=org.gnome.desktop.interface
BACKGROUND=org.gnome.desktop.background

info() { printf '\033[36m::\033[0m %s\n' "$*"; }
warn() { printf '\033[33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31mxx\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<USAGE
Usage: ./install.sh [option]

  (none)        Copy the theme files, change no settings
  --apply       Copy the files and activate the theme
  --uninstall   Restore the previous settings and remove the files
  --help        Show this help
USAGE
}

# Replace directory $2 with a copy of $1
copy_dir() {
    rm -rf "$2"
    mkdir -p "$(dirname "$2")"
    cp -a "$1" "$2"
}

copy_file() {
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
}

# Print the VS Code extension folders that exist
vscode_dirs() {
    local dir
    for dir in "$HOME/.vscode/extensions" "$HOME/.vscode-oss/extensions"; do
        if [[ -d "$dir" ]]; then echo "$dir/tron-legacy-theme"; fi
    done
}

install_files() {
    local dir
    info "Shell and GTK theme"
    copy_dir "$SRC/gtk/TronLegacy" "$THEME"
    cp -a "$SRC/gnome-shell" "$THEME/gnome-shell"

    info "Icons"
    copy_dir "$SRC/icons/TronLegacy" "$ICONS"

    info "Cursors"
    copy_dir "$SRC/cursors/TronLegacy_cursors" "$CURSORS"
    if ! python3 "$SRC/cursors/generate-cursors.py" --xcursor "$CURSORS"; then
        warn "Cursors skipped: python3 and librsvg are required"
        rm -rf "$CURSORS"
    fi

    info "Wallpapers"
    mkdir -p "$WALLPAPERS" "$(dirname "$WALLPAPER_XML")"
    cp "$SRC"/wallpaper/*.svg "$WALLPAPERS/"
    sed "s|@DIR@|$WALLPAPERS|g" "$SRC/wallpaper/tron-legacy.xml.in" > "$WALLPAPER_XML"

    info "Terminal and editor colors"
    copy_file "$SRC/gtksourceview/tron-legacy.xml" "$SOURCEVIEW"
    copy_file "$SRC/terminal/tron-legacy.palette" "$PTYXIS"
    copy_file "$SRC/vim/colors/tron_legacy.vim" "$VIM"
    copy_file "$SRC/nvim/colors/tron_legacy.lua" "$NVIM"
    while read -r dir; do
        copy_dir "$SRC/vscode/tron-legacy" "$dir"
    done < <(vscode_dirs)

    info "Container monitor extension"
    copy_dir "$SRC/extension/$EXT_UUID" "$EXT_DIR"
}

# ── Settings ────────────────────────────────────────────────────────────────
has_key() { gsettings writable "$1" "$2" >/dev/null 2>&1; }

# set_key SCHEMA KEY VALUE: remember the old value once, then set the new one
set_key() {
    has_key "$1" "$2" || return 0
    if ! grep -qs "^$1 $2 " "$STATE/settings"; then
        echo "$1 $2 $(gsettings get "$1" "$2")" >> "$STATE/settings"
    fi
    gsettings set "$1" "$2" "$3"
}

restore_settings() {
    local schema key value
    [[ -f "$STATE/settings" ]] || return 0
    while read -r schema key value; do
        if has_key "$schema" "$key"; then gsettings set "$schema" "$key" "$value"; fi
    done < "$STATE/settings"
    rm "$STATE/settings"
}

apply_theme() {
    command -v gsettings >/dev/null || die "gsettings not found. The files are installed, but not activated."
    mkdir -p "$STATE"

    info "Activating the theme"
    set_key $INTERFACE color-scheme "'prefer-dark'"
    set_key $INTERFACE accent-color "'teal'"
    set_key $INTERFACE gtk-theme "'TronLegacy'"
    set_key $INTERFACE icon-theme "'TronLegacy'"
    if [[ -d "$CURSORS" ]]; then set_key $INTERFACE cursor-theme "'TronLegacy_cursors'"; fi
    set_key $BACKGROUND picture-uri "'file://$WALLPAPERS/tron-legacy-grid.svg'"
    set_key $BACKGROUND picture-uri-dark "'file://$WALLPAPERS/tron-legacy-grid.svg'"
    set_key $BACKGROUND primary-color "'#050A0E'"
    set_key org.gnome.TextEditor style-scheme "'tron-legacy'"

    info "libadwaita colors ($GTK4)"
    if [[ -e "$GTK4" || -L "$GTK4" ]] && ! grep -qs "$MARKER" "$GTK4"; then
        [[ ! -e "$STATE/gtk4.css" && ! -L "$STATE/gtk4.css" ]] || die "Backup $STATE/gtk4.css already exists, not overwriting it"
        mv "$GTK4" "$STATE/gtk4.css"
        info "Your previous file was moved to $STATE/gtk4.css"
    fi
    copy_file "$SRC/gtk/TronLegacy/gtk-4.0/tron.css" "$GTK4"

    if command -v gnome-extensions >/dev/null; then
        info "Shell theme"
        if gnome-extensions enable "$USER_THEME" 2>/dev/null; then
            # The schema of a per-user copy of User Themes is not in the default path
            local schemas="$DATA/gnome-shell/extensions/$USER_THEME/schemas"
            if [[ -d "$schemas" ]]; then export GSETTINGS_SCHEMA_DIR="$schemas"; fi
            set_key org.gnome.shell.extensions.user-theme name "'TronLegacy'"
        else
            warn "User Themes extension not found, Shell theme not activated:"
            warn "https://extensions.gnome.org/extension/19/user-themes/"
        fi
    fi
    info "Done. Log out and back in to load everything."
}

uninstall() {
    local dir schemas="$DATA/gnome-shell/extensions/$USER_THEME/schemas"
    if [[ -d "$schemas" ]]; then export GSETTINGS_SCHEMA_DIR="$schemas"; fi
    if command -v gsettings >/dev/null; then
        info "Restoring settings"
        restore_settings
    fi
    if command -v gnome-extensions >/dev/null; then
        gnome-extensions disable "$EXT_UUID" 2>/dev/null || true
    fi
    if grep -qs "$MARKER" "$GTK4"; then rm "$GTK4"; fi
    if [[ -e "$STATE/gtk4.css" || -L "$STATE/gtk4.css" ]]; then
        if [[ -e "$GTK4" ]]; then
            warn "$GTK4 has changed, your backup stays at $STATE/gtk4.css"
        else
            mv "$STATE/gtk4.css" "$GTK4"
        fi
    fi

    info "Removing files"
    rm -rf "$THEME" "$ICONS" "$CURSORS" "$WALLPAPERS" "$EXT_DIR"
    rm -f "$WALLPAPER_XML" "$SOURCEVIEW" "$PTYXIS" "$VIM" "$NVIM"
    while read -r dir; do rm -rf "$dir"; done < <(vscode_dirs)
    rmdir "$STATE" 2>/dev/null || true
    info "Done"
}

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not as root"
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1:-}" in
    "")          install_files; info "Files installed. Run ./install.sh --apply to activate the theme." ;;
    --apply)     install_files; apply_theme ;;
    --uninstall) uninstall ;;
    --help|-h)   usage ;;
    *)           usage >&2; exit 2 ;;
esac
