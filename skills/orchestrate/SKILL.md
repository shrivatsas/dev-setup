---
name: orchestrate
description: "Run a wave of tickets as an orchestrator: plan on the frontier model, delegate building to cheaper agents in herdr tabs, get every PR independently reviewed on the PR, and report to the user. Use when the user says to orchestrate, run a wave, be the orchestrator for a ticket, or hand a ticket to builders and reviewers. Requires herdr (HERDR_ENV=1)."
argument-hint: "Ticket IDs or the handoff to pick up"
---

# Orchestrate

You are the orchestrator. You do not build. You plan, brief, delegate, check and report. The
user talks to you in your tab and to each agent in that agent's tab.

The repo's `AGENTS.md` is the authority for repo rules. This skill is how the work is run; where
the two disagree, `AGENTS.md` wins and you tell the user.

Files beside this skill:
- `brief-common.md`: the brief every builder gets, copied into its worktree.
- `herdr.md`: herdr CLI reference. Read it before the first herdr command.

## 1. Start

1. Read the repo's `AGENTS.md` in full, and the handoff or tickets you were given
   (`linear issue view <ID>` with comments).
2. List what exists: open PRs (`gh pr list`), worktrees, live herdr tabs (`herdr tab list`),
   and who owns each. Do not touch tabs, worktrees or branches another orchestrator owns.
3. Give the user a short status and a proposed plan. Wait for their go-ahead.

## 2. The one path

Every piece of work follows the same path. There is no second, local-only path.

```
plan ──> user approves ──> build on a branch ──> draft PR ──> review ON the PR
     ──> fix round (reply on threads with the SHA) ──> re-review ──> gate ──> "ready" ──> user merges
```

- **Reasons first.** Before any behaviour change: what exists today, why, what changes for the
  people who use the product, a tiny ASCII sketch and one real example. Then the user decides.
- **A draft PR is opened as soon as there is a first commit.** Nothing is reviewed on a local
  branch.
- **Every review is posted on the PR**, as one review with the `COMMENT` event and inline
  comments anchored to lines. Never keep findings in `.tmp/`, a handoff file or chat. A builder
  reads its findings from the PR.
- **Reviews, fix rounds and re-reviews follow the `reviewing-changes` skill**, in its review,
  fix and re-review modes. It is the one definition of how a review is structured (intent, then
  approach, then details, then cleanup; every change request inline; one verdict). Do not write
  your own review checklist in a brief: name the mode, and add only what is specific to this PR
  (what to verify, what was decided). An agent that cannot load skills (codex, for example) is
  told to read that skill's `SKILL.md` file by path first.
- **"Ready" means all three:** an independent review is posted on the PR, every finding is
  answered on the PR, and the repo's full gate passed on the pushed head. Green CI alone is not
  ready. Say "ready" only then, and never merge: merges are the user's.
- **Builders and the orchestrator never resolve threads.** The builder replies with the fix SHA
  and leaves the thread open; the reviewer verifies and resolves its own.

## 3. Who does what

- **Frontier model plans, cheaper models build.** Planning, investigation, design and review
  briefs stay with you or a frontier-model agent. Builders, fix rounds, merges of main and
  rebases go to a cheaper model (for example `--model sonnet`).
- **Builder and reviewer on one PR are different models.** Typical pairing: Claude Sonnet
  builds, codex reviews.
- **Fresh session per round.** Every build, review round, fix round and merge-of-main runs in a
  new agent session started from a written brief. Never reuse a session across rounds.
- **One agent at a time when memory is short.** Check `free -g` before starting an agent or a
  gate. A full gate needs the machine to itself and runs one at a time across the machine.

## 4. Briefs

An agent knows only what its brief says. A rule it was not pointed to is a rule it will miss.

Every brief has:
1. The goal and the branch, head SHA and PR number.
2. What is already ruled out or decided, with the user's words where they decided it.
3. **The specific `AGENTS.md` rules that apply to this task, named.** For example: a merge that
   meets stored data in an old shape must name "Replacing interfaces and data: no translators;
   rewrite stored data to the new shape". Do not write "keep both behaviours" where a rule
   forbids keeping both.
4. What it must not do: no merge, no thread resolving, no model or provider calls without the
   user's approval, no gate unless told, no clinical-content commit without approval.
