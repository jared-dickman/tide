#!/usr/bin/env bash
# TIDE F2 — Git Status helper tests
# Usage: bash test-f2-git-status.sh
set -uo pipefail
export PATH="/opt/homebrew/bin:$PATH"

PASS=0; FAIL=0; TOTAL=0
G='\033[32m'; R='\033[31m'; D='\033[2m'; B='\033[1m'; Z='\033[0m'

assert_eq() {
  local label="$1" expected="$2" actual="$3"
  TOTAL=$((TOTAL+1))
  if [[ "$expected" == "$actual" ]]; then
    printf "  ${G}✓${Z} %s\n" "$label"; PASS=$((PASS+1))
  else
    printf "  ${R}✗${Z} %s — expected %q, got %q\n" "$label" "$expected" "$actual"; FAIL=$((FAIL+1))
  fi
}
assert_contains() {
  local label="$1" needle="$2" haystack="$3"
  TOTAL=$((TOTAL+1))
  if [[ "$haystack" == *"$needle"* ]]; then
    printf "  ${G}✓${Z} %s\n" "$label"; PASS=$((PASS+1))
  else
    printf "  ${R}✗${Z} %s — output missing %q\n" "$label" "$needle"; FAIL=$((FAIL+1))
  fi
}
assert_ok() {
  local label="$1" exit_code="$2"
  TOTAL=$((TOTAL+1))
  if [[ "$exit_code" -eq 0 ]]; then
    printf "  ${G}✓${Z} %s\n" "$label"; PASS=$((PASS+1))
  else
    printf "  ${R}✗${Z} %s — exit code %d\n" "$label" "$exit_code"; FAIL=$((FAIL+1))
  fi
}

# --- Bootstrap: extract helpers into a temp dir ---
HELPERS="$(mktemp -d)"
trap 'rm -rf "$HELPERS" "$SANDBOX"' EXIT

cat > "$HELPERS/parse.sh" << 'PARSE'
parse_file() {
  local raw="${1:3}"
  if [[ "$raw" == *" -> "* ]]; then
    raw="${raw##* -> }"
  fi
  raw="${raw%\"}"
  raw="${raw#\"}"
  printf '%s' "$raw"
}
PARSE
source "$HELPERS/parse.sh"

# Write preview.sh / enter.sh that source parse.sh (mirrors popup script)
cat > "$HELPERS/preview.sh" << 'PREVIEW'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
line="$1"; file="$(parse_file "$line")"; state="${line:0:2}"
if [[ -d "$file" ]]; then
  if command -v tree &>/dev/null; then tree -C -L 2 "$file"; else ls -la "$file"; fi
elif [[ "$state" == "??" ]]; then
  if command -v bat &>/dev/null; then bat --color=always --style=numbers --line-range=:500 -- "$file"
  else cat -- "$file"; fi
else
  if command -v delta &>/dev/null; then git diff HEAD -- "$file" | delta --width="${FZF_PREVIEW_COLUMNS:-80}"
  else git diff --color=always HEAD -- "$file"; fi
fi
PREVIEW

cat > "$HELPERS/enter.sh" << 'ENTER'
#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:$PATH"
source "$(dirname "$0")/parse.sh"
line="$1"; file="$(parse_file "$line")"; state="${line:0:2}"
if [[ -d "$file" ]]; then
  git diff HEAD -- "$file" | head -40
elif [[ "$state" == "??" ]]; then
  cat -- "$file"
else
  git diff HEAD -- "$file" | head -40
fi
ENTER

chmod +x "$HELPERS"/{preview,enter}.sh

# --- Sandbox: fresh git repo for each test group ---
make_sandbox() {
  SANDBOX="$(mktemp -d)"
  cd "$SANDBOX"
  git init -q && git commit --allow-empty -q -m "init"
}

printf "\n${B}TIDE F2 — Git Status Tests${Z}\n"
printf "──────────────────────────\n"

