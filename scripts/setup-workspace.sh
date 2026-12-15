#!/usr/bin/env bash
# Copies the workspace files (CLAUDE.md and .claude/commands) into the parent folder,
# so Claude Code can see both repositories when you open the parent folder.
# Run from anywhere:  bash slotwise-api/scripts/setup-workspace.sh
# Run it again whenever you change files in slotwise-api/workspace/.
set -euo pipefail
API_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PARENT="$(dirname "$API_DIR")"
cp "$API_DIR/workspace/CLAUDE.md" "$PARENT/CLAUDE.md"
mkdir -p "$PARENT/.claude/commands"
cp "$API_DIR/workspace/.claude/commands/"*.md "$PARENT/.claude/commands/"
echo "Workspace files copied to: $PARENT"
[ -d "$PARENT/slotwise-web" ] || echo "Note: $PARENT/slotwise-web not found. Clone the frontend repository next to slotwise-api."