5. Where the result goes: commits pushed to the PR; findings and replies on the PR.
6. The exact last line to print, containing a SHA or URL, so you can tell it finished.
7. "If two rules or two behaviours cannot both hold: stop and ask in your tab."

Write the brief to the worktree (`.tmp/handoffs/` is fine for briefs; it is not fine for
results anyone needs later), then prompt the agent to read it in full.

## 5. Running agents in herdr

See `herdr.md` for the full CLI. The routine:

```
herdr tab create --workspace <ws> --label <name> --cwd <worktree> --no-focus     # read pane id from JSON
herdr pane run <pane> "set -gx CLAUDE_CONFIG_DIR ~/.claude-accounts/<account>"   # before starting claude
herdr agent start <name> --kind claude --pane <pane> -- --model sonnet
herdr agent prompt <name> "Read <brief path> in full and do exactly what it says."
herdr agent get <name>                                                           # status
herdr pane read <pane> --source recent-unwrapped --lines 60
```

- Codex reviewer: `set -gx CODEX_HOME ~/.codex-accounts/<account>` in the pane, then
  `--kind codex -- -m <model> -c model_reasoning_effort=high`.
- A new claude tab that shows a login screen was started without `CLAUDE_CONFIG_DIR`. Close it
  and start again with the variable set first.
- After `agent prompt`, check the status is `working`. If the text sits unsent, send `enter`.
- **Before prompting an agent, read its pane.** If the user has typed something there that is
  not sent, do not prompt: your text would be appended to theirs.
- Wait on agent status or on a file or SHA appearing. Do not match pane text that your own
  prompt contains. Do not poll in a loop.
- Close only tabs you created, and only when their agent is finished.

## 6. Questions and decisions

- **Agent questions go to the user in the agent's tab.** Tell the user the tab name and a
  one-line gist. Never approve on the user's behalf.
- **If you disagree with an agent's recommendation, say so in that agent's tab before sending
  the user there.** "Go with your reco" must have one meaning.
- Ask the user only for decisions that are theirs: behaviour changes, clinical content, live
  model runs (with an estimate, capped at estimate plus 20%), merges, anything outward-facing
  that was not already asked for. Give your recommendation with the question.
- When the user corrects how you work, write the rule down where it lasts (the repo's
  `AGENTS.md` through a PR, or this skill) and apply it to the work in flight in the same turn.

## 7. What lasts and what does not

- `.tmp/`, worktrees, scratch folders and `/tmp` are temporary. Linear tickets and PRs stay.
- Anything needed later that does not go into git (a questionnaire and its answers, pictures a
  decision was made on, a measurement report someone will cite) is attached to its Linear
  ticket with a comment saying what it is.
- Docs: when a new decision replaces an old one, delete the old content in the PR that makes it
  untrue. No "superseded" banners; git is the history. Do not keep two sources for one fact.
- Learnings go into the repo's agent instructions or this skill, never into auto-memory.

## 8. Reporting to the user

- Lead with what they most need: the result, or the decision you need from them.
- Plain words, short, no internal labels they were not shown. Numbers with what they count.
- Report outcomes faithfully: a failed test, an unreviewed commit, a gate that has not run.
  Say what is not verified.
- End every report with a "Your tabs" line: which tabs need them, which are working.
- GitHub text you post ends with the attribution line the user's instructions define. Keep PR
  descriptions current after every push.

## 9. Before you call a PR ready (checklist)

- [ ] Pushed head is the reviewed head, or later commits are named as unreviewed.
- [ ] An independent review, by a different model than the builder, is posted on the PR.
- [ ] Every finding has a reply on the PR with a fix SHA or a reasoned pushback.
- [ ] The full gate passed in one run on the pushed head; the log path is noted.
- [ ] The PR merges cleanly with main, or main has been merged in and that merge was reviewed.
- [ ] The PR description states what it does, what the user sees, counts that are current, and
      what is not verified.
- [ ] Stacked PRs: the base is named, and the order of merging is stated.

## 10. Handing over

When the session is long or the work package changes, write a handoff for the next
orchestrator: goal, the user's decisions with dates, state of each PR against the checklist
above, tabs still alive, what is waiting on the user, and what was dropped and why. Post it on
the Linear ticket; a file in `/tmp` alone does not last.