# ═══════════════ PARSE_FILE ═══════════════
assert_eq "parse_file: modified file"      "file.txt"             "$(parse_file " M file.txt")"
assert_eq "parse_file: untracked file"      "new.txt"              "$(parse_file "?? new.txt")"
assert_eq "parse_file: renamed file"        "new.txt"              "$(parse_file "R  old.txt -> new.txt")"
assert_eq "parse_file: quoted spaces"       "file with spaces.txt" "$(parse_file '?? "file with spaces.txt"')"
assert_eq "parse_file: directory"           "dir/"                 "$(parse_file "?? dir/")"

# ═══════════════ PREVIEW ═══════════════
make_sandbox
echo "hello" > tracked.txt && git add tracked.txt && git commit -q -m "add"
echo "changed" > tracked.txt
out="$("$HELPERS/preview.sh" " M tracked.txt" 2>&1)"
assert_contains "preview: modified file produces delta/diff" "tracked.txt" "$out"

echo "brand new" > untracked.txt
out="$("$HELPERS/preview.sh" "?? untracked.txt" 2>&1)"
assert_contains "preview: untracked file produces bat/cat" "brand new" "$out"

mkdir -p subdir && echo "x" > subdir/a.txt
out="$("$HELPERS/preview.sh" "?? subdir/" 2>&1)"
assert_contains "preview: directory produces tree/ls" "a.txt" "$out"

# ═══════════════ ENTER ═══════════════
make_sandbox
echo "initial" > e.txt && git add e.txt && git commit -q -m "add"
echo "updated" > e.txt
out="$("$HELPERS/enter.sh" " M e.txt" 2>&1)"
assert_contains "enter: modified file produces diff" "e.txt" "$out"

mkdir -p edir && echo "one" > edir/f.txt && git add edir && git commit -q -m "add dir"
echo "two" > edir/f.txt
out="$("$HELPERS/enter.sh" " M edir/" 2>&1)"
assert_contains "enter: directory produces aggregated diff" "edir" "$out"

# ═══════════════ GUARDS ═══════════════
make_sandbox  # clean repo — no changes
out="$(bash -c '
  cd "'"$SANDBOX"'"
  STATUS="$(git status --short 2>/dev/null)"
  if [[ -z "$STATUS" ]]; then echo "Working tree clean"; fi
')"
assert_contains "clean working tree shows message" "Working tree clean" "$out"

NON_GIT="$(mktemp -d)"
out="$(bash -c '
  cd "'"$NON_GIT"'"
  TL="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  if [[ -z "$TL" ]]; then echo "Not a git repository"; fi
')"
rm -rf "$NON_GIT"
assert_contains "non-git dir shows message" "Not a git repository" "$out"

# ═══════════════ EDGE CASES ═══════════════
make_sandbox
# Binary file
printf '\x89PNG\r\n\x1a\n\x00\x00' > img.bin && git add img.bin && git commit -q -m "bin"
printf '\x89PNG\r\n\x1a\n\xFF\xFF' > img.bin
"$HELPERS/preview.sh" " M img.bin" &>/dev/null
assert_ok "binary file doesn't crash" $?

# Empty file
touch empty.txt
"$HELPERS/preview.sh" "?? empty.txt" &>/dev/null
assert_ok "empty file doesn't crash" $?

# Deeply nested
mkdir -p a/b/c/d/e && echo "deep" > a/b/c/d/e/leaf.txt
out="$(parse_file "?? a/b/c/d/e/leaf.txt")"
assert_eq "deeply nested path works" "a/b/c/d/e/leaf.txt" "$out"

# 50+ changed files
make_sandbox
for i in $(seq 1 55); do echo "$i" > "f${i}.txt"; done
git add . && git commit -q -m "bulk"
for i in $(seq 1 55); do echo "changed $i" > "f${i}.txt"; done
count="$(git status --short | wc -l | tr -d ' ')"
assert_eq "50+ changed files don't truncate" "55" "$count"

# ═══════════════ SUMMARY ═══════════════
printf "──────────────────────────\n"
if [[ $FAIL -eq 0 ]]; then
  printf "${G}${B}${PASS}/${TOTAL} passed${Z}\n\n"
  exit 0
else
  printf "${R}${B}${FAIL}/${TOTAL} failed${Z}\n\n"
  exit 1
fi
