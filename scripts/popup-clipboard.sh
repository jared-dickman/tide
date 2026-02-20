#!/usr/bin/env bash
# TIDE F9 — Clipboard (placeholder)
# TODO: clipboard history with 1-9 quick paste

ACCENT='\033[38;2;122;162;247m'
DIM='\033[38;2;59;59;79m'
BOLD='\033[1m'
RESET='\033[0m'

clear
printf "\n  ${ACCENT}${BOLD}CLIPBOARD${RESET}\n"
printf "  ${DIM}────────────────────────────────${RESET}\n\n"
printf "  ${DIM}[placeholder — clipboard history coming]${RESET}\n\n"
printf "  ${DIM}Press any key to close${RESET}\n"
read -rsn1
