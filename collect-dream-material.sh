#!/usr/bin/env bash
# collect-dream-material.sh — Collect Claude Code session activity for a given day
#
# Scans ~/.claude/projects/ for session JSONL files, extracts user prompts,
# groups them by project, and outputs structured markdown.
# Designed as input for an LLM to synthesize into a dream image prompt.
#
# Requirements: bash 4+, jq
# Tested on: Linux (GNU coreutils). macOS needs `brew install coreutils` for gdate.

set -uo pipefail

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS] [YYYY-MM-DD]

Collect Claude Code session prompts for a single day.

Arguments:
  YYYY-MM-DD    Target date (default: today)

Options:
  -n NUM        Max prompts per project (default: 15)
  -d DIR        Claude projects directory (default: ~/.claude/projects)
  -h, --help    Show this help

Output: Markdown with user prompts grouped by project.
EOF
  exit 0
}

# --- Parse arguments ---
MAX_PROMPTS=15
PROJECTS_DIR="$HOME/.claude/projects"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage ;;
    -n) MAX_PROMPTS="$2"; shift 2
        if ! [[ "$MAX_PROMPTS" =~ ^[0-9]+$ ]]; then
          echo "Error: -n requires a number, got '$MAX_PROMPTS'." >&2; exit 1
        fi ;;
    -d) PROJECTS_DIR="$2"; shift 2 ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) TARGET_DATE="$1"; shift ;;
  esac
done

TARGET_DATE="${TARGET_DATE:-$(date +%Y-%m-%d)}"

# --- Validate ---
if ! command -v jq &>/dev/null; then
  echo "Error: jq is required but not installed." >&2
  exit 1
fi

if ! [[ "$TARGET_DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "Error: Invalid date format '$TARGET_DATE'. Use YYYY-MM-DD." >&2
  exit 1
fi

if [ ! -d "$PROJECTS_DIR" ]; then
  echo "Error: Projects directory not found: $PROJECTS_DIR" >&2
  exit 1
fi

# --- Date-aware touch (GNU vs BSD) ---
date_cmd="date"
if ! date -d "2000-01-01" +%s &>/dev/null 2>&1; then
  if command -v gdate &>/dev/null; then
    date_cmd="gdate"
  else
    echo "Error: GNU date required. On macOS: brew install coreutils" >&2
    exit 1
  fi
fi

MARKER=$(mktemp)
MARKER_END=$(mktemp)
trap 'rm -f "$MARKER" "$MARKER_END"' EXIT

touch -d "$($date_cmd -d "$TARGET_DATE 00:00:00" +%Y-%m-%dT%H:%M:%S)" "$MARKER"
touch -d "$($date_cmd -d "$TARGET_DATE 23:59:59" +%Y-%m-%dT%H:%M:%S)" "$MARKER_END"

# --- Find session files for target date ---
mapfile -t SESSION_FILES < <(find "$PROJECTS_DIR" -maxdepth 2 -name "*.jsonl" \
  ! -path "*/subagents/*" \
  -newer "$MARKER" \
  ! -newer "$MARKER_END" \
  2>/dev/null | sort)

echo "# Dream Material for $TARGET_DATE"
echo ""

if [ ${#SESSION_FILES[@]} -eq 0 ]; then
  echo "No sessions found for $TARGET_DATE."
  exit 0
fi

# --- Extract project name from session JSONL ---
# Uses the cwd field from the session file itself (first occurrence).
# Falls back to the directory name if cwd is not available.
get_project_name() {
  local session_file="$1"
  local cwd
  cwd=$(jq -r 'select(.cwd != null) | .cwd' "$session_file" 2>/dev/null | head -1)
  if [ -z "$cwd" ]; then
    basename "$(dirname "$session_file")"
    return
  fi
  # For paths inside a known project container (repos/, projects/, src/),
  # return the first directory after that container.
  # For everything else (like ~/ or /tmp), use the last two path segments.
  local name
  if [[ "$cwd" =~ /(repos|projects|src)/(.+)$ ]]; then
    name="${BASH_REMATCH[2]}"
    # Take only the first path segment (the repo name)
    echo "${name%%/*}"
  else
    # Use last two segments for context: "home/jodli" → "~", "/tmp/foo" → "tmp/foo"
    if [ "$cwd" = "$HOME" ]; then
      echo "~"
    elif [[ "$cwd" == "$HOME/"* ]]; then
      echo "~/${cwd#"$HOME/"}"
    else
      echo "$cwd"
    fi
  fi
}

# --- jq filter: extract user prompts, strip system noise ---
JQ_FILTER='
  select(.type == "user") |
  .message.content |
  if type == "string" then .
  elif type == "array" then
    [.[] | select(.type == "text") | .text] | join(" ")
  else empty
  end |
  select(test("^<(task-|system-|local-command|command-|output-file|tool-use-id|status>|summary>|result>)") | not) |
  gsub("<[^>]+>"; "") |
  gsub("^\\s+|\\s+$"; "") |
  select(length > 0)
'

# --- Group session files by project ---
declare -A PROJECT_PROMPTS
declare -a PROJECT_ORDER

for session_file in "${SESSION_FILES[@]}"; do
  project_name=$(get_project_name "$session_file")

  prompts=$(jq -r "$JQ_FILTER" "$session_file" 2>/dev/null || true)
  if [ -z "$prompts" ]; then
    continue
  fi

  if [ -z "${PROJECT_PROMPTS[$project_name]+x}" ]; then
    PROJECT_ORDER+=("$project_name")
    PROJECT_PROMPTS[$project_name]=""
  fi

  PROJECT_PROMPTS[$project_name]+="$prompts"$'\n'
done

# --- Output ---
PROJECT_COUNT=0
for project_name in "${PROJECT_ORDER[@]}"; do
  raw="${PROJECT_PROMPTS[$project_name]}"
  cleaned=$(echo "$raw" | sed '/^$/d' | awk '!seen[$0]++' | head -"$MAX_PROMPTS")

  if [ -z "$cleaned" ]; then
    continue
  fi

  PROJECT_COUNT=$((PROJECT_COUNT + 1))
  echo "## Project: $project_name"
  echo ""
  echo "$cleaned" | while IFS= read -r line; do
    echo "- ${line:0:200}"
  done
  echo ""
done

echo "---"
echo "**$PROJECT_COUNT projects**, **${#SESSION_FILES[@]} sessions** on $TARGET_DATE"
