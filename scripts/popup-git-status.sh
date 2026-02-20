#!/usr/bin/env bash
# TIDE F2 — Git Status with fzf preview + delta diffs
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

# --- TIDE colors ---
ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
BOLD='\033[1m'
RESET='\033[0m'

# --- Guard: not a git repo ---
TOPLEVEL="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$TOPLEVEL" ]]; then
  printf "\n  ${ACCENT}${BOLD}GIT STATUS${RESET}\n"
  printf "  ${DIM}Not a git repository${RESET}\n\n"
  read -rsn1
  exit 0
fi
cd "$TOPLEVEL"

# --- Guard: no changes ---
STATUS="$(git status --short 2>/dev/null)"
if [[ -z "$STATUS" ]]; then
  printf "\n  ${ACCENT}${BOLD}GIT STATUS${RESET}\n"
  printf "  ${DIM}Working tree clean${RESET}\n\n"
  read -rsn1
  exit 0
fi

# --- Temp dir for helper scripts ---
TMPDIR_GIT="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_GIT"' EXIT

# --- Shared: parse file path from git status line ---
# Strips the 2-char status prefix + space, then removes quotes git adds for special chars
cat > "$TMPDIR_GIT/parse.sh" << 'PARSE'
parse_file() {
  local raw="${1:3}"
  # Renames show "old -> new" — take the new path
  if [[ "$raw" == *" -> "* ]]; then
    raw="${raw##* -> }"
  fi
  raw="${raw%\"}"
  raw="${raw#\"}"
  printf '%s' "$raw"
}
PARSE

# --- Preview script (right pane) ---
cat > "$TMPDIR_GIT/preview.sh" << 'PREVIEW'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
line="$1"
file="$(parse_file "$line")"
state="${line:0:2}"
if [[ -d "$file" ]]; then
  if command -v tree &>/dev/null; then
    tree -C -L 2 "$file"
  else
    ls -la "$file"
  fi
elif [[ "$state" == "??" ]]; then
  if command -v bat &>/dev/null; then
    bat --color=always --style=numbers --line-range=:500 -- "$file"
  else
    cat -- "$file"
  fi
else
  if command -v delta &>/dev/null; then
    git diff HEAD -- "$file" | delta --width="${FZF_PREVIEW_COLUMNS:-80}"
  else
    git diff --color=always HEAD -- "$file"
  fi
fi
PREVIEW

# --- Enter: full diff (files) / all diffs (dirs) ---
cat > "$TMPDIR_GIT/enter.sh" << 'ENTER'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
line="$1"
file="$(parse_file "$line")"
state="${line:0:2}"
if [[ -d "$file" ]]; then
  if command -v delta &>/dev/null; then
    git diff HEAD -- "$file" | delta --paging=always
  else
    git diff --color=always HEAD -- "$file" | less -R
  fi
elif [[ "$state" == "??" ]]; then
  if command -v bat &>/dev/null; then
    bat --color=always --paging=always -- "$file"
  else
    less -- "$file"
  fi
else
  if command -v delta &>/dev/null; then
    git diff HEAD -- "$file" | delta --paging=always
  else
    git diff --color=always HEAD -- "$file" | less -R
  fi
fi
ENTER

# --- Ctrl-D: drill into folder (nested fzf) ---
cat > "$TMPDIR_GIT/drill.sh" << 'DRILL'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
TMPDIR_GIT="$1"; shift
line="$1"
file="$(parse_file "$line")"
state="${line:0:2}"
if [[ ! -d "$file" ]]; then
  exec "$TMPDIR_GIT/enter.sh" "$line"
fi
# -uall expands untracked dirs into individual files
git status --short -uall -- "$file" | fzf \
  --ansi --no-sort \
  --header=" $file/  enter: diff  esc: back" \
  --header-first \
  --preview="$TMPDIR_GIT/preview.sh {}" \
  --preview-window="right:75%:wrap" \
  --bind="enter:execute($TMPDIR_GIT/enter.sh {})" \
  --bind="esc:abort,q:abort" \
  --color="pointer:#7aa2f7,header:#7aa2f7,info:#3b3b4f,border:#3b3b4f"
DRILL

# --- Ctrl-T: tree pager for folders ---
cat > "$TMPDIR_GIT/tree-view.sh" << 'TREEVIEW'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
line="$1"
file="$(parse_file "$line")"
if [[ -d "$file" ]]; then
  if command -v tree &>/dev/null; then
    tree -C -L 3 "$file" | less -R
  else
    ls -laR "$file" | less
  fi
else
  if command -v bat &>/dev/null; then
    bat --color=always --paging=always -- "$file"
  else
    less -- "$file"
  fi
fi
TREEVIEW

chmod +x "$TMPDIR_GIT"/{preview,enter,drill,tree-view}.sh

# --- Launch fzf ---
echo "$STATUS" | fzf \
  --ansi \
  --no-sort \
  --header=" enter: diff  ctrl-d: drill  ctrl-t: tree  q: close" \
  --header-first \
  --preview="$TMPDIR_GIT/preview.sh {}" \
  --preview-window="right:75%:wrap" \
  --bind="enter:execute($TMPDIR_GIT/enter.sh {})" \
  --bind="ctrl-d:execute($TMPDIR_GIT/drill.sh $TMPDIR_GIT {})" \
  --bind="ctrl-t:execute($TMPDIR_GIT/tree-view.sh {})" \
  --bind="esc:abort,q:abort" \
  --color="pointer:#7aa2f7,header:#7aa2f7,info:#3b3b4f,border:#3b3b4f"
