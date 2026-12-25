# Tron Legacy GNOME Theme: Agent Guide

`CLAUDE.md` is a symlink to this file. Edit `AGENTS.md` only.

## Overview

A GNOME theme inspired by the visual aesthetic of *Tron: Legacy*: dark, neon-cyan on black, across the whole desktop.

**Supported version:** GNOME 51. The Shell theme, GTK themes, wallpapers, extension and installer were tested with it. The Ptyxis, GNOME Terminal and VS Code colors have not been tried in the apps yet.

**Development environment:** Distrobox container on an Arch Linux host. The host runs KDE Plasma and had no GNOME Shell installed when this was written, so shell changes need a GNOME container (see Testing), session or VM. Don't claim a shell change works unless it was tested there.

## Project Structure

| Path | Purpose | Install target |
|------|---------|----------------|
| `gnome-shell/` | Shell theme (`gnome-shell.css` + SVG assets) | `~/.themes/TronLegacy/gnome-shell/` |
| `gtk/TronLegacy/` | `index.theme`, `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css` | `~/.themes/TronLegacy/` |
| `icons/` | Icon theme, written by `generate-icons.py` | `~/.local/share/icons/TronLegacy/` |
| `cursors/` | SVG sources in `src/`, written by `generate-cursors.py` | `~/.local/share/icons/TronLegacy_cursors/` |
| `wallpaper/` | SVG wallpapers + GNOME background XML | `~/.local/share/backgrounds/tron-legacy/`, `~/.local/share/gnome-background-properties/` |
| `terminal/` | Ptyxis palette, GNOME Terminal profile | `~/.local/share/org.gnome.Ptyxis/palettes/`, GNOME Terminal is loaded by hand |
| `gtksourceview/` | Style scheme for GNOME Text Editor | `~/.local/share/gtksourceview-5/styles/` |
| `vim/`, `nvim/`, `vscode/` | Editor themes | depends on the editor |
| `extension/` | Container monitor (GNOME Shell extension) | `~/.local/share/gnome-shell/extensions/<uuid>/` |
| `tests/`, `.github/workflows/ci.yml` | Checks, see Testing | |
| `screenshots/` | Images for the README | |
| `install.sh` | Installer: no option copies files, `--apply` activates, `--uninstall` reverts | |

## Design Language

### Color Palette (canonical)

Keep these in sync across all components.

| Role | Hex | Usage |
|------|-----|-------|
| Deep Background | `#050A0E` | Main background |
| Card / Panel | `#0A141E` | Cards, panels, popovers |
| Cyan Primary | `#00F5FF` | Accents, focus, links, highlights |
| Cyan Medium | `#0096A8` | Secondary accents |
| Cyan Dim | `#004858` / `#003848` | Borders, separators, bar backgrounds |
| Text Primary | `#80E8F0` / `#B4DCEB` | Foreground text |
| Text Dim | `#507080` | Inactive / disabled text |
| Orange | `#FF9500` / `#FFB340` | Warnings, attention |
| Red | `#FF3030` / `#FF5050` | Errors, high usage alerts |
| Green | `#00C8A0` / `#00F5B4` | Success, running state |

### Visual Patterns

- 1px borders in dim cyan on cards and panels
- Horizontal glow lines at the top of active elements (opacity about 0.5 to 0.8)
- Monospace fonts and letter-spacing for technical / data UI

## GNOME Specifics

