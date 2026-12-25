#!/usr/bin/env python3
"""Static completeness and consistency checks. Needs only Python.

Run from anywhere:  python3 tests/check.py
"""

import json
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from configparser import ConfigParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UUID = "tron-container-monitor@tron-legacy"
errors = []

REQUIRED_FILES = f"""
LICENSE README.md AGENTS.md CLAUDE.md install.sh
gnome-shell/gnome-shell.css
gtk/TronLegacy/index.theme
gtk/TronLegacy/gtk-3.0/gtk.css
gtk/TronLegacy/gtk-4.0/gtk.css
gtk/TronLegacy/gtk-4.0/tron.css
icons/generate-icons.py icons/TronLegacy/index.theme
cursors/generate-cursors.py cursors/TronLegacy_cursors/index.theme
wallpaper/tron-legacy-grid.svg wallpaper/tron-legacy-clu.svg wallpaper/tron-legacy.xml.in
gtksourceview/tron-legacy.xml
terminal/tron-legacy.palette terminal/gnome-terminal.dconf
vim/colors/tron_legacy.vim nvim/colors/tron_legacy.lua
vscode/tron-legacy/package.json vscode/tron-legacy/themes/tron-legacy-color-theme.json
extension/{UUID}/metadata.json extension/{UUID}/extension.js
extension/{UUID}/stylesheet.css extension/{UUID}/container-symbolic.svg
""".split()

REQUIRED_ICONS = """
folder folder-open folder-documents folder-download folder-music folder-pictures folder-videos
folder-templates folder-publicshare folder-remote user-home user-desktop user-trash user-trash-full
computer drive-harddisk drive-removable-media media-optical
utilities-terminal system-file-manager preferences-system accessories-text-editor web-browser
org.gnome.Nautilus org.gnome.Settings org.gnome.TextEditor org.gnome.Console org.gnome.Ptyxis
org.gnome.SystemMonitor org.gnome.Software
text-x-generic x-office-document x-office-spreadsheet x-office-presentation image-x-generic
video-x-generic audio-x-generic package-x-generic application-x-executable inode-directory unknown
""".split()

# The CSS cursor names, which are what GTK 4 and GNOME Shell ask for
REQUIRED_CURSORS = """
default help pointer context-menu progress wait cell crosshair text vertical-text alias copy no-drop
move not-allowed grab grabbing all-scroll col-resize row-resize n-resize e-resize s-resize w-resize
ne-resize nw-resize se-resize sw-resize ew-resize ns-resize nesw-resize nwse-resize zoom-in zoom-out
""".split()

# Canonical colors that AGENTS.md lists. Editor, terminal and wallpaper files
# need more hues and are not checked.
CLU = {"#FF5A00", "#1E0A0A"}          # source code icons
PALETTE_FILES = {
    "gnome-shell/*.css": set(),
    "gtk/**/*.css": set(),
    "gtksourceview/*.xml": set(),
    "extension/*/*.css": set(),
    "icons/TronLegacy/**/*.svg": CLU,
    "cursors/src/**/*.svg": set(),
}


def error(message):
    errors.append(message)


def read(path):
    return (ROOT / path).read_text()


def colors(text):
    return {c.upper() for c in re.findall(r"#[0-9a-fA-F]{6}\b", text)}


def files(pattern):
    found = [p for p in ROOT.glob(pattern) if p.is_file()]
    if not found:
        error(f"{pattern}: no files found")
    return found


def check_files():
    for name in REQUIRED_FILES:
        path = ROOT / name
        if not path.is_file() or path.stat().st_size == 0:
            error(f"{name}: missing or empty")
    if not (ROOT / "CLAUDE.md").is_symlink():
        error("CLAUDE.md: must be a symlink to AGENTS.md")
    for path in ROOT.rglob("*"):
        if path.is_symlink() and not path.exists():
            error(f"{path.relative_to(ROOT)}: broken symlink")


def check_syntax():
    for pattern in ("vscode/**/*.json", "extension/**/*.json", "cursors/src/**/*.json"):
        for path in files(pattern):
            try:
                json.loads(path.read_text())
            except ValueError as e:
                error(f"{path.relative_to(ROOT)}: {e}")
    for pattern in ("icons/**/*.svg", "cursors/src/**/*.svg", "wallpaper/*.svg",
                    "wallpaper/*.xml.in", "gtksourceview/*.xml", "extension/**/*.svg"):
        for path in files(pattern):
            try:
                ET.parse(path)
            except ET.ParseError as e:
                error(f"{path.relative_to(ROOT)}: {e}")


def check_palette():
    section = read("AGENTS.md").split("### Color Palette", 1)[1].split("\n### ", 1)[0]
    palette = colors(section)
    if len(palette) < 10:
        error("AGENTS.md: color palette table not found")
    for pattern, extra in PALETTE_FILES.items():
        for path in files(pattern):
            for color in sorted(colors(path.read_text()) - palette - extra):
                error(f"{path.relative_to(ROOT)}: {color} is not in the palette (AGENTS.md)")


