# claude-code-spellcheck-hook

A **fix-before-send** spelling & grammar checker for [Claude Code](https://claude.com/claude-code), built as a `UserPromptSubmit` hook.

When you submit a prompt with a typo, the hook quietly proofreads it with a cheap model (**Haiku**), and if there's a real fix it **blocks the send**, shows you a word diff, and drops the corrected text on your clipboard. Accept it by pasting, or keep your original with a single up-arrow. Your main model never sees the typo — and never spends context or tokens on the correction.

![Demo: the hook catching a typo, showing a red/green word diff, and copying the fix to the clipboard](assets/demo.svg)

Additions are shown green as `{+added+}`, removals red as `[-removed-]`. The bracket markers keep the diff legible even where ANSI colors get stripped.

## Why another grammar tool?

Most "grammar in Claude Code" setups `echo` an instruction so the **foreground model** corrects you inline in its reply — after it has already read your typo, on your main context's dime. This one is different:

- **Fix before send, not after.** The prompt is corrected *before* your coding model ever receives it.
- **Cheap & out-of-band.** Correction runs on Haiku via `claude -p`, so it costs nothing against your main conversation's context.
- **Never nags for cosmetics.** Capitalization-, punctuation-, or spacing-only changes are auto-approved and pass straight through. Only actual letter/number changes stop to ask.
- **You stay in control.** Nothing is auto-sent. Accept by paste, keep by up-arrow.
- **Fails open.** Any error, missing dependency, or timeout lets your prompt through untouched. It will never block you from prompting.

It also skips things it shouldn't touch: anything that starts with a symbol rather than human prose — slash-commands, `!` bypass lines, and machine-to-machine payloads like `<channel …>` or `[HEARTBEAT …]` agent/cron ticks (real prose starts with a letter or digit) — plus prompts containing code fences, very short prompts (< 3 words), and long prompts (> 1024 chars, almost always pasted content).

For a full survey of related tools — inline grammar-feedback hooks, prompt improvers, on-demand proofreading skills, and prompt templates — and exactly how this differs from each, see **[COMPARISON.md](COMPARISON.md)**.

## Requirements

- **Claude Code** with the `claude` CLI on your `PATH` (the hook reuses your existing login — no API key needed)
- **`jq`** — parses the hook's JSON input *(required)*
- **`python3`** — the word diff and cosmetic-only auto-approve *(optional; degrades gracefully to plain text)*
- **A clipboard tool** — one of `wl-copy` (Wayland), `xclip`/`xsel` (X11), `pbcopy` (macOS), or `clip.exe` (WSL) *(optional)*

## Install

```sh
git clone https://github.com/sharpTrick/claude-code-prompt-spellcheck-hook.git
cd claude-code-prompt-spellcheck-hook
./install.sh
```

`install.sh` copies `prompt-spellcheck.sh` into your Claude config dir (`$CLAUDE_CONFIG_DIR`, default `~/.claude`) and registers the `UserPromptSubmit` hook in your `settings.json` (backing the file up first). Restarting Claude Code is not required — hooks are re-read per prompt.

### Manual install

Copy `prompt-spellcheck.sh` somewhere (e.g. `~/.claude/prompt-spellcheck.sh`), make it executable, and add this to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "UserPromptSubmit": [
      { "hooks": [ { "type": "command", "command": "bash ~/.claude/prompt-spellcheck.sh" } ] }
    ]
  }
}
```

## Configuration

All optional, set as environment variables:

| Variable | Default | Effect |
|---|---|---|
| `CLAUDE_SPELLCHECK_MODEL` | `claude-haiku-4-5` | Model used for correction |
| `CLAUDE_SPELLCHECK_MAXLEN` | `1024` | Prompts longer than this (chars) are skipped |

## Disable / uninstall

Delete the `UserPromptSubmit` entry from your `settings.json` (and, if you like, remove `prompt-spellcheck.sh`). No other footprint, aside from a single transient state file at `$XDG_RUNTIME_DIR/claude-spellcheck.last`.

## How it works

1. `UserPromptSubmit` fires; the hook reads the prompt from stdin (JSON via `jq`).
2. Guard clauses skip anything not worth proofreading (see above), and a recursion guard prevents the internal `claude -p` call from re-triggering the hook.
3. Haiku returns a corrected version. If it's identical (ignoring whitespace) or differs only cosmetically, the prompt passes through untouched.
4. Otherwise the fix is copied to your clipboard, a word diff is printed, and the hook exits `2` to block the send. A hash of both the original and the correction is remembered so that re-sending *either* skips the model next time.

## License

[MIT](LICENSE) © 2026 Patrick Sharp