- **The Shell theme is an override.** GNOME Shell loads `gnome-shell.css` on top of its built-in stylesheet, and any rule in it beats the built-in ones regardless of specificity. Only recolor, and when setting a background also define `:hover`, `:active` and `:checked`.
- **Shell CSS is not GTK CSS.** GNOME Shell uses its own toolkit (St) with a limited CSS subset. Class names change between GNOME releases, so check them against the `gnome-shell` source for the targeted version.
- **Shell themes** need the User Themes extension (`user-theme@gnome-shell-extensions.gcampax.github.com`).
- **libadwaita ignores `gtk-theme`.** Its apps read `~/.config/gtk-4.0/gtk.css`. This file is `gtk-4.0/tron.css`, which must only recolor. `gtk-4.0/gtk.css` imports it and adds the widget styles for plain GTK 4 apps. Colors are listed twice in `tron.css`, as named colors and as CSS variables. Keep both in sync.
- **Title bars** are drawn by GTK / libadwaita, so style them in the GTK CSS.
- **Icons** inherit `Adwaita,hicolor` for anything not covered.
- **Cursors** must be Xcursor files, built from the SVG sources at install time.
- **Lock screen** belongs to GNOME Shell, the **login screen** to GDM.
- **Extensions** use ES modules (GNOME 45+). List only tested versions under `shell-version` in `metadata.json`.
- **The Shell accent color** cannot be set from CSS (`-st-accent-color` comes from the GNOME setting), so accented elements need explicit colors.

## Testing

CI runs these on every push to `main`, on pull requests and weekly. The weekly run uses the then current GNOME release, so it shows when a new release breaks the theme.

| Script | Checks | Needs |
|--------|--------|-------|
| `tests/check.py` | Required files, icons and cursors, palette, generated SVGs, metadata, doc links | Python only |
| `tests/gtk.py` | GTK CSS parses without errors | GTK 3 and 4, a display (`xvfb-run`) |
| `tests/installer.sh` | Install, `--apply` and `--uninstall` in a temporary home | GNOME schemas, dconf, librsvg |
| `tests/editors.sh` | Vim, Neovim and GtkSourceView schemes load | the editors |
| `tests/shell.sh` | Headless GNOME Shell with theme and extension, selector names, screenshots | root in a container |

Run `python3 tests/check.py` after every change. The package lists for the others are in `ci.yml`. To run one locally:

```bash
podman run --rm -v "$PWD:/repo:ro" -w /repo archlinux:latest bash -c \
  'pacman -Syu --noconfirm <packages> && bash tests/shell.sh'
```

- **New icon, cursor or file:** add it to the lists in `tests/check.py` if the theme is incomplete without it.
- **New GNOME version:** the Shell job fails with `OUT OF DATE`. Check the screenshots attached to the CI run, then add the version to `shell-version` in the extension's `metadata.json`.

For manual checks:

- **GTK:** run an app with `GTK_THEME=TronLegacy`, or use the GTK Inspector (`GTK_DEBUG=interactive <app>`). For libadwaita apps, test `~/.config/gtk-4.0/gtk.css` instead.
- **Shell:** works without a display in a container that has `gnome-shell`, `gnome-shell-extensions`, a system D-Bus and a logind mock (`python -m dbusmock --system --template logind`). Run as a normal user inside `dbus-run-session`:
  ```bash
  gnome-shell --headless --unsafe-mode --virtual-monitor 1280x800 &
  ./install.sh --apply
  # Drive the UI
  gdbus call --session -d org.gnome.Shell -o /org/gnome/Shell \
    -m org.gnome.Shell.Eval 'Main.overview.show()'
  # Screenshot: include cursor, flash, file
  gdbus call --session -d org.gnome.Shell.Screenshot -o /org/gnome/Shell/Screenshot \
    -m org.gnome.Shell.Screenshot.Screenshot false false /tmp/shot.png
  ```
- **Installer:** never test `--apply` on the developer's own desktop. Use a container and check that `--uninstall` restores settings and files.

## Rules

- **Palette first.** Never introduce a one-off color. If a canonical color changes, change it everywhere.
- **SVG first.** Commit SVG sources, not generated PNGs or Xcursor binaries.
- **Edit generators, not their output.** Icons and cursors come from scripts. Regenerate and commit the SVGs.
- **Never overwrite user files silently.** `~/.config/gtk-4.0/gtk.css` may already exist, so the installer must back it up and restore it on uninstall.
- **Stay in the user's home.** Anything that needs `sudo`, GDM in particular, must be opt-in, since a broken GDM theme can block login.
- **License:** GPL-2.0-or-later.
- Documentation and code comments are in English.
