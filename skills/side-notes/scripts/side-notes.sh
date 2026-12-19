#!/usr/bin/env bash
# side-notes.sh: open the Claude desktop app's side-session-notes folder.
#
# Usage: side-notes.sh [current|path|root|latest|list|<session-id>] [--dry-run]
#   current (default)  this session's notes folder; if it has none, the nearest
#                      session up the chain that started it (spawnedFrom)
#   path               the same folder as current, printed only (opens nothing)
#   root | all         the top side-session-notes folder
#   latest             the most recently modified session folder
#   list               list session folders, newest first (opens nothing)
#   <session-id>       a session's folder, by full id, without local_, or a prefix
#   --dry-run          print what would be opened, open nothing
#
# Works in bash 3.2+ on macOS, Linux, Windows (Git Bash / MSYS / Cygwin) and WSL.
# Environment overrides:
#   SIDE_NOTES_APP_DIR  the Claude app data folder (the one holding side-session-notes)
#   SIDE_NOTES_OS       mac | windows | wsl | linux (skip OS detection; for testing)
#
# Reads only. Never creates, changes or deletes anything.

set -u

DRY=0
ARG=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    *) [ -z "$ARG" ] && ARG="$a" ;;
  esac
done
[ -z "$ARG" ] && ARG="current"

die() { echo "side-notes: $*" >&2; exit 1; }

detect_os() {
  if [ -n "${SIDE_NOTES_OS:-}" ]; then echo "$SIDE_NOTES_OS"; return; fi
  case "$(uname -s 2>/dev/null)" in
    Darwin) echo mac ;;
    MINGW*|MSYS*|CYGWIN*) echo windows ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then echo wsl; else echo linux; fi ;;
    *) echo unknown ;;
  esac
}
OS=$(detect_os)

# Windows path -> this shell's path, and back.
to_shell_path() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"
  elif command -v wslpath >/dev/null 2>&1; then wslpath -u "$1"
  else printf '%s\n' "$1"; fi
}
to_windows_path() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"
  elif command -v wslpath >/dev/null 2>&1; then wslpath -w "$1"
  else printf '%s\n' "$1"; fi
}

# Candidate locations of the Claude desktop app's data folder, best first.
app_dir_candidates() {
  if [ -n "${SIDE_NOTES_APP_DIR:-}" ]; then printf '%s\n' "$SIDE_NOTES_APP_DIR"; return; fi
  case "$OS" in
    mac)
      printf '%s\n' "$HOME/Library/Application Support/Claude" ;;
    windows)
      if [ -n "${APPDATA:-}" ]; then printf '%s\n' "$(to_shell_path "$APPDATA")/Claude"; fi
      # Store (MSIX) installs keep app data in a virtualized folder.
      if [ -n "${LOCALAPPDATA:-}" ]; then
        for d in "$(to_shell_path "$LOCALAPPDATA")"/Packages/Claude_*/LocalCache/Roaming/Claude; do
          [ -d "$d" ] && printf '%s\n' "$d"
        done
      fi ;;
    wsl)
      # The desktop app runs on the Windows side; ask Windows where APPDATA is.
      win_appdata=$(cmd.exe /c 'echo %APPDATA%' 2>/dev/null | tr -d '\r')
      if [ -n "$win_appdata" ]; then printf '%s\n' "$(to_shell_path "$win_appdata")/Claude"; fi
      printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/Claude" ;;
    *)
      printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/Claude" ;;
  esac
}

APP=""
FIRST=""
while IFS= read -r c; do
  [ -z "$c" ] && continue
  [ -z "$FIRST" ] && FIRST="$c"
  if [ -d "$c/side-session-notes" ] || [ -d "$c/claude-code-sessions" ]; then APP="$c"; break; fi
done <<EOF
$(app_dir_candidates)
EOF
[ -n "$APP" ] || die "no Claude desktop app data found (looked in: ${FIRST:-nowhere}). Set SIDE_NOTES_APP_DIR to the folder that holds side-session-notes."

NOTES="$APP/side-session-notes"
[ -d "$NOTES" ] || die "$NOTES does not exist yet: no session in this app has written side-session notes."

