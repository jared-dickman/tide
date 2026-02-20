#!/usr/bin/env bash
# TIDE F4 — Live Code Search (rg + fzf + bat)
# Live ripgrep search with fzf preview. rg does all filtering (fzf --disabled).
# Dependencies: rg (required), fzf (required), bat (optional)
set -euo pipefail

# fzf uses $SHELL for preview/reload subshells — force bash (fish breaks { } and [[ ]])
export SHELL=/bin/bash

# ── Colors ──────────────────────────────────────────────
ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Dependency check ────────────────────────────────────
if ! command -v rg &>/dev/null; then
  printf "\n  ${ACCENT}${BOLD}CODE SEARCH${RESET}\n\n"
  printf "  ${DIM}ripgrep (rg) is required. Install: brew install ripgrep${RESET}\n\n"
  printf "  ${DIM}Press any key to close${RESET}\n"
  read -rsn1; exit 1
fi

if ! command -v fzf &>/dev/null; then
  printf "\n  ${ACCENT}${BOLD}CODE SEARCH${RESET}\n\n"
  printf "  ${DIM}fzf is required. Install: brew install fzf${RESET}\n\n"
  printf "  ${DIM}Press any key to close${RESET}\n"
  read -rsn1; exit 1
fi

# ── Preview command (bat + rg passthru for term highlight) ─
if command -v bat &>/dev/null; then
  BAT='bat --style=numbers --color=always --highlight-line {2} {1}'
  # Pipe through rg --passthru to highlight search term in preview (JetBrains-style)
  # Falls back to plain bat if query is empty or rg fails
  PREVIEW="$BAT | { [[ -n {q} ]] && rg --passthru --color=always -iF -- {q} || cat; }"
else
  PREVIEW='cat -n {1} | head -n $(( {2} + 15 )) | tail -n 20'
fi

# ── Reload command ──────────────────────────────────────
RELOAD='reload:rg --column --line-number --no-heading --color=always --smart-case {q} || :'

# ── Header ──────────────────────────────────────────────
HEADER="  $(printf "${ACCENT}F4 CODE SEARCH${RESET} ${DIM}— type to search · enter to open · esc to quit${RESET}")"

# ── Main: live ripgrep → fzf → editor ──────────────────
SELECTED=$(
  fzf --disabled --ansi \
      --bind "change:$RELOAD" \
      --delimiter : \
      --preview "$PREVIEW" \
      --preview-window 'right:60%,~4,+{2}+4/3,border-left' \
      --header "$HEADER" \
      --prompt '  rg> ' \
      --pointer '▶' \
      --color 'fg:#c0caf5,bg:#1a1b26,hl:#7aa2f7,fg+:#c0caf5,bg+:#292e42,hl+:#7dcfff,pointer:#7aa2f7,prompt:#7aa2f7,header:#565f89' \
  || true
)

# ── Open selection in editor ────────────────────────────
if [[ -n "$SELECTED" ]]; then
  FILE=$(echo "$SELECTED" | cut -d: -f1)
  LINE=$(echo "$SELECTED" | cut -d: -f2)
  EDITOR="${EDITOR:-vim}"
  exec "$EDITOR" "+$LINE" "$FILE"
fi
