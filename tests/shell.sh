#!/usr/bin/env bash
# Start a real, headless GNOME Shell with the theme and check what it reports.
# Changes the system it runs on, so it only runs as root inside a container.
#
#   tests/shell.sh [output directory for screenshots and the Shell log]
set -euo pipefail

TESTS="$(cd "$(dirname "$0")" && pwd)"
UUID=tron-container-monitor@tron-legacy

if [[ "${1:-}" != --inside ]]; then
    [[ $EUID -eq 0 && ( -e /.dockerenv || -e /run/.containerenv ) ]] || {
        echo "Run this as root inside a container" >&2; exit 2; }
    out="$(realpath -m "${1:-/tmp/tron-shell}")"
    id tron &>/dev/null || useradd -m tron
    install -d -o tron "$out"
    install -d -o tron -m 700 /run/tron
    install -m 755 "$TESTS/fixtures/podman" /usr/local/bin/podman
    mkdir -p /run/dbus
    [[ -S /run/dbus/system_bus_socket ]] || dbus-daemon --system --fork
    python3 -m dbusmock --system --template logind &> /dev/null &
    trap 'kill %1 2>/dev/null || true' EXIT
    timeout 90 runuser -u tron -- env -i PATH="$PATH" HOME=/home/tron LANG=C.UTF-8 \
        XDG_RUNTIME_DIR=/run/tron XDG_CURRENT_DESKTOP=GNOME LIBGL_ALWAYS_SOFTWARE=1 \
        dbus-run-session -- bash "$TESTS/shell.sh" --inside "$out" 2> "$out/session.log" || {
            code=$?; tail -n 20 "$out/session.log" >&2; exit $code; }
    exit
fi

OUT="$2"
LOG="$OUT/gnome-shell.log"
failed=0

expect() {
    if [[ "$2" == "$3" ]]; then echo "ok   $1"; else echo "FAIL $1: expected $3, got $2"; failed=1; fi
}
# Run JavaScript in the Shell. Prints (true, 'result') or (false, 'error').
js() {
    gdbus call --session -d org.gnome.Shell -o /org/gnome/Shell -m org.gnome.Shell.Eval "$1"
}
run() {
    local result
    result="$(js "$1")"
    [[ "$result" == "(true,"* ]] || { echo "FAIL $1: $result"; failed=1; }
}
shot() {
    sleep 1
    gdbus call --session -d org.gnome.Shell.Screenshot -o /org/gnome/Shell/Screenshot \
        -m org.gnome.Shell.Screenshot.Screenshot false false "$OUT/$1.png" > /dev/null
    [[ -s "$OUT/$1.png" ]] || { echo "FAIL screenshot $1"; failed=1; }
}

cd "$HOME"
"$TESTS/../install.sh" > /dev/null
gsettings set org.gnome.shell welcome-dialog-last-shown-version 999
gsettings set org.gnome.shell disable-user-extensions false

gnome-shell --headless --unsafe-mode --virtual-monitor 1280x800 &> "$LOG" &
shell_pid=$!
for _ in {1..60}; do
    if [[ "$(js 1 2>/dev/null)" == "(true,"* ]]; then break; fi
    kill -0 $shell_pid 2>/dev/null || { cat "$LOG"; echo "FAIL GNOME Shell did not start"; exit 1; }
    sleep 0.5
done
gnome-shell --version

"$TESTS/../install.sh" --apply > /dev/null
gnome-extensions enable $UUID
sleep 2

expect "Shell theme selected" "$(gsettings get org.gnome.shell.extensions.user-theme name)" "'TronLegacy'"
# Inactive with a state of OUT OF DATE means: test the new GNOME version and
# add it to shell-version in metadata.json
expect "extension state" "$(gnome-extensions info $UUID | sed -n 's/^ *State: //p')" "ACTIVE"
expect "containers listed" \
    "$(js "Main.panel.statusArea['$UUID']._section.numMenuItems")" "(true, '4')"

run 'Main.messageTray.getSources().forEach(source => source.destroy())'
run 'Main.overview.show()'; shot overview
run 'Main.overview.dash.showAppsButton.checked = true'; shot apps
run 'Main.overview.hide()'; shot desktop
# Checked here because the top bar is transparent in the overview
expect "Shell theme applied" \
    "$(js 'const c = Main.panel.get_theme_node().get_background_color(); [c.red, c.green, c.blue].join(",")')" \
    "(true, '\"5,10,14\"')"
run 'Main.panel.statusArea.quickSettings.menu.open()'; shot quick-settings
run 'Main.panel.statusArea.quickSettings.menu.close()'
run 'Main.notify("Program online", "Welcome to the Grid")'
run 'Main.panel.statusArea.dateMenu.menu.open()'; shot calendar
run 'Main.panel.statusArea.dateMenu.menu.close()'
run "Main.panel.statusArea['$UUID'].menu.open()"; shot container-monitor
run "Main.panel.statusArea['$UUID'].menu.close()"
run 'Main.openRunDialog()'; shot run-dialog

gnome-extensions disable $UUID
sleep 1
expect "extension disabled" "$(gnome-extensions info $UUID | sed -n 's/^ *State: //p')" "INACTIVE"
kill $shell_pid
wait $shell_pid || true

# Messages about services missing in the container are expected, these are not
if grep -nE "JS ERROR|$UUID|TronLegacy.*(rror|arning)|[Pp]arsing.*(css|stylesheet)|stylesheet.*(rror|fail)" "$LOG" \
        | grep -v 'loading user theme'; then
    echo "FAIL errors in the Shell log"; failed=1
else
    echo "ok   Shell log"
fi

python3 "$TESTS/shell_classes.py" || failed=1
exit $failed
