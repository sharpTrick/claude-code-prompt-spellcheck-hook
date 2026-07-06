#!/usr/bin/env bash
# UserPromptSubmit hook — "fix + confirm" spelling/grammar helper for Claude Code.
#
# Hooks can't rewrite a prompt or show an interactive dialog, so this is the
# faithful approximation: when your prompt has a spelling/grammar fix, it BLOCKS
# the send, prints the suggestion, and copies the corrected text to your clipboard.
#   • Accept:  paste and send                   → uses the fix
#   • Keep:    press ↑ (up arrow) then Enter     → re-sends your original as-is
#
# The corrector is Haiku via `claude -p` (reuses your login; no API key needed).
# Override the model with CLAUDE_SPELLCHECK_MODEL.
# Disable anytime: delete the UserPromptSubmit entry in your settings.json.

# Never break prompting: on any doubt we exit 0 (allow the prompt through).

# Recursion guard — the corrector below is itself `claude`, whose UserPromptSubmit
# hook would otherwise re-enter this script.
[ -n "${CLAUDE_SPELLCHECK_ACTIVE:-}" ] && exit 0
command -v jq     >/dev/null 2>&1 || exit 0
command -v claude >/dev/null 2>&1 || exit 0

# Cross-platform clipboard: first tool found wins. Sets paste_hint to match the
# platform's conventional paste shortcut. Returns non-zero if none is available.
paste_hint='paste'
clipboard_copy() {
  if   command -v wl-copy  >/dev/null 2>&1; then paste_hint='Ctrl-Shift-V'; wl-copy
  elif command -v xclip    >/dev/null 2>&1; then paste_hint='Ctrl-Shift-V'; xclip -selection clipboard
  elif command -v xsel     >/dev/null 2>&1; then paste_hint='Ctrl-Shift-V'; xsel --clipboard --input
  elif command -v pbcopy   >/dev/null 2>&1; then paste_hint='Cmd-V';        pbcopy
  elif command -v clip.exe >/dev/null 2>&1; then paste_hint='Ctrl-V';       clip.exe
  else return 1
  fi
}

input=$(cat)
prompt=$(printf '%s' "$input" | jq -r '.prompt_text // .prompt // empty' 2>/dev/null)
[ -z "$prompt" ] && exit 0

# Skip anything that isn't a human typing prose to proofread. The tell: a prompt that
# begins with an ASCII symbol. Real prose starts with a letter or digit; a leading
# punctuation char means it was emitted by tooling, not typed at the prompt box —
# slash-commands (/foo), ! bypass lines, machine-to-machine <channel …>…</channel>
# payloads (e.g. from parley), [HEARTBEAT …] cron/agent ticks, JSON/markup, and so on.
# So we pass any punctuation-leading prompt straight through. Also skip fenced code or
# logs pasted anywhere in the prompt.
case "$prompt" in
  [[:punct:]]*) exit 0 ;;   # /foo, !bypass, [HEARTBEAT…], <channel…>, {json…}, etc.
  *'```'*)      exit 0 ;;   # fenced code or logs pasted anywhere in the prompt
esac
[ "$(printf '%s' "$prompt" | wc -w)" -lt 3 ] && exit 0

# Skip long prompts — almost always pasted content (code, logs, docs), not prose
# to proofread. Also keeps the hook fast. Tune with CLAUDE_SPELLCHECK_MAXLEN (chars).
[ "${#prompt}" -gt "${CLAUDE_SPELLCHECK_MAXLEN:-1024}" ] && exit 0

# Skip-Haiku escape: if this text is one we just handled — the original (keep) OR the
# correction we offered (accept via paste) — the user is re-sending it, so pass it
# straight through with no Haiku call and clear the marker.
state="${XDG_RUNTIME_DIR:-/tmp}/claude-spellcheck.last"
h=$(printf '%s' "$prompt" | sha1sum | cut -d' ' -f1)
if [ -f "$state" ] && grep -qxF "$h" "$state" 2>/dev/null; then
  rm -f "$state"; exit 0
