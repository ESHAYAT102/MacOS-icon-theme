#!/bin/bash
# Regenerates overlay/ from a theme you have edited: every file in an installed "MacOS Icons" that is new or differs
# (ignoring whitespace) from what upstream MacTahoe builds is copied into overlay/, keeping its path.
#
#   tools/make-overlay.sh [INSTALLED_THEME_DIR] [UPSTREAM_CHECKOUT]
#
# Defaults: ~/.local/share/icons/"MacOS Icons" and a fresh download of the pinned upstream revision.
set -euo pipefail
cd "$(dirname "$0")/.."
INSTALLED="${1:-$HOME/.local/share/icons/MacOS Icons}"
UPSTREAM="${2:-}"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
REF="${UPSTREAM_REF:-$(sed -n 's/^UPSTREAM_REF="${UPSTREAM_REF:-\([0-9a-f]*\)}"/\1/p' install.sh)}"
if [ -z "$UPSTREAM" ]; then
  mkdir -p "$work/up"
  curl -fsSL "https://codeload.github.com/vinceliuice/MacTahoe-icon-theme/tar.gz/$REF" | tar -xz -C "$work/up" --strip-components=1
  UPSTREAM="$work/up"
fi
mkdir -p "$work/build"
"$UPSTREAM/install.sh" -d "$work/build" -n Base -t default >/dev/null
python3 - "$INSTALLED" "$work/build/Base-dark" <<'PY'
import os, re, shutil, sys
mine, base = sys.argv[1], sys.argv[2]
norm = lambda b: re.sub(rb"\s+", b"", b)
shutil.rmtree("overlay", ignore_errors=True)
n = 0
for root, _, files in os.walk(mine, followlinks=True):
    for f in files:
        p = os.path.join(root, f); rel = os.path.relpath(p, mine)
        if rel == "icon-theme.cache": continue
        q = os.path.join(base, rel)
        a = open(p, "rb").read()
        if os.path.exists(q) and norm(a) == norm(open(q, "rb").read()): continue
        dst = os.path.join("overlay", rel); os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(p, dst); n += 1
print(f"overlay: {n} files")
PY
