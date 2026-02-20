#!/usr/bin/env bash
# TIDE F3 — Commits (Two-Level Drill-Down)
# Level 1: git log → fzf with stat preview
# Level 2: select commit → browse changed files with diff preview
# ESC goes back, q exits entirely

set -uo pipefail  # no -e: fzf returns 130 on ESC, which is normal flow

# ── Ensure homebrew tools are on PATH ──
[[ -d /opt/homebrew/bin ]] && export PATH="/opt/homebrew/bin:$PATH"

# ── Theme ──
DIM='\033[38;2;59;59;79m'
RESET='\033[0m'

# ── Navigate to git root ──
GIT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    printf "\n  %bNot a git repository%b\n" "$DIM" "$RESET"
    read -rsn1
    exit 0
}
cd "$GIT_ROOT" || exit 1

# ── Resolve tools (graceful fallback) ──
DELTA="$(command -v delta 2>/dev/null || true)"

diff_cmd() {
    if [[ -n "$DELTA" ]]; then
        echo "delta --width=\$FZF_PREVIEW_COLUMNS"
    else
        echo "cat"
    fi
}

# ── Level 2: File-level diff for a single commit ──
browse_commit_files() {
    local hash="$1"
    local short="${hash:0:7}"

    local files
    files="$(git diff-tree --no-commit-id --name-only -r "$hash" 2>/dev/null)"
    [[ -z "$files" ]] && return 0

    echo "$files" | fzf \
        --ansi \
        --header="  ${short} files  │  enter: full diff  │  esc: back" \
        --preview="git show ${hash} -- {} 2>/dev/null | $(diff_cmd)" \
        --preview-window="right:75%:wrap" \
        --bind="enter:execute(git show ${hash} -- {} 2>/dev/null | $(diff_cmd) | less -R)" \
        --bind="esc:abort" \
        --color="bg+:#1e1e2e,fg+:#cdd6f4,hl:#f38ba8,hl+:#f38ba8,info:#89b4fa,prompt:#89b4fa,pointer:#f5c2e7,marker:#a6e3a1,spinner:#f5e0dc,header:#7f849c" \
        || true  # ESC returns 130 — swallow it to return to Level 1
}

# ── Level 1: Commit browser ──
while true; do
    HASH=$(
        git log --oneline --color=always -50 | fzf \
            --ansi \
            --header="  commits  │  enter: browse files  │  esc/q: quit" \
            --preview='git show --stat --color=always {1} 2>/dev/null' \
            --preview-window="right:60%:wrap" \
            --bind="esc:abort" \
            --color="bg+:#1e1e2e,fg+:#cdd6f4,hl:#f38ba8,hl+:#f38ba8,info:#89b4fa,prompt:#89b4fa,pointer:#f5c2e7,marker:#a6e3a1,spinner:#f5e0dc,header:#7f849c" \
            --no-mouse \
        | awk '{print $1}'
    ) || break  # ESC/q exits the loop

    [[ -z "$HASH" ]] && break

    # Drill into Level 2 — ESC returns here, loops back to Level 1
    browse_commit_files "$HASH"
done
