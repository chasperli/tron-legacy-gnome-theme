# Tron Legacy GNOME Theme

[![CI](https://github.com/chasperli/tron-legacy-gnome-theme/actions/workflows/ci.yml/badge.svg)](https://github.com/chasperli/tron-legacy-gnome-theme/actions/workflows/ci.yml)

> A dark, neon-cyan theme for the **GNOME** desktop inspired by the visual aesthetic of *Tron: Legacy*.

![Overview](screenshots/overview.png)

| Desktop | Calendar and notifications |
|:---:|:---:|
| ![Desktop](screenshots/desktop.png) | ![Calendar](screenshots/calendar.png) |
| **App search** | **Container monitor** |
| ![Search](screenshots/search.png) | ![Container monitor](screenshots/container-monitor.png) |

## Features

- **GNOME Shell theme**: top bar, overview, dash, quick settings, notifications, dialogs and on-screen keyboard
- **GTK theme**: GTK 3, GTK 4 and libadwaita apps, including window title bars
- **Icon theme**: neon-outline SVG icons for folders, devices, core apps and file types, falling back to Adwaita
- **Cursor theme**: neon-edged cursors with an animated identity-disc spinner
- **Wallpapers**: SVG-based, in cyan (Grid) and orange (CLU) variants
- **Terminal and editors**: colors for Ptyxis, GNOME Terminal, GNOME Text Editor, Vim, Neovim and VS Code
- **Container monitor**: GNOME Shell extension showing live CPU and memory usage of running Podman / Distrobox containers

## Requirements

- **GNOME 51**, the version this theme is tested with. Other versions may work, but the container monitor only loads on 51.
- The [User Themes](https://extensions.gnome.org/extension/19/user-themes/) extension, for the Shell theme. Many distributions ship it in the package `gnome-shell-extensions`.
- `python3` and `librsvg`, to build the cursors
- `podman` *(optional, only for the container monitor)*

## Installation

```bash
git clone https://github.com/chasperli/tron-legacy-gnome-theme.git
cd tron-legacy-gnome-theme
./install.sh --apply
```

Log out and back in afterwards. Everything is installed for your user only, without `sudo`.

| Command | Effect |
|---------|--------|
| `./install.sh` | Copies the files, changes no settings |
| `./install.sh --apply` | Copies the files and activates the theme |
| `./install.sh --uninstall` | Restores your previous settings and removes the files |

To update, pull the changes and run the same command again.

### Container Monitor

After logging back in:

```bash
gnome-extensions enable tron-container-monitor@tron-legacy
```

### Terminal and Editors

- **Ptyxis**: Preferences → Appearance → *Tron Legacy*
- **GNOME Terminal**: create a new profile, copy its ID from the profile preferences and load the colors into it:
  ```bash
  dconf load "/org/gnome/terminal/legacy/profiles:/:PROFILE_ID/" < terminal/gnome-terminal.dconf
  ```
- **GNOME Text Editor**: set by `--apply`
- **Vim / Neovim**: `:colorscheme tron_legacy`
- **VS Code**: select *Tron Legacy* as color theme

## Color Palette

| Role | Hex | Usage |
|------|-----|-------|
| Deep Background | `#050A0E` | Desktop, main background |
| Card / Panel | `#0A141E` | Cards, panels, popovers |
| Cyan Primary | `#00F5FF` | Accents, focus, highlights |
| Cyan Medium | `#0096A8` | Secondary accents |
| Cyan Dim | `#004858` | Borders, separators |
| Text Primary | `#80E8F0` / `#B4DCEB` | Foreground text |
| Text Dim | `#507080` | Inactive / disabled text |
| Orange | `#FF9500` | Warnings, attention |
| Red | `#FF3030` | Errors, high usage alerts |
| Green | `#00C8A0` | Success, running state |

## Good to Know

- **libadwaita apps** ignore the selected GTK theme. `--apply` therefore writes `~/.config/gtk-4.0/gtk.css`, which affects all GTK 4 apps. An existing file is backed up and restored by `--uninstall`.
- **Accent color**: GNOME only offers fixed accent colors, so `--apply` selects *Teal*, the closest one. It shows up in the few places the theme does not cover.
- **Flatpak apps** cannot see these files by default. To allow it:
  ```bash
  flatpak override --user --filesystem=xdg-config/gtk-4.0:ro --filesystem=~/.themes:ro
  ```
- **The login screen** is not themed. It belongs to GDM and would need changes to system files.

## Contributing

Conventions, project structure and GNOME-specific notes are documented in [AGENTS.md](AGENTS.md).

## Trademarks

**Disclaimer:** *Tron Legacy GNOME Theme* is an independent, fan-made project. It is **not affiliated with, endorsed by, or sponsored by Disney**.
*TRON™* is a trademark of Disney Enterprises, Inc.

## License

GNU General Public License v2.0 or later.