open_path() {
  p="$1"
  if [ "$DRY" = 1 ]; then return 0; fi
  case "$OS" in
    mac) open "$p" ;;
    windows|wsl)
      # explorer.exe exits 1 even when it succeeds.
      explorer.exe "$(to_windows_path "$p")" >/dev/null 2>&1 || true ;;
    *)
      if command -v xdg-open >/dev/null 2>&1; then nohup xdg-open "$p" >/dev/null 2>&1 &
      elif command -v gio >/dev/null 2>&1; then gio open "$p" >/dev/null 2>&1
      else echo "no file manager opener (xdg-open or gio) found; the folder is: $p"; return 0; fi ;;
  esac
}

# The id of the session that started session $1, from the app's session metadata.
parent_of() {
  sid="$1"
  f=""
  if [ -n "${CLAUDE_CODE_ACCOUNT_UUID:-}" ] && [ -n "${CLAUDE_CODE_ORGANIZATION_UUID:-}" ]; then
    f="$APP/claude-code-sessions/$CLAUDE_CODE_ACCOUNT_UUID/$CLAUDE_CODE_ORGANIZATION_UUID/$sid.json"
  fi
  if [ -z "$f" ] || [ ! -f "$f" ]; then
    f=""
    for g in "$APP"/claude-code-sessions/*/*/"$sid.json"; do
      [ -f "$g" ] && { f="$g"; break; }
    done
  fi
  [ -n "$f" ] || return 0
  tr -d '\r\n' < "$f" | sed -n 's/.*"spawnedFrom"[[:space:]]*:[[:space:]]*{[^}]*"sessionId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p'
}

open_current() {
  # $1 = "path": print the folder only, open nothing.
  mode="${1:-open}"
  sid="${CLAUDE_CODE_HOST_SESSION_ID:-}"
  if [ -z "$sid" ]; then
    if [ "$mode" = path ]; then echo "$NOTES"; return; fi
    open_path "$NOTES"
    echo "not running in a Claude desktop app session (CLAUDE_CODE_HOST_SESSION_ID unset); opened top folder: $NOTES"
    return
  fi
  start="$sid"
  chain="$sid"
  depth=0
  while [ "$depth" -le 10 ]; do
    if [ -d "$NOTES/$sid" ]; then
      if [ "$mode" = path ]; then echo "$NOTES/$sid"; return; fi
      open_path "$NOTES/$sid"
      if [ "$depth" = 0 ]; then
        echo "opened this session's notes: $NOTES/$sid"
      else
        echo "no notes for $start; opened ancestor (depth $depth) notes: $NOTES/$sid"
        echo "chain: $chain"
      fi
      return
    fi
    parent=$(parent_of "$sid")
    if [ -z "$parent" ] || [ "$parent" = "$sid" ]; then break; fi
    sid="$parent"
    chain="$chain -> $sid"
    depth=$((depth + 1))
  done
  if [ "$mode" = path ]; then echo "$NOTES"; return; fi
  open_path "$NOTES"
  echo "no notes folder for $start or its ancestors ($chain); opened top folder: $NOTES"
}

case "$ARG" in
  current)
    open_current ;;
  path)
    open_current path ;;
  root|all)
    open_path "$NOTES"; echo "opened top folder: $NOTES" ;;
  latest)
    d=$(ls -td "$NOTES"/*/ 2>/dev/null | head -1)
    [ -n "$d" ] || die "no session folders in $NOTES"
    d="${d%/}"
    open_path "$d"; echo "opened most recently modified: $d" ;;
  list)
    echo "session folders in $NOTES, newest first:"
    ls -lt "$NOTES" | sed 1d ;;
  -h|--help|help)
    sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' ;;
  *)
    id="${ARG#local_}"
    n=0; match=""; all=""
    for d in "$NOTES"/local_"$id"*/; do
      [ -d "$d" ] || continue
      n=$((n + 1)); match="${d%/}"; all="$all
  $(basename "$match")"
    done
    case "$n" in
      0) die "no session folder matches '$ARG' in $NOTES" ;;
      1) open_path "$match"; echo "opened: $match" ;;
      *) echo "'$ARG' matches $n session folders; give more of the id:$all"; exit 1 ;;
    esac ;;
esac
