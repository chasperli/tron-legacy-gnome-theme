# Tron Legacy GNOME Theme

> A dark, neon-cyan theme for the **GNOME** desktop inspired by the visual aesthetic of *Tron: Legacy*.

> **Status: early development.** Nothing is installable yet. The components below are the roadmap, not a list of finished features.

## Roadmap

- [ ] **GNOME Shell theme**: top bar, overview, dash, quick settings, notifications and dialogs
- [ ] **GTK theme**: GTK 3 and GTK 4 / libadwaita apps, including window title bars
- [ ] **Icon theme**: neon-outline SVG icons, falling back to Adwaita
- [ ] **Cursor theme**: neon-edged cursors with an animated identity-disc spinner
- [ ] **Wallpapers**: SVG-based, in cyan (Grid) and orange (CLU) variants
- [ ] **Terminal and editors**: color schemes for GNOME terminals, GNOME Text Editor, Vim, Neovim and VS Code
- [ ] **Container monitor**: GNOME Shell extension showing live CPU and RAM stats for Podman / Distrobox containers
- [ ] **Installer**: `install.sh` with uninstall support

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

- **Shell themes** need the [User Themes](https://extensions.gnome.org/extension/19/user-themes/) extension, because GNOME has no built-in way to select one.
- **libadwaita apps** ignore the selected GTK theme. They are styled through `~/.config/gtk-4.0/gtk.css`, which affects all GTK 4 apps of the user.

## Contributing

Conventions, planned structure and GNOME-specific notes are documented in [AGENTS.md](AGENTS.md).

## Trademarks

**Disclaimer:** *Tron Legacy GNOME Theme* is an independent, fan-made project. It is **not affiliated with, endorsed by, or sponsored by Disney**.
*TRON™* is a trademark of Disney Enterprises, Inc.

## License

GNU General Public License v2.0 or later.
