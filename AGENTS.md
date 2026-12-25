# Tron Legacy GNOME Theme: Agent Guide

`CLAUDE.md` is a symlink to this file. Edit `AGENTS.md` only.

## Overview

A GNOME theme inspired by the visual aesthetic of *Tron: Legacy*: dark, neon-cyan on black, across the whole desktop.

**Status:** the repo contains only documentation so far. The structure below is planned. Update this file and the README roadmap when a component lands.

**Development environment:** Distrobox container on an Arch Linux host. The host runs KDE Plasma and had no GNOME Shell installed when this was written, so shell changes need a separate GNOME session or VM. Don't claim a shell change works unless it was tested there.

## Planned Structure

| Path | Purpose | Install target |
|------|---------|----------------|
| `gnome-shell/` | Shell theme (`gnome-shell.css` + SVG assets) | `~/.themes/TronLegacy/gnome-shell/` |
| `gtk/TronLegacy/` | `index.theme`, `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css` | `~/.themes/TronLegacy/` |
| `icons/` | Icon theme and its generator | `~/.local/share/icons/TronLegacy/` |
| `cursors/` | Cursor theme and its generator | `~/.local/share/icons/TronLegacy_cursors/` |
| `wallpaper/` | SVG wallpapers + GNOME background XML | `~/.local/share/backgrounds/`, `~/.local/share/gnome-background-properties/` |
| `terminal/` | Terminal palettes | depends on the terminal |
| `gtksourceview/` | Style scheme for GNOME Text Editor | `~/.local/share/gtksourceview-5/styles/` |
| `vim/`, `nvim/`, `vscode/` | Editor themes | depends on the editor |
| `extension/` | Container monitor (GNOME Shell extension) | `~/.local/share/gnome-shell/extensions/<uuid>/` |
| `install.sh` | Installer and uninstaller | |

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

- **Shell CSS is not GTK CSS.** GNOME Shell uses its own toolkit (St) with a limited CSS subset. Class names change between GNOME releases, so check them against the `gnome-shell` source for the targeted version.
- **Shell themes** need the User Themes extension (`user-theme@gnome-shell-extensions.gcampax.github.com`).
- **libadwaita ignores `gtk-theme`.** Its apps read `~/.config/gtk-4.0/gtk.css`. Prefer overriding libadwaita's named colors over styling individual widgets.
- **Title bars** are drawn by GTK / libadwaita, so style them in the GTK CSS.
- **Icons** inherit `Adwaita,hicolor` for anything not covered.
- **Cursors** must be Xcursor files, built from the SVG sources at install time.
- **Lock screen** belongs to GNOME Shell, the **login screen** to GDM.
- **Extensions** use ES modules (GNOME 45+). List only tested versions under `shell-version` in `metadata.json`.
- **Supported GNOME versions are not decided yet.** Settle this before starting the Shell theme.

### Applying Themes for Testing

```bash
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'TronLegacy'
gsettings set org.gnome.desktop.interface icon-theme 'TronLegacy'
gsettings set org.gnome.desktop.interface cursor-theme 'TronLegacy_cursors'
```

GTK CSS can be checked without GNOME by running an app with `GTK_THEME=TronLegacy`, or with the GTK Inspector (`GTK_DEBUG=interactive <app>`).

## Rules

- **Palette first.** Never introduce a one-off color. If a canonical color changes, change it everywhere.
- **SVG first.** Commit SVG sources, not generated PNGs or Xcursor binaries.
- **Edit generators, not their output.** Icons and cursors come from scripts. Regenerate and commit the SVGs.
- **Never overwrite user files silently.** `~/.config/gtk-4.0/gtk.css` may already exist, so the installer must back it up and restore it on uninstall.
- **Stay in the user's home.** Anything that needs `sudo`, GDM in particular, must be opt-in, since a broken GDM theme can block login.
- **License:** GPL-2.0-or-later.
- Documentation and code comments are in English.
