#!/usr/bin/env bash
# TIDE F7 — AI Chat (Claude REPL)
# Stateless Q&A via `claude -p`. History saved to ~/.claude/chat-history.md
# Commands: h = last 30 lines of history, q = quit

set -euo pipefail

ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
FG='\033[38;2;224;224;224m'
BOLD='\033[1m'
RESET='\033[0m'
HISTORY="$HOME/.claude/chat-history.md"
WRAP=60

touch "$HISTORY"
clear
printf "\n  ${ACCENT}${BOLD}AI CHAT${RESET}  ${DIM}(h=history q=quit)${RESET}\n"
printf "  ${DIM}$(printf '─%.0s' {1..34})${RESET}\n\n"

while true; do
    printf "${ACCENT}>${RESET} "
    read -r input || break

    # strip leading/trailing whitespace
    input="$(echo "$input" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    [[ -z "$input" ]] && continue

    case "$input" in
        q|Q|quit|exit)
            break
            ;;
        h|H|history)
            printf "\n  ${DIM}── recent history ──${RESET}\n"
            tail -30 "$HISTORY" | while IFS= read -r line; do
                printf "  ${FG}%s${RESET}\n" "$line"
            done
            printf "\n"
            continue
            ;;
    esac

    # append question to history
    printf "\n## Q: %s\n" "$input" >> "$HISTORY"

    # call claude in print mode (stateless, no tools)
    printf "  ${DIM}thinking...${RESET}\r"
    response=$(claude -p --no-session-persistence "$input" 2>/dev/null) || {
        printf "  ${DIM}(error — is claude CLI available?)${RESET}\n\n"
        continue
    }

    # clear "thinking..." and display wrapped response
    printf "\r                    \r"
    echo "$response" | fold -s -w "$WRAP" | while IFS= read -r line; do
        printf "  ${FG}%s${RESET}\n" "$line"
    done
    printf "\n"

    # append answer to history
    printf "%s\n" "$response" >> "$HISTORY"
done
