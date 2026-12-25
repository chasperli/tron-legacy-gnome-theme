#!/usr/bin/env bash
# Load the color schemes in Vim, Neovim and GtkSourceView.
set -euo pipefail
cd "$(dirname "$0")/.."

result="$(mktemp)"
trap 'rm -f "$result"' EXIT

expect() { [[ "$2" == "$3" ]] || { echo "FAIL $1: $2" >&2; exit 1; }; echo "ok   $1"; }

vim -Nes -u NONE -c "set rtp^=$PWD/vim" -c "colorscheme tron_legacy" \
    -c "call writefile([g:colors_name], '$result')" -c "qa!" || true
expect "Vim" "$(cat "$result")" "tron_legacy"

: > "$result"
nvim --headless -u NONE -c "set rtp^=$PWD/nvim" -c "colorscheme tron_legacy" \
    -c "call writefile([g:colors_name], '$result')" -c "qa!"
expect "Neovim" "$(cat "$result")" "tron_legacy"

expect "GtkSourceView" "$(python3 - <<'PY'
import gi
gi.require_version("GtkSource", "5")
from gi.repository import GtkSource
manager = GtkSource.StyleSchemeManager()
manager.set_search_path(["gtksourceview"])
scheme = manager.get_scheme("tron-legacy")
print(scheme.get_name() if scheme else "not loaded")
PY
)" "Tron Legacy"
