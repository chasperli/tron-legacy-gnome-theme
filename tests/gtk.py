#!/usr/bin/env python3
"""Parse the GTK stylesheets with the real GTK and fail on any CSS error.

Needs a display, for example:  xvfb-run -a python3 tests/gtk.py
"""

import subprocess
import sys
from pathlib import Path

import gi

ROOT = Path(__file__).resolve().parent.parent
THEME = ROOT / "gtk/TronLegacy"


def parse(version, name):
    gi.require_version("Gtk", version)
    from gi.repository import Gtk
    if not (Gtk.init_check([])[0] if version == "3.0" else Gtk.init_check()):
        sys.exit(f"GTK {version}: no display")
    problems = []
    provider = Gtk.CssProvider()

    def on_error(_provider, section, error):
        if version == "3.0":
            source, line = section.get_file(), section.get_start_line()
        else:
            source, line = section.get_file(), section.get_start_location().lines
        # Only our own files count, not the stylesheet built into GTK
        if source is None or not source.get_uri().startswith("resource:"):
            problems.append(f"{source.get_basename() if source else name}:{line + 1}: "
                            f"{error.message}")

    provider.connect("parsing-error", on_error)
    try:
        provider.load_from_path(str(THEME / name))
    except gi.repository.GLib.Error as e:
        problems = problems or [f"{name}: {e.message}"]
    # An @import that cannot be resolved leaves only our own few rules
    if name.endswith("/gtk.css") and len(provider.to_string()) < 50_000:
        problems.append(f"{name}: GTK's built-in base theme was not imported")
    for problem in problems:
        print(f"  {problem}", file=sys.stderr)
    print(f"{'FAIL' if problems else 'ok  '} {name}")
    sys.exit(1 if problems else 0)


if len(sys.argv) == 3:
    parse(*sys.argv[1:])

# GTK 3 and 4 cannot be loaded into the same process
results = [subprocess.run([sys.executable, __file__, version, name]).returncode
           for version, name in (("3.0", "gtk-3.0/gtk.css"), ("4.0", "gtk-4.0/gtk.css"),
                                 ("4.0", "gtk-4.0/tron.css"))]
sys.exit(any(results))
