#!/usr/bin/env bash
set -euo pipefail

TIDE_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPTS_DIR="$TIDE_DIR/scripts"
TARGET_DIR="$HOME/.claude/scripts"

echo "Installing Tide from $TIDE_DIR"

# Create target directory
mkdir -p "$TARGET_DIR"

# Symlink all popup scripts
for script in "$SCRIPTS_DIR"/popup-*.sh; do
  name=$(basename "$script")
  target="$TARGET_DIR/$name"
  if [ -L "$target" ] || [ -e "$target" ]; then
    rm "$target"
  fi
  ln -sf "$script" "$target"
  echo "  linked $name"
done

# Show tmux bindings to add
echo ""
echo "Add these to ~/.tmux.conf:"
echo ""
cat "$TIDE_DIR/tmux-bindings.conf"
echo ""
echo "Then: tmux source-file ~/.tmux.conf"
echo "Done!"
