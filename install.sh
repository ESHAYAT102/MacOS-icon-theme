#!/bin/bash
# Installs the "MacOS Icons" icon theme: vinceliuice's MacTahoe (dark) plus ESH's custom icons.
#
#   ./install.sh               build and install to ~/.local/share/icons/"MacOS Icons"
#   ./install.sh --system      install for every user (needs sudo) to /usr/share/icons
#   ./install.sh --uninstall   remove it
#   curl -fsSL https://get.eshayat.com/MacOS-icon-theme/install.sh | bash
#
# How it works: the upstream MacTahoe theme is downloaded (pinned to a known-good commit) and built with its own
# installer, the dark variant, flattened so it has no symlinks into other directories. Then overlay/ is copied on
# top: ESH's changed and extra icons (app icons for Chrome, Zen, ChatGPT and more, symbolic and status icons,
# folders) and the theme's own index.theme. Finally the icon cache is rebuilt.
#
# Environment:
#   UPSTREAM_DIR=/path   use an already downloaded MacTahoe-icon-theme checkout instead of downloading it
#   UPSTREAM_REF=<rev>   build a different upstream revision (default: the pinned one)
#   REPO_URL=<url>       where to clone this repository from when run through curl | bash
set -euo pipefail

THEME_NAME="MacOS Icons"
UPSTREAM_REF="${UPSTREAM_REF:-839848b9a8a38a92a6936e30c4abe35cc6f2546d}"
UPSTREAM_TARBALL="https://codeload.github.com/vinceliuice/MacTahoe-icon-theme/tar.gz/$UPSTREAM_REF"
REPO_URL="${REPO_URL:-https://get.eshayat.com/MacOS-icon-theme.git}"

if [ "${1:-}" = "--system" ]; then DEST="/usr/share/icons"; SUDO=sudo; else DEST="${XDG_DATA_HOME:-$HOME/.local/share}/icons"; SUDO=""; fi
THEME_DIR="$DEST/$THEME_NAME"

if [ "${1:-}" = "--uninstall" ]; then
  rm -rf "$THEME_DIR"
  sudo rm -rf "/usr/share/icons/$THEME_NAME" 2>/dev/null || true
  echo "icons: removed $THEME_NAME"
  exit 0
fi

work="$(mktemp -d)"
stage=""
replacing=""
cleanup() {
  local status=$?
  trap '' HUP INT TERM  # a second Ctrl-C must not interrupt the rollback
  if [[ -n $stage ]]; then
    if [[ -n $replacing && ! -e $THEME_DIR && ! -L $THEME_DIR ]]; then
      # The old theme was moved away: put it back, and never delete it if that fails.
      if ! $SUDO mv -T -- "$stage/previous" "$THEME_DIR"; then
        printf 'icons: could not restore the old theme; it is at %s/previous\n' "$stage" >&2
        rm -rf -- "$work"
        return 1
      fi
    elif { $SUDO test -e "$stage/previous" || $SUDO test -L "$stage/previous"; } &&
      $SUDO test -d "$stage/new"; then
      # Something else took its place meanwhile: keep both.
      printf 'icons: could not restore the old theme; it is at %s/previous\n' "$stage" >&2
      rm -rf -- "$work"
      return 1
    fi
    $SUDO rm -rf -- "$stage"
  fi
  rm -rf -- "$work"
  return "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# this repository (for overlay/): the checkout the script is in, or a fresh shallow clone
here=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -d "$(dirname "${BASH_SOURCE[0]}")/overlay" ]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  command -v git >/dev/null 2>&1 || { echo "icons: git is needed to fetch the theme" >&2; exit 1; }
  git clone -q --depth 1 "$REPO_URL" "$work/repo"
  here="$work/repo"
fi

# upstream MacTahoe
if [ -n "${UPSTREAM_DIR:-}" ]; then
  upstream="$UPSTREAM_DIR"
else
  echo "icons: downloading MacTahoe ($UPSTREAM_REF)"
  mkdir -p "$work/upstream"
  curl -fsSL "$UPSTREAM_TARBALL" | tar -xz -C "$work/upstream" --strip-components=1
  upstream="$work/upstream"
fi
[ -x "$upstream/install.sh" ] || chmod +x "$upstream/install.sh"

# build the dark variant into a scratch directory, then flatten it (the dark variant links into the base theme)
echo "icons: building the dark variant"
mkdir -p "$work/build"
"$upstream/install.sh" -d "$work/build" -n Base -t default >/dev/null
rm -rf "$work/flat"
cp -rL "$work/build/Base-dark" "$work/flat"
rm -rf "$work/flat/cursors" "$work/flat/cursors_scalable"

# ESH's icons and index.theme on top
echo "icons: applying the custom icons ($(find "$here/overlay" -type f | wc -l) files)"
cp -a "$here/overlay/." "$work/flat/"

# install
$SUDO mkdir -p "$DEST"
stage="$($SUDO mktemp -d -- "$DEST/.macos-icons.XXXXXX")"
$SUDO cp -a -- "$work/flat" "$stage/new"
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  $SUDO gtk-update-icon-cache -f -t "$stage/new" >/dev/null 2>&1 || true
fi

# Serialize replacements and keep both renames on the destination filesystem.
exec 9<"$DEST"
flock -x 9
if [[ -e $THEME_DIR || -L $THEME_DIR ]]; then
  replacing=1
  $SUDO mv -T -- "$THEME_DIR" "$stage/previous"
fi
if ! $SUDO mv -T -- "$stage/new" "$THEME_DIR"; then
  echo "icons: could not activate the staged theme" >&2
  exit 1
fi
echo "icons: installed $THEME_DIR"
echo "icons: select it with:  gsettings set org.gnome.desktop.interface icon-theme '$THEME_NAME'"
