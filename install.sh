#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$SCRIPT_DIR/skills/proof-hunt"

for DEST_ROOT in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
  mkdir -p "$DEST_ROOT"
  rm -rf "$DEST_ROOT/proof-hunt"
  cp -R "$SRC" "$DEST_ROOT/proof-hunt"
  echo "Installed proof-hunt to $DEST_ROOT/proof-hunt"
done
