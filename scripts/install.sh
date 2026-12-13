#!/usr/bin/env sh
set -eu

REPO="https://github.com/IogaMaster/tyr.git"

if ! command -v odin >/dev/null 2>&1; then
    echo "Error: 'odin' is not installed or not in PATH." >&2
    exit 1
fi

ODIN_ROOT="$(odin root)"
ODIN_ROOT="${ODIN_ROOT%/}"
SHARED_DIR="$ODIN_ROOT/shared"
DEST="$SHARED_DIR/tyr"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 --filter=blob:none --sparse "$REPO" "$TMP_DIR/repo" >/dev/null 2>&1
git -C "$TMP_DIR/repo" sparse-checkout set tyr >/dev/null 2>&1

if [ -d "$DEST" ]; then
    echo "Updating tyr in $DEST..."
    rm -rf "$DEST"
else
    echo "Installing tyr to $DEST..."
fi

mkdir -p "$SHARED_DIR"
cp -r "$TMP_DIR/repo/tyr" "$SHARED_DIR/"

echo "Done! You can now use: import \"shared:tyr\""
