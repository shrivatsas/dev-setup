# Models

The Shepherd selects a listed model by hand. If it is unavailable, check the authorized
alternatives. Never fall back automatically to an older model.

The roles are in `skills/shepherd/SKILL.md`. Each role is a tier and an effort, never a model;
this file says what the tiers mean.

## Roles to tier and effort

| role | tier | effort |
| --- | --- | --- |
| Pointer (plans) | top | `high` |
| Shepherd (orchestrates) | mid | `medium` |
| Digger (builds) | mid | `medium` |
| Bloodhound (verifies) | mid | `high` |
| Clown (reflective questions) | mid | `medium` |
| Retriever (presents for validation) | mid | `medium` |

Use the role's effort unless a model default below or an explicit assignment overrides it.

## Tiers to models, per harness

| harness | top tier | mid tier | effort flag |
| --- | --- | --- | --- |
| claude | `claude-fable-5-2`; `claude-opus-5-6` as the second choice | `claude-sonnet-5-6` | `--effort <level>` |
| codex | `gpt-6.3-astra` | `gpt-6.3-astra` | `-c model_reasoning_effort=medium` by default, including for planning. Use a different effort only when explicitly assigned. |
| pi | none | `deepseek/deepseek-v4.1-flash`, `meta/muse-spark-1.3` | `--thinking <level>` |
| agy | `gemini-4-neon-high` | `gemini-helium-medium` | The model ID includes the effort. |

- Prefer agy for Pointer planning (Neon High) and Digger builds and fixes (Helium Medium).
- Pi with Command Code (`--provider commandcode`) is available for mid-tier work. Use it
  first on Pi. Use OpenRouter only when Command Code is out of capacity and the switch is authorized.
- Choose a different model for the Bloodhound, for example Astra after Helium.
  Changing only the account, provider or effort still uses the same model.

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
- **Check capacity before you start an agent.** Use the Model Capacity pane (herdr action
  `open-capacity`). Missing entries mean unknown capacity. For agy, run `agy usage` directly
  and check both the short and weekly limits for Gemini, even if the pane omits agy.
  Keep agy eligible when it has room. Check Pi's selected provider separately. A catalog
  entry alone establishes neither quota nor permission to run.
- **Models can differ by account.** An account's own model list is the check, for example
  `~/.codex-accounts/<account>/models_cache.json` for codex.

Ids verified against the harnesses' own listings where that is possible:

- **codex**: slug in `~/.codex-accounts/<account>/models_cache.json`. This is the account's
  model list, so a miss is meaningful.
- **pi**: check the provider and exact model ID together in `pi --list-models`.
- **claude**: no local list exists. Aliases (`opus`, `sonnet`) or full names resolve at launch;
  a wrong id fails there.
- **agy**: verify the full ID with `agy models`.

## Launching

A pane's model is fixed when the agent starts, so pick the model when you start it:

```bash
herdr agent start pointer --kind claude --pane wN:p4Y -- --model claude-fable-5-2 --effort high
herdr agent start digger  --kind claude --pane wN:p4Y -- --model claude-sonnet-5-6 --effort medium
herdr agent start pointer --kind agy    --pane wN:p4Y -- --model gemini-4-neon-high
herdr agent start digger  --kind agy    --pane wN:p4Y -- --model gemini-helium-medium
herdr agent start shepherd --kind codex --pane wN:p4Y -- -m gpt-6.3-astra -c model_reasoning_effort=medium
herdr agent start digger  --kind codex  --pane wN:p4Y -- -m gpt-6.3-astra -c model_reasoning_effort=medium
herdr agent start digger  --kind pi     --pane wN:p4Y -- --provider commandcode --model deepseek/deepseek-v4.1-flash --thinking medium
herdr agent start digger  --kind pi     --pane wN:p4Y -- --provider openrouter  --model meta/muse-spark-1.3 --thinking medium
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

Follow [Shepherd §7](skills/shepherd/SKILL.md#7-running-agents-in-herdr) for a fresh
headless session and [Bloodhound](skills/bloodhound/SKILL.md) for the review mode and destination.
