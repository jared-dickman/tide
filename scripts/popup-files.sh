#!/usr/bin/env bash
# TIDE F6 — Files (Interactive Directory Browser)
# Navigate directories with fzf. Preview files with bat, dirs with ls.
# Enter: open file in $EDITOR / cd into directory. ".." always shown.
# Dependencies: fzf (required), bat (optional)
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

# fzf uses $SHELL for preview/reload subshells — force bash (fish breaks { } and [[ ]])
export SHELL=/bin/bash

# ── TIDE colors ──────────────────────────────────────────
ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Dependency check ─────────────────────────────────────
if ! command -v fzf &>/dev/null; then
  printf "\n  ${ACCENT}${BOLD}FILES${RESET}\n\n"
  printf "  ${DIM}fzf is required. Install: brew install fzf${RESET}\n\n"
  printf "  ${DIM}Press any key to close${RESET}\n"
  read -rsn1; exit 1
fi

# ── Start in git root or cwd ─────────────────────────────
DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$DIR"

# ── Temp dir for helper scripts ──────────────────────────
TMPDIR_F6="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_F6"' EXIT

# ── Preview script ───────────────────────────────────────
cat > "$TMPDIR_F6/preview.sh" << 'PREVIEW'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
entry="$1"
if [[ "$entry" == ".." ]]; then
  dirname "$(pwd)"
  echo "───────────────"
  ls -1 "$(dirname "$(pwd)")" | head -25
elif [[ -d "$entry" ]]; then
  echo "$entry/"
  echo "───────────────"
  ls -1 "$entry" | head -25
elif [[ -f "$entry" ]]; then
  if command -v bat &>/dev/null; then
    bat --style=numbers --color=always --line-range=:80 -- "$entry" 2>/dev/null || cat -- "$entry"
  else
    cat -n -- "$entry" | head -80
  fi
else
  echo "(no preview)"
fi
PREVIEW
chmod +x "$TMPDIR_F6/preview.sh"

# ── Main loop: re-launch fzf in each directory ──────────
while true; do
  # Build file list: ".." first, then dirs (with / suffix), then files
  ENTRIES=$( { echo ".."; ls -1 --group-directories-first 2>/dev/null || ls -1; } )

  HEADER="$(printf "  ${ACCENT}F6 FILES${RESET}  ${DIM}$(pwd)${RESET}")"

  SELECTED=$(
    echo "$ENTRIES" | fzf \
      --ansi \
      --no-sort \
      --header "$HEADER" \
      --header-first \
      --preview "$TMPDIR_F6/preview.sh {}" \
      --preview-window 'right:60%:wrap' \
      --prompt '  > ' \
      --pointer '▶' \
      --color 'fg:#c0caf5,bg:#1a1b26,hl:#7aa2f7,fg+:#c0caf5,bg+:#292e42,hl+:#7dcfff,pointer:#7aa2f7,prompt:#7aa2f7,header:#565f89' \
      --bind 'esc:abort,q:abort' \
    || true
  )

  # ESC / q → exit
  [[ -z "$SELECTED" ]] && break

  if [[ "$SELECTED" == ".." ]]; then
    cd ..
  elif [[ -d "$SELECTED" ]]; then
    cd "$SELECTED"
  elif [[ -f "$SELECTED" ]]; then
    EDITOR="${EDITOR:-vim}"
    exec "$EDITOR" "$SELECTED"
  fi
done