def check_gtk():
    css = read("gtk/TronLegacy/gtk-4.0/tron.css")
    named = {n.replace("_", "-"): c for n, c in re.findall(r"@define-color (\w+) ([^;]+);", css)}
    variables = dict(re.findall(r"^\s*--([\w-]+): ([^;]+);", css, re.M))
    for name in sorted(named.keys() | variables.keys()):
        if named.get(name) != variables.get(name):
            error(f"tron.css: {name} is {named.get(name)} as named color, "
                  f"but {variables.get(name)} as variable")

    index = ConfigParser()
    index.read(ROOT / "gtk/TronLegacy/index.theme")
    expected = {"GtkTheme": "TronLegacy", "IconTheme": "TronLegacy",
                "CursorTheme": "TronLegacy_cursors"}
    for key, value in expected.items():
        if index.get("X-GNOME-Metatheme", key, fallback=None) != value:
            error(f"gtk index.theme: {key} must be {value}")


def check_icons():
    theme = ROOT / "icons/TronLegacy"
    index = ConfigParser()
    index.read(theme / "index.theme")
    listed = set(index.get("Icon Theme", "Directories").split(","))
    actual = {str(p.parent.relative_to(theme)) for p in theme.rglob("*.svg")}
    for name in sorted(listed ^ actual):
        error(f"icons: directory {name} is not both present and listed in index.theme")
    for name in sorted(listed):
        if not index.has_section(name):
            error(f"icons index.theme: section [{name}] missing")
    names = {p.stem for p in theme.rglob("*.svg")}
    for name in REQUIRED_ICONS:
        if name not in names:
            error(f"icons: {name} missing")


def check_cursors():
    source = ROOT / "cursors/src"
    for name in REQUIRED_CURSORS:
        if not (source / name / "metadata.json").is_file():
            error(f"cursors: {name} missing")
    for meta in source.glob("*/metadata.json"):
        if meta.parent.is_symlink():
            continue
        for frame in json.loads(meta.read_text()):
            if not (meta.parent / frame["filename"]).is_file():
                error(f"cursors: {meta.parent.name}/{frame['filename']} missing")


def snapshot(directory):
    """Map each path to its content, or to its target for symlinks."""
    return {str(p.relative_to(directory)): p.readlink() if p.is_symlink() else p.read_bytes()
            for p in directory.rglob("*") if p.is_symlink() or p.is_file()}


def check_generated():
    """The committed SVGs must be what the generators write."""
    with tempfile.TemporaryDirectory() as tmp:
        for folder, script, out in (("icons", "generate-icons.py", "TronLegacy"),
                                    ("cursors", "generate-cursors.py", "src")):
            work = Path(tmp) / folder
            work.mkdir()
            (work / script).write_text(read(f"{folder}/{script}"))
            subprocess.run([sys.executable, work / script], check=True, stdout=subprocess.DEVNULL)
            committed = snapshot(ROOT / folder / out)
            committed.pop("index.theme", None)
            generated = snapshot(work / out)
            for name in sorted(committed.keys() | generated.keys()):
                if committed.get(name) != generated.get(name):
                    error(f"{folder}/{out}/{name}: outdated, run python3 {folder}/{script}")


def check_wallpapers():
    listed = set(re.findall(r"@DIR@/([^<]+)<", read("wallpaper/tron-legacy.xml.in")))
    actual = {p.name for p in files("wallpaper/*.svg")}
    for name in sorted(listed ^ actual):
        error(f"wallpaper/{name}: not both present and listed in tron-legacy.xml.in")


def check_terminal():
    palette = ConfigParser()
    palette.read(ROOT / "terminal/tron-legacy.palette")
    wanted = [f"color{i}" for i in range(16)]
    ptyxis = [palette.get("Palette", key, fallback=None) for key in wanted]
    for key, value in zip(wanted, ptyxis):
        if not value:
            error(f"tron-legacy.palette: {key} missing")
    line = re.search(r"^palette=\[(.*)\]", read("terminal/gnome-terminal.dconf"), re.M)
    if not line or re.findall(r"#\w{6}", line[1]) != ptyxis:
        error("gnome-terminal.dconf: palette differs from tron-legacy.palette")


def check_extension():
    metadata = json.loads(read(f"extension/{UUID}/metadata.json"))
    if metadata.get("uuid") != UUID:
        error("extension: uuid in metadata.json must match the folder name")
    for key in ("name", "description", "shell-version", "url"):
        if not metadata.get(key):
            error(f"extension metadata.json: {key} missing")
    if f'EXT_UUID="{UUID}"' not in read("install.sh"):
        error("install.sh: EXT_UUID does not match the extension")


def check_docs():
    for doc in ("README.md", "AGENTS.md"):
        for target in re.findall(r"\]\(([^)#]+)\)", read(doc)):
            if "://" not in target and not (ROOT / target).exists():
                error(f"{doc}: link target {target} does not exist")


def main():
    checks = [value for name, value in globals().items() if name.startswith("check_")]
    for check in checks:
        before = len(errors)
        try:
            check()
        except Exception as e:  # a missing file must not hide the other results
            error(f"{check.__name__}: {type(e).__name__}: {e}")
        print(f"{'ok  ' if len(errors) == before else 'FAIL'} {check.__name__[6:]}")
    for message in errors:
        print(f"  {message}", file=sys.stderr)
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
