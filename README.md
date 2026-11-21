# MacOS-icon-theme

"MacOS Icons": a macOS Tahoe style icon theme for Linux. It is [vinceliuice's MacTahoe icon theme](https://github.com/vinceliuice/MacTahoe-icon-theme)
(dark variant, flattened) with ESH's custom icons on top:

- app icons that upstream does not have (Chrome, Zen, ChatGPT and others, in 16, 22, 32 and scalable sizes, plus `@2x`)
- redrawn symbolic and status icons (volume, battery, ...)
- custom folders and places
- its own `index.theme` (name `MacOS Icons`, inherits `hicolor` and `breeze`)

That is 2,437 files in `overlay/`. The rest of the theme (about 52,700 files) is built from upstream when you install,
so this repository stays at 76 MB instead of 406 MB and still picks up nothing by accident: upstream is pinned to
revision `839848b`.

## Install

```bash
curl -fsSL https://gitlab.eshayat.com/eshayat/MacOS-icon-theme/-/raw/main/install.sh | bash
```

or from a checkout:

```bash
git clone https://gitlab.eshayat.com/eshayat/MacOS-icon-theme.git && cd MacOS-icon-theme && ./install.sh
```

The theme is installed to `~/.local/share/icons/MacOS Icons`. Select it with

```bash
gsettings set org.gnome.desktop.interface icon-theme 'MacOS Icons'
```

| Command | What it does |
|---|---|
| `./install.sh` | build and install for the current user |
| `./install.sh --system` | install for all users in `/usr/share/icons` (sudo) |
| `./install.sh --uninstall` | remove it |
| `UPSTREAM_DIR=/path ./install.sh` | use an existing MacTahoe checkout instead of downloading one |
| `UPSTREAM_REF=<rev> ./install.sh` | build a different upstream revision |

Needs `git`, `curl` and `tar`; `gtk-update-icon-cache` (from `gtk3`) is used to rebuild the icon cache when present.

## Cursors

The cursor theme is not part of this repository. MacTahoe's cursors are installed separately from upstream:

```bash
git clone https://github.com/vinceliuice/MacTahoe-icon-theme.git
cd MacTahoe-icon-theme/cursors && sudo ./install.sh
gsettings set org.gnome.desktop.interface cursor-theme 'MacTahoe'
```

## Changing icons

Edit or add a file under `overlay/` (keep its path: `apps/scalable/foo.svg`, `status/22/bar.svg`, ...) and reinstall.
If you would rather edit the installed theme directly, `tools/make-overlay.sh` rebuilds `overlay/` from it: it copies every
file that is new or differs from what upstream builds.

## Licence

GPL-3.0. The base theme is by Vince Liuice (MacTahoe, derived from WhiteSur), see `COPYING`; the overlay icons are
modified and added on top of it and carry the same licence.
