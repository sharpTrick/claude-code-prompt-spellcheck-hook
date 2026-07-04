#!/usr/bin/env bash
# Installer for the claude-code-spellcheck-hook.
# Copies the hook into your Claude config dir and registers the UserPromptSubmit
# hook in settings.json (with a backup). Idempotent and safe to re-run.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DEST="$CONFIG_DIR/prompt-spellcheck.sh"
SETTINGS="$CONFIG_DIR/settings.json"
CMD="bash $DEST"

command -v jq >/dev/null 2>&1 || { echo "error: jq is required (both to install and to run the hook)." >&2; exit 1; }

mkdir -p "$CONFIG_DIR"
install -m 0755 "$SRC_DIR/prompt-spellcheck.sh" "$DEST"
echo "✓ installed hook script → $DEST"

# Follow a symlinked settings.json to its real target so we don't clobber the link.
if [ -L "$SETTINGS" ]; then SETTINGS="$(readlink -f "$SETTINGS")"; fi
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Already registered? (any hook command referencing this script) → nothing to do.
if jq -e '[.. | .command? // empty] | any(. | test("prompt-spellcheck\\.sh"))' "$SETTINGS" >/dev/null 2>&1; then
  echo "✓ UserPromptSubmit hook already present in $SETTINGS — leaving it as-is."
  exit 0
fi

cp "$SETTINGS" "$SETTINGS.bak.$$"
echo "✓ backed up settings → $SETTINGS.bak.$$"

tmp="$(mktemp)"
jq --arg cmd "$CMD" '
  .hooks //= {} |
  .hooks.UserPromptSubmit //= [] |
  .hooks.UserPromptSubmit += [ { hooks: [ { type: "command", command: $cmd } ] } ]
' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"

echo "✓ registered UserPromptSubmit hook in $SETTINGS"
echo
echo "Done. No restart needed — Claude Code re-reads hooks each prompt."
echo "Disable later by removing the UserPromptSubmit entry from $SETTINGS."
