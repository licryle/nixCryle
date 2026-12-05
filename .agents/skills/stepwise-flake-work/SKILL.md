---
name: Stepwise Flake Work
description: Work on this NixOS flake repo in tiny approved steps. One logical change per step, test with nix flake check after each, propose a commit message, and wait for the user before the next step.
---

# Stepwise Flake Work

How to work on this repo (and similar NixOS flake repos) without surprising the user.

## Hard rules

- Never commit, push, amend, rebase, or discard anything. The user commits — unless they explicitly approve a commit, which is handled by the `commit-approved-step` skill.
- Never touch the user's in-progress work. At the start of every turn run `git status --short` and `git log --oneline -3`; the user commits between turns and may have their own staged changes.
- One logical change per step. If a request covers several concerns, list them as separate steps and agree on the list before starting.
- **A list of items is a queue, not an approval.** When the user names several backlog items in one message ("do 4, then 13, then 3"), work exactly one step, stop, and wait. Never chain steps on the strength of a batch instruction.
- **Approval is explicit and per-step.** The user says "approved" / "ship it" / "commit" about the step just reported. Only then commit it (via `commit-approved-step`) and start the next queued step. Silence, a new topic, or a crash/resume is never approval.
- After each step: test, report, propose a commit message, then stop and wait for the user before the next step.

## Step loop

1. **Orient.** `git status --short`, `git log --oneline -3`. Note the user's commits and anything they have staged; do not disturb it.
2. **Do the step.** Minimal diff, matching the style of surrounding code. No opportunistic refactors, no reformatting unrelated files.
3. **Keep the README current.** If the step changes anything the README documents (module layout, hosts, features, commands, workflow), update `README.md` in the same step so it never goes stale. If the README is stale in ways unrelated to this step, note it in the backlog instead of fixing it silently.
4. **Test.** `nix flake check --impure --no-write-lock-file` must exit 0, and `nix fmt -- --check $(git ls-files '*.nix')` must exit 0 (run `nix fmt` to fix). For behavioral changes, also exercise the thing itself (run the script, `git hook run pre-commit`, etc.).
5. **Report.** What changed, the test result, and every side effect — especially flake.lock input revision changes (always show old → new rev).
6. **Propose a commit message** derived from what is actually about to be committed, never from intent or memory: run `git status --short` and `git diff` (plus `git diff --cached` for anything staged) over the step's files, read the real changes, and write the message from that diff. Style: short imperative subject line, no trailers, matching `git log`.
7. **Stop.** Wait for approval before the next step.

## Nix gotchas (learned the hard way)

- `git+file` flake evaluation ignores untracked files. A new file must be `git add`ed before `nix flake check` can see it. Files whose name starts with `_` are ignored by import-tree regardless of git state.
- `--impure` is required for every evaluation and for the hook: `modules/0-hardware/impureHardware.nix` imports `/etc/nixos/hardware-configuration.nix`.
- The pre-commit hook (`.githooks/pre-commit`) runs `nix flake check --impure --no-write-lock-file` and a `nix fmt -- --check` pass over tracked `.nix` files. It is wired with `git config core.hooksPath .githooks`, which is local config only — a fresh clone needs that command again.
- The tree must stay nixfmt-clean: run `nix fmt` before committing, or the hook rejects the commit.
- `system.stateVersion` must stay frozen per host; never tie it to anything that moves with nixpkgs.
- When `follows` changes, flake.lock changes with it; disclose the nixpkgs rev delta to the user every time.

## Improvement backlog

See `.agents/improvement-backlog.md` at the repo root for the agreed list of pending improvements and their status.