fi

# Ask the corrector model for a corrected version (bounded well under the 30s hook timeout).
instr='Correct ONLY spelling, grammar, and punctuation in the message below. Preserve the meaning, tone, and any names, code, file paths, commands, or technical terms EXACTLY. Leave any pasted content, logs, or bracketed placeholders such as [Pasted text #1] or [Image #1] unchanged. Do not answer it, do not comment, do not add quotation marks. Output ONLY the corrected message.'
fixed=$(CLAUDE_SPELLCHECK_ACTIVE=1 timeout 25 claude -p --model "${CLAUDE_SPELLCHECK_MODEL:-claude-haiku-4-5}" \
          "$instr

$prompt" 2>/dev/null)
[ -z "$fixed" ] && exit 0

# Compare ignoring surrounding/collapsed whitespace; identical → nothing to fix.
norm() { printf '%s' "$1" | tr '\n' ' ' | tr -s ' ' | sed 's/^ //; s/ $//'; }
[ "$(norm "$prompt")" = "$(norm "$fixed")" ] && exit 0

# Auto-approve cosmetic fixes: if the only differences are capitalization, symbols
# (punctuation, apostrophes, quotes, dashes, arrows, …), or whitespace (combining or
# splitting words, e.g. "web site"→"website"), don't interrupt — the prompt goes through
# as-is. Any letter or number change still prompts you. (Strips everything but
# letters/digits, then compares.)
if command -v python3 >/dev/null 2>&1; then
  ORIG="$prompt" FIXED="$fixed" python3 - <<'PY' && exit 0
import os, re, sys
strip = lambda s: re.sub(r"\s+", "", re.sub(r"[^\w\s]", "", s.lower()))
sys.exit(0 if strip(os.environ["ORIG"]) == strip(os.environ["FIXED"]) else 1)
PY
fi

# There's a fix: stash it on the clipboard, remember both the original and the
# corrected text (so re-sending either one skips Haiku next time), and block.
printf '%s' "$fixed" | clipboard_copy 2>/dev/null
{ printf '%s\n' "$h"; printf '%s' "$fixed" | sha1sum | cut -d' ' -f1; } > "$state" 2>/dev/null

# Show the corrected text as a word diff: additions green ({+added+}), removals
# red ([-removed-]). The markers keep it legible even if colours get stripped.
# Plain text if python3 is missing.
if command -v python3 >/dev/null 2>&1; then
  diff=$(ORIG="$prompt" FIXED="$fixed" python3 - <<'PY'
import os, re, difflib, sys
a = re.split(r'(\s+)', os.environ['ORIG'])
b = re.split(r'(\s+)', os.environ['FIXED'])
GRN = '\033[38;2;166;227;161m'; RED = '\033[38;2;243;139;168m'; RST = '\033[0m'
out = []
for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
    if tag == 'equal':
        out.append(''.join(b[j1:j2]))          # unchanged text
    else:                                        # delete / insert / replace
        if tag in ('delete', 'replace'):         # old words removed → red
            dele = ''.join(a[i1:i2])
            out.append(f'{RED}[-{dele}-]{RST}' if dele.strip() else dele)
        if tag in ('insert', 'replace'):         # new words added → green
            ins = ''.join(b[j1:j2])
            out.append(f'{GRN}{{+{ins}+}}{RST}' if ins.strip() else ins)
sys.stdout.write(''.join(out))
PY
)
else
  diff="$fixed"
fi

{
  printf '\n✍  Spelling/grammar fix — corrected text copied to your clipboard:\n\n'
  printf '    %s\n\n' "$diff"
  printf '→ Paste (%s) & send to accept, or press ↑ (up arrow) then Enter to keep your original.\n' "$paste_hint"
} >&2
exit 2
