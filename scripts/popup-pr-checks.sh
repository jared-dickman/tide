#!/usr/bin/env bash
# TIDE F5 — PR Checks (GitHub CI Status)
# fzf browser with status colors, sorted: fail → pending → skip → pass
# Enter: open check URL in browser  |  r: reload  |  esc: close
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

# ── Theme ──
ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Guard: not a git repo ──
GIT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    printf "\n  %s%sPR CHECKS%s\n" "$ACCENT" "$BOLD" "$RESET"
    printf "  %sNot a git repository%s\n\n" "$DIM" "$RESET"
    read -rsn1; exit 0
}
cd "$GIT_ROOT"

# ── Guard: no PR for current branch ──
PR_JSON="$(gh pr view --json number,title 2>/dev/null)" || {
    printf "\n  %s%sPR CHECKS%s\n" "$ACCENT" "$BOLD" "$RESET"
    printf "  %sNo PR found for branch: %s%s\n\n" "$DIM" "$(git branch --show-current)" "$RESET"
    read -rsn1; exit 0
}

PR_NUM="$(echo "$PR_JSON" | jq -r '.number')"
PR_TITLE="$(echo "$PR_JSON" | jq -r '.title')"

# ── Temp dir for helper scripts ──
TMPDIR_PR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_PR"' EXIT

# ── Fetch + format checks (shared function written to disk for reload) ──
cat > "$TMPDIR_PR/fetch.sh" << FETCH
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
cd "$GIT_ROOT"
checks_json="\$(gh pr checks "$PR_NUM" --json name,bucket,link 2>/dev/null)" || {
    echo "  No checks found"
    exit 0
}
echo "\$checks_json" | jq -r '
    def sort_key:
        if .bucket == "fail" then 0
        elif .bucket == "pending" then 1
        elif .bucket == "cancel" then 2
        elif .bucket == "skipping" then 3
        else 4
        end;
    sort_by(sort_key) | .[] |
    (if .bucket == "fail" then "✗ FAIL"
     elif .bucket == "pending" then "◷ PEND"
     elif .bucket == "cancel" then "⊘ CNCL"
     elif .bucket == "skipping" then "⊘ SKIP"
     else "✓ PASS"
     end) as \$status |
    "\(\$status)\t\(.name)\t\(.link)"
'
FETCH
chmod +x "$TMPDIR_PR/fetch.sh"

# ── Preview script ──
cat > "$TMPDIR_PR/preview.sh" << 'PREVIEW'
#!/usr/bin/env bash
line="$1"
url="$(echo "$line" | awk -F'\t' '{print $3}')"
name="$(echo "$line" | awk -F'\t' '{print $2}')"
status="$(echo "$line" | awk -F'\t' '{print $1}')"

RED='\033[38;2;243;139;168m'
GREEN='\033[38;2;166;227;161m'
YELLOW='\033[38;2;249;226;175m'
GRAY='\033[38;2;108;112;134m'
BOLD='\033[1m'
RESET='\033[0m'

printf "\n"
case "$status" in
    *FAIL*) printf "  ${RED}${BOLD}%s${RESET}\n" "$status" ;;
    *PEND*) printf "  ${YELLOW}${BOLD}%s${RESET}\n" "$status" ;;
    *PASS*) printf "  ${GREEN}${BOLD}%s${RESET}\n" "$status" ;;
    *)      printf "  ${GRAY}${BOLD}%s${RESET}\n" "$status" ;;
esac
printf "\n  ${BOLD}%s${RESET}\n" "$name"
if [[ -n "$url" && "$url" != "null" ]]; then
    printf "\n  ${GRAY}%s${RESET}\n" "$url"
fi
PREVIEW
chmod +x "$TMPDIR_PR/preview.sh"

# ── Fetch initial checks ──
CHECKS="$("$TMPDIR_PR/fetch.sh")"
if [[ -z "$CHECKS" || "$CHECKS" == *"No checks found"* ]]; then
    printf "\n  %s%sPR CHECKS%s  %s#%s%s\n" "$ACCENT" "$BOLD" "$RESET" "$DIM" "$PR_NUM" "$RESET"
    printf "  %s%s%s\n" "$DIM" "$PR_TITLE" "$RESET"
    printf "\n  %sNo checks found%s\n\n" "$DIM" "$RESET"
    read -rsn1; exit 0
fi

# ── Count statuses for header ──
FAIL_CT="$(echo "$CHECKS" | grep -c '✗ FAIL' || true)"
PEND_CT="$(echo "$CHECKS" | grep -c '◷ PEND' || true)"
PASS_CT="$(echo "$CHECKS" | grep -c '✓ PASS' || true)"
TOTAL="$(echo "$CHECKS" | wc -l | tr -d ' ')"

if [[ "$FAIL_CT" -gt 0 ]]; then
    SUMMARY="  ✗ ${FAIL_CT} fail  ◷ ${PEND_CT} pend  ✓ ${PASS_CT} pass  (${TOTAL} total)"
elif [[ "$PEND_CT" -gt 0 ]]; then
    SUMMARY="  ◷ ${PEND_CT} pending  ✓ ${PASS_CT} pass  (${TOTAL} total)"
else
    SUMMARY="  ✓ All ${TOTAL} checks passed"
fi

# ── Launch fzf ──
# Tab-delimited: status\tname\turl — show first two, URL hidden but accessible
echo "$CHECKS" | fzf \
    --ansi \
    --no-sort \
    --reverse \
    --delimiter='\t' \
    --with-nth=1,2 \
    --header="PR #${PR_NUM}: ${PR_TITLE}
${SUMMARY}
  enter: open in browser  │  r: reload  │  esc: close" \
    --header-first \
    --preview="$TMPDIR_PR/preview.sh {}" \
    --preview-window="right:40%:wrap" \
    --bind="enter:execute-silent(open {3})+abort" \
    --bind="r:reload($TMPDIR_PR/fetch.sh)" \
    --bind="esc:abort" \
    --color="pointer:#7aa2f7,header:#7aa2f7,info:#3b3b4f,border:#3b3b4f"
