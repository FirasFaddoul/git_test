#!/usr/bin/env bash
# Install pstack (poteto-mode) + cursor-team-kit into local Cursor on macOS/Linux.
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/FirasFaddoul/git_test/main/scripts/install-pstack-local.sh | bash
# Or from a clone:
#   ./scripts/install-pstack-local.sh

set -euo pipefail

CURSOR_HOME="${CURSOR_HOME:-$HOME/.cursor}"
SKILLS_DIR="$CURSOR_HOME/skills"
AGENTS_DIR="$CURSOR_HOME/agents"
RULES_DIR="$CURSOR_HOME/rules"
TMP_DIR="${TMPDIR:-/tmp}/cursor-pstack-install-$$"
REPO_URL="${PSTACK_PLUGINS_REPO:-https://github.com/cursor/plugins.git}"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

echo "Installing pstack + cursor-team-kit into $CURSOR_HOME"
mkdir -p "$SKILLS_DIR" "$AGENTS_DIR" "$RULES_DIR"

if ! command -v git >/dev/null 2>&1; then
  echo "error: git is required" >&2
  exit 1
fi

git clone --depth 1 --filter=blob:none --sparse "$REPO_URL" "$TMP_DIR"
(
  cd "$TMP_DIR"
  git sparse-checkout set pstack cursor-team-kit
)

install_skills() {
  local src="$1"
  local count=0
  for skill in "$src"/*/; do
    [ -f "${skill}SKILL.md" ] || continue
    name=$(basename "$skill")
    rm -rf "$SKILLS_DIR/$name"
    cp -a "$skill" "$SKILLS_DIR/$name"
    count=$((count + 1))
  done
  echo "  $count skills from $(basename "$(dirname "$src")")"
}

install_skills "$TMP_DIR/pstack/skills"
install_skills "$TMP_DIR/cursor-team-kit/skills"

for agent_dir in "$TMP_DIR/pstack/agents" "$TMP_DIR/cursor-team-kit/agents"; do
  [ -d "$agent_dir" ] || continue
  cp -a "$agent_dir"/* "$AGENTS_DIR/" 2>/dev/null || true
done

cat > "$RULES_DIR/pstack-models.mdc" << 'EOF'
---
description: pstack per-role model choices (overrides skill defaults)
alwaysApply: true
---
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Task `model`). Alias entries in a panel list still count toward its fan-out.
feature, refactoring: inherit-parent
bug-fix: inherit-parent
perf-issue: inherit-parent
hillclimb: inherit-parent
judgment and prose: inherit-parent
hardest tasks: inherit-parent
how explorer: inherit-parent
how explainer: inherit-parent
how critics: inherit-parent
why investigators: inherit-parent
why synthesizer: inherit-parent
reflect tooling: inherit-parent
reflect judgment, divergent, synthesizer: inherit-parent
arena runners: inherit-parent
arena cross-judge pool: inherit-parent
swarm workers: inherit-parent
architect runners: inherit-parent
interrogate reviewers: inherit-parent
EOF

echo ""
echo "Done."
echo "  Skills:  $SKILLS_DIR ($(ls -1 "$SKILLS_DIR" | wc -l | tr -d ' ') total)"
echo "  Agents:  $AGENTS_DIR"
echo "  Models:  $RULES_DIR/pstack-models.mdc"
echo ""
echo "Next steps:"
echo "  1. Quit and reopen Cursor (or start a new Agent chat)."
echo "  2. Run /setup-pstack to map models per role (optional)."
echo "  3. Run /poteto-mode <task> to use poteto's style."
