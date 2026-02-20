#!/usr/bin/env bash
# TIDE F1 — Help popup (matches reference screenshot exactly)

ACCENT='\033[38;2;122;162;247m'   # #7aa2f7
ACCENT2='\033[38;2;187;154;247m'  # #bb9af7
DIM='\033[38;2;59;59;79m'         # #3b3b4f
WARN='\033[38;2;247;118;142m'     # #f7768e
OK='\033[38;2;158;206;106m'       # #9ece6a
FG='\033[38;2;224;224;224m'       # #e0e0e0
BOLD='\033[1m'
RESET='\033[0m'

clear

COLS=$(tput cols)

# Draw a full-width horizontal line
draw_line() {
  printf "${ACCENT}"
  printf '%*s' "$COLS" '' | tr ' ' '-'
  printf "${RESET}\n"
}

# Inner horizontal rule (indented)
draw_hr() {
  local width=$((COLS - 8))
  printf "    ${ACCENT}"
  printf '%*s' "$width" '' | tr ' ' '-'
  printf "${RESET}\n"
}

draw_line
echo ""
printf "    ${ACCENT}${BOLD}HELP${RESET}\n"
draw_hr
echo ""

# CODE & GIT
printf "    ${ACCENT}${BOLD}CODE & GIT${RESET}\n"
printf "    ${ACCENT2}${BOLD}F2${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Git Status" "Changed files + side-by-side diff"
printf "    ${ACCENT2}${BOLD}F3${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Commits" "Browse history -> files -> diffs"
printf "    ${ACCENT2}${BOLD}F4${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Code Search" "Ripgrep codebase with live preview"
echo ""

# NAVIGATE
printf "    ${ACCENT}${BOLD}NAVIGATE${RESET}\n"
printf "    ${ACCENT2}${BOLD}F5${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "PR Checks" "CI pipeline status (r = refresh)"
printf "    ${ACCENT2}${BOLD}F6${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Files" "Directory browser + file preview"
printf "    ${ACCENT2}${BOLD}F7${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "AI Chat" "Quick Claude questions (h = history)"
echo ""

# PRODUCTIVITY
printf "    ${ACCENT}${BOLD}PRODUCTIVITY${RESET}\n"
printf "    ${ACCENT2}${BOLD}F8${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Scratchpad" "Persistent notes (opens vim)"
printf "    ${ACCENT2}${BOLD}F9${RESET}   ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Clipboard" "Recent copies (1-9 to paste)"
printf "    ${ACCENT2}${BOLD}F10${RESET}  ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Timer" "Pomodoro with voice notification"
echo ""

# CAPTURE & DISCOVER
printf "    ${ACCENT}${BOLD}CAPTURE & DISCOVER${RESET}\n"
printf "    ${ACCENT2}${BOLD}F11${RESET}  ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Vibes" "Weather + random thought"
printf "    ${ACCENT2}${BOLD}F12${RESET}  ${FG}%-16s${RESET} ${DIM}%s${RESET}\n" "Velocity" "Impact dashboard + quick capture"
echo ""

draw_hr
printf "    ${FG}${BOLD}ESC${RESET} ${DIM}close${RESET}      ${FG}${BOLD}q${RESET} ${DIM}back${RESET}       ${FG}${BOLD}Enter${RESET} ${DIM}select${RESET}\n"
draw_line

# Wait for input
while true; do
  read -rsn1 key
  case "$key" in
    q|$'\e') exit 0 ;;
    *) exit 0 ;;
  esac
done
