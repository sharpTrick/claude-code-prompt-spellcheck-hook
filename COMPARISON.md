# Related tools & how this differs

There are several ways people bolt spelling, grammar, or "make my writing better"
onto Claude Code and the Claude ecosystem. They solve genuinely different problems.
This document surveys the ones we found and states plainly where this hook sits.

**The gap this hook fills:** correcting *your prompt*, *before the coding model
receives it*, *automatically*, using a *cheap out-of-band model*, and *leaving the
decision to you*. Nothing else below does all five — most do none of them, because
they were built for a different job.

## At a glance

| Tool | Kind | What it proofreads | Primary goal | Key difference from this hook |
|---|---|---|---|---|
| **This hook** | `UserPromptSubmit` hook | Your outgoing prompt | Fix typos before the model sees them | — |
| [English Tutor hook](https://blog.stackademic.com/turning-my-coding-tool-into-an-english-tutor-with-claude-code-hooks-de3384f09b7f) | `UserPromptSubmit` hook | Your prompt | Teach you English over time | Corrects *inline in the model's reply* (after it read the typo), on your main context; logs mistakes for practice. Not fix-before-send. |
| [claude-code-prompt-improver](https://github.com/severity1/claude-code-prompt-improver) | `UserPromptSubmit` hook | Your prompt | Make vague prompts precise | Rewrites/expands intent for prompt quality, not spelling/grammar. Changes meaning by design; this hook preserves it. |
| [Quick Grammar Check](https://mcpmarket.com/tools/skills/quick-grammar-check) | Skill (on demand) | Text/docs/comments you point at | Fast proofread when asked | Manually invoked; not automatic; not about your outgoing prompt. |
| [Grammar Fixer](https://mcpmarket.com/tools/skills/grammar-fixer) | Skill (on demand) | Text you point at | Fix spelling/grammar when asked | Same: invoked, operates on target content, no pre-send gate. |
| [Grammar & Writing Quality Checker](https://mcpmarket.com/tools/skills/grammar-and-writing-quality-checker) | Skill (on demand) | Prose/docs | Improve writing quality/style | Style/quality focus, invoked; not a minimal typo fix on your prompt. |
| [Spell-checking docs with Claude](https://kodare.net/2026/02/15/using-claude-for-spell-checking.html) | Ad-hoc prompt | A project's docs directory | Proofread documentation files | A one-off task you run; operates on files, not your prompt; manual review of suggestions. |
| [Grammar Genie](https://platform.claude.com/docs/en/resources/prompt-library/grammar-genie) | Prompt template | Text you paste | One-shot grammar correction | A prompt, not a tool or integration; nothing automatic. |
| [8 Claude Prompts for Proofreading](https://promptadvance.club/claude-prompts/writing/proofreading) / [awesome-claude-prompts](https://github.com/langgptai/awesome-claude-prompts) | Prompt collections | Whatever you paste | Give you proofreading prompts | Copy-paste prompt recipes; no automation, no Claude Code integration. |
| [Claude-Grammar-Tool (Poe)](https://poe.com/Claude-Grammar-Tool) | Hosted bot | Text you send it | Chat-based grammar help | Lives on Poe, outside Claude Code entirely. |

## The categories, and why they're not substitutes

### Inline grammar-feedback hooks
[**English Tutor hook**](https://blog.stackademic.com/turning-my-coding-tool-into-an-english-tutor-with-claude-code-hooks-de3384f09b7f)
uses the same `UserPromptSubmit` event, but it `echo`s an instruction telling the
**foreground coding model** to correct your English inline in its response, and it
appends mistakes to a practice log. Its goal is *learning* — you keep coding while
getting gentle feedback. The trade-offs versus this hook: the correction arrives
*after* the model has already read the typo, it spends your main conversation's
context and tokens on every prompt, and nothing is fixed before send. Great tutor;
not a pre-send fixer.

### Prompt-improvement hooks
[**claude-code-prompt-improver**](https://github.com/severity1/claude-code-prompt-improver)
is also a prompt hook, but it solves prompt *engineering*: turning vague, low-effort
input into precise, well-structured instructions ("type vibes, ship precision"). It
deliberately **changes what you said** to sharpen intent. This hook does the opposite
— it preserves your meaning, tone, names, code, and paths exactly, and only touches
spelling, grammar, and punctuation. Complementary, not overlapping; you could run both.

### On-demand proofreading Skills
[**Quick Grammar Check**](https://mcpmarket.com/tools/skills/quick-grammar-check),
[**Grammar Fixer**](https://mcpmarket.com/tools/skills/grammar-fixer), and
[**Grammar & Writing Quality Checker**](https://mcpmarket.com/tools/skills/grammar-and-writing-quality-checker)
are Skills you invoke explicitly to proofread text, comments, or docs you point them
at. They're useful for cleaning up content *inside* a project. None of them sit on the
prompt-submission path, so none of them stop a typo from reaching the model in the
first place — which is the entire point of this hook.

### Ad-hoc prompts, templates, and prompt collections
[**Spell-checking docs with Claude**](https://kodare.net/2026/02/15/using-claude-for-spell-checking.html)
is a one-off "go proofread my docs directory" task (it even fans out subagents).
[**Grammar Genie**](https://platform.claude.com/docs/en/resources/prompt-library/grammar-genie),
[**8 Claude Prompts for Proofreading**](https://promptadvance.club/claude-prompts/writing/proofreading),
and [**awesome-claude-prompts**](https://github.com/langgptai/awesome-claude-prompts)
are prompt recipes you copy and paste. All are manual and un-integrated — helpful when
you *decide* to proofread something, silent when you forget.

### Off-platform bots
[**Claude-Grammar-Tool** on Poe](https://poe.com/Claude-Grammar-Tool) is a hosted
grammar chatbot. It has nothing to do with Claude Code; listed only for completeness.

### General-purpose spellcheckers (the baseline)
Browser/OS spellcheckers, Grammarly, LanguageTool, and the like catch typos as you
type in most apps — but the Claude Code TUI prompt is a terminal input they don't
reach, and they don't understand "leave code, paths, and `[Pasted text #1]`
placeholders alone." This hook is terminal-native and Claude-Code-aware.

## Summary

Everything above is a real, useful tool for *its* problem — learning English,
sharpening prompts, proofreading docs on demand, or one-shot correction. This hook
occupies the one spot none of them target: a silent, automatic, cheap gate on the
prompt itself, so the fix happens *before* your coding model ever reads the typo, and
only ever with your one-keystroke consent.
