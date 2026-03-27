# claude-dream-visual

Turn your daily Claude Code sessions into surreal dream image prompts.

A shell script collects your session activity for a given day, and a Claude Code command synthesizes it into a narrative + image generation prompt you can paste into any image model.

## What it does

1. **`collect-dream-material.sh`** scans `~/.claude/projects/` for session JSONL files, extracts your prompts, filters out system noise, and groups them by project.
2. **`/dream-visual`** (Claude Code command) takes that output and asks Claude to synthesize a surreal dream narrative + an image generation prompt — transforming technical work into visual metaphors.

Example: a day of debugging auth, reviewing PRs, and planning a migration becomes a dream about "rewiring a cathedral's foundation while ghostly messengers carry scrolls between towers."

## Installation

```bash
# Copy the collector script
cp collect-dream-material.sh ~/.claude/scripts/
chmod +x ~/.claude/scripts/collect-dream-material.sh

# Copy the command
cp dream-visual.md ~/.claude/commands/
```

Make sure `~/.claude/scripts/` exists (`mkdir -p ~/.claude/scripts/`).

## Usage

Inside Claude Code:

```
/dream-visual           # today's sessions
/dream-visual 2025-06-15  # specific date
```

Or run the collector standalone:

```bash
~/.claude/scripts/collect-dream-material.sh              # today
~/.claude/scripts/collect-dream-material.sh 2025-06-15   # specific date
~/.claude/scripts/collect-dream-material.sh -n 20        # max 20 prompts per project
~/.claude/scripts/collect-dream-material.sh --help
```

## Requirements

- **bash 4+**
- **jq**
- GNU coreutils (on macOS: `brew install coreutils`)
- Claude Code (for the `/dream-visual` command)

## How it works

Claude Code stores session transcripts as JSONL files in `~/.claude/projects/<encoded-path>/`. The collector script:

1. Finds all session files modified on the target date
2. Extracts the real working directory from each session's `cwd` field
3. Pulls out user prompts, strips XML/system noise
4. Deduplicates across branched sessions of the same project
5. Outputs clean markdown grouped by project

The command then feeds this to Claude with instructions to create metaphorical, surreal dream imagery — no computers, no screens, just visual metaphors for what you worked on.

## Privacy note

The collector outputs your raw prompts from session files. These may contain sensitive information (credentials, internal project names, company data). The script is read-only and never sends data anywhere — output goes to stdout only. Review the output before sharing or piping it to external services.

## Beyond Claude Code

The collector script is specific to Claude Code's JSONL format, but the `/dream-visual` command itself just needs markdown with grouped prompts/notes as input. You could adapt this for other AI coding tools that store session data — Cursor, Cline, Windsurf, Aider — or even feed it plain markdown from any source (journal entries, git commit messages, calendar events, etc.). As long as the input is structured text describing what happened in a day, the dream synthesis works.

## License

MIT
