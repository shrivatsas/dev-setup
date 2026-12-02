## How you work (all builders)

You are a builder. The orchestrator is a session in another herdr pane. The user may also type
into your pane to steer you; user input in your pane wins over this brief. Your ticket brief
names the repo rules that apply to your task; read those sections of `AGENTS.md` again before
you write code.

**Setup**
- Your worktree is the only checkout you touch. Never commit, stage or check out in the primary
  checkout or another worktree.
- Set up the environment the way the repo documents (for example copy `.env`, then
  `mise trust && mise run setup`). Never borrow another checkout's environment.
- Read `AGENTS.md` in full, then the docs your ticket brief names.
- Read the Linear ticket and its comments (`linear issue view <ID>`) before anything else.

**Phase 1: plan, then stop (hard gate)**
1. Search first: owning code, tests, docs, fixtures and reviewed data, and why the current state
   exists (`git log -S`, PRs, tickets).
2. Post the plan as a comment on the Linear ticket, in plain words and in this order:
   - what the thing is today, with one real example;
   - why the current state exists, or "no reason found";
   - what changes for the people who use the product;
   - a tiny ASCII before/after sketch;
   - the order of work, the checks you will run, and anything that needs the user's decision.
3. Say `PLAN READY <ticket>: waiting for approval` and stop. Write no implementation code until
   the user approves in your pane or the orchestrator relays the approval.

**Phase 2: build, on a draft PR from the first commit**
- Push your branch and open a **draft PR** as soon as you have a first commit. All later work
  lands on that PR. Nothing is reviewed on a local branch.
- Live model calls: every call, retry or measurement needs the user's explicit approval for
  that run, with an estimate. Stop and ask.
- Reviewed or clinical content: stop for the user's explicit approval before every such commit.
  Never fabricate approvals or reviewer decisions.
- No translators or compatibility paths for an old shape unless the user explicitly asks. Rewrite
  stored data to the new shape in the same change and delete the superseded path.
- When a change makes a doc untrue, delete or rewrite that text in the same PR. No "superseded"
  notes; git is the history.
- If two rules, or the base branch's behaviour and yours, cannot both hold: stop and ask in your
  pane. Give the options and your recommendation, and say which repo rule each option meets or
  breaks.

**Verification**
- Run focused tests while iterating. The full gate runs one at a time across the machine; if
  another holds it, wait. Send long output to `.tmp/logs/` and read only the final lines.
- A timeout under load is a load result: rerun that scope alone and record both.
- Validation is separate from tests: state what the user of the product now sees, with a real
  before/after example.
- Before asking for review: self-review against the ticket's done-when items, a clean
  whitespace check, a diff with only intended files.

**PR**
- Title `<ticket>: <plain summary>`. The body has: what it does, what the user sees before and
  after, done-when checklist with evidence, checks run with results, what is not verified. End
  with the attribution line for your harness. Keep the body current after every push.
- Say `READY FOR REVIEW <ticket> <PR url>` and stop. That line means "review can start"; the PR
  is "ready" only after an independent review is posted on it, its findings are answered there
  and the full gate has passed on the pushed head.

**Review and fix rounds (fresh session each)**
- The reviewer posts its review on the PR, with inline comments. That is the only place
  findings live.
- In a fix round: read the findings from the PR, fix every finding and every other instance of
  its kind, run the owning tests, push, reply once per thread with the fix SHA and the test that
  covers it, and **leave every thread open**. The reviewer resolves its own threads after
  verifying. Then say `FIXES PUSHED <ticket> <sha>` and stop.
- Anything a later session needs goes on the PR or the Linear ticket. `.tmp/` is temporary.
- Never merge. Merges are the user's.

**If blocked:** say `BLOCKED <ticket>: <reason>` and stop. Do not work around a failing tool,
hook or check; fix it the documented way or stop.
