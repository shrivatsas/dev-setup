# Models

Handpicked. Nothing derives these: no catalog lookup, no availability probe, no script that
falls back for you. If an id stops working, the harness refuses to start and says so: that is
the check. Where this file lists a second choice, it is for the Shepherd to take by hand.

The roles are in `skills/shepherd/SKILL.md`. Each role is a tier and an effort, never a model;
this file says what the tiers mean.

## Roles to tier and effort

| role | tier | effort |
| --- | --- | --- |
| Pointer (plans) | top | `high` |
| Shepherd (orchestrates) | mid | `high` |
| Digger (builds) | mid | `medium` |
| Bloodhound (verifies) | mid | `high` |
| Clown (reflective questions) | mid | `medium` |
| Retriever (presents for validation) | mid | `medium` |

Effort is the same ladder on every harness: `low`, `medium`, `high`, `xhigh`, `max`.

## Tiers to models, per harness

| harness | top tier | mid tier | effort flag |
| --- | --- | --- | --- |
| claude | `claude-fable-5-2`; `claude-opus-5-5` as the second choice | `claude-sonnet-5-5` | `--effort <level>` |
| codex | `gpt-6.2-astra` | `gpt-6.2-sol` | `-c model_reasoning_effort=<level>` |
| pi | none | `deepseek/deepseek-v4.1-flash`, `meta/muse-spark-1.3` | `--thinking <level>` |
| agy | `gemini-4-neon` | `gemini-4-neon` | `--model gemini-4-neon-<level>` (`low`, `medium`, `high`, `xhigh`); `--effort <level>` also exists |

- **pi:** use the `commandcode` provider first; use `openrouter` when commandcode is out of
  capacity. Both list both ids. `meta/muse-spark-1.3-contributor` also exists on commandcode.
- **agy:** `gemini-4-neon` is used for both top and mid tiers (pick effort via `-low`, `-medium`, `-high`, `-xhigh`), so a Digger and a Bloodhound cannot both run on agy.
- **Digger and Bloodhound on one PR run different models**, and never in the pane that wrote the
  change. Pairings that satisfy this: a claude Digger with a pi or codex Bloodhound; a codex
  Digger with a claude or pi Bloodhound.

## Accounts

A model can be listed on one account and not on another, and an account can run out of capacity,
so pick the account as well as the model.

| harness | accounts |
| --- | --- |
| claude | one or more, each at `~/.claude-accounts/<account>` |
| codex | one or more, each at `~/.codex-accounts/<account>` |
| pi | one login; providers `commandcode`, `openrouter` |
| agy | one login |

- **Which account serves which org, and which accounts have an active subscription, are not
  written here.** This repo is public. The mapping lives in Hooman's personal agent instructions.
- **Check capacity before you start an agent.** The Model Capacity pane (a herdr plugin; toggle
  it with its `open-capacity` action) shows quota headroom per account and provider. It is the
  source for which accounts are usable now. It reports capacity, not which models an account may
  use.
- **Models can differ by account.** An account's own model list is the check, for example
  `~/.codex-accounts/<account>/models_cache.json` for codex.

Ids verified against the harnesses' own listings where that is possible:

- **codex**: slug in `~/.codex-accounts/<account>/models_cache.json`. This is the account's
  model list, so a miss is meaningful.
- **pi**: present in `~/.pi/agent/commandcode-models.json` or `models-store.json`. These are
  provider catalogs, so a hit means listed, not entitled.
- **claude**: no local list exists. Aliases (`opus`, `sonnet`) or full names resolve at launch;
  a wrong id fails there.
- **agy**: the id as it appears in `~/.gemini/antigravity-cli`; not checked against a listing.

## Launching

A pane's model is fixed when the agent starts, so pick the model when you start it:

```bash
herdr agent start pointer --kind claude --pane wN:p4Y -- --model claude-fable-5-2 --effort high
herdr agent start digger  --kind claude --pane wN:p4Y -- --model claude-sonnet-5-5 --effort medium
herdr agent start digger  --kind codex  --pane wN:p4Y -- -m gpt-6.2-sol -c model_reasoning_effort=medium
herdr agent start hound   --kind pi     --pane wN:p4Y -- --provider commandcode --model deepseek/deepseek-v4.1-flash --thinking high
herdr agent start hound   --kind pi     --pane wN:p4Y -- --provider openrouter  --model meta/muse-spark-1.3 --thinking high
herdr agent start hound   --kind agy    --pane wN:p4Y -- --model gemini-4-neon-high
```

The pane must be at a shell prompt. Accounts are environment variables, not flags. A pane has
to be launched with its own config dir:

```bash
set -gx CLAUDE_CONFIG_DIR ~/.claude-accounts/<account>   # before starting claude
set -gx CODEX_HOME ~/.codex-accounts/<account>           # before starting codex
```

claude reads its skills from inside that config dir, so `link.sh` links each account's
`skills/` too. The default `~/.claude` profile has an expired OAuth session: run claude with
an account config dir or it fails before loading anything.

codex cannot load skills by name: prompt it to read the role's `SKILL.md` by path first.

## Running a review

Review text lives in `prompts/`. A review runs on a different model than the one that wrote the
change, usually on pi, and never in the pane that wrote it.

```bash
herdr agent prompt wN:p4Y "$(cat ~/Documents/dev-setup/prompts/review.md)" --wait --until idle
herdr agent read wN:p4Y
```

`prompts/review.md` reviews an implementation; add the intent by hand when the subject is a
plan or an architecture (the Bloodhound has a plan review mode), and use `prompts/rereview.md`
for a round after new commits. Append "Report the findings in this pane. Do not post anything
to the forge." when you do not want review comments written to GitHub.
