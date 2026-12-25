#!/usr/bin/env python3
"""Check that every selector name in gnome-shell.css exists in the stylesheets
of the installed GNOME Shell. Finds typos and names removed by a new release."""

import re
import sys
from pathlib import Path

from gi.repository import Gio

CSS = Path(__file__).resolve().parent.parent / "gnome-shell/gnome-shell.css"
RESOURCE = "/usr/share/gnome-shell/gnome-shell-theme.gresource"
THEME = "/org/gnome/shell/theme/"


def names(css):
    css = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    selectors = re.sub(r"\{[^}]*\}", " ", css)
    return set(re.findall(r"[.#][A-Za-z][\w-]*", selectors))


resource = Gio.Resource.load(RESOURCE)
builtin = set()
for child in resource.enumerate_children(THEME, 0):
    if child.endswith(".css"):
        builtin |= names(resource.lookup_data(THEME + child, 0).get_data().decode())

unknown = sorted(names(CSS.read_text()) - builtin)
for name in unknown:
    print(f"  gnome-shell.css: {name} does not exist in this GNOME Shell", file=sys.stderr)
print(f"{'FAIL' if unknown else 'ok  '} selector names")
sys.exit(1 if unknown else 0)
