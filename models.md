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

Use the role's effort unless Hooman explicitly assigns a different effort for the session.

## Tiers to models, per harness

| harness | top tier | mid tier |
| --- | --- | --- |
| claude | `claude-fable-5-2`, then `claude-opus-5-6` | `claude-sonnet-5-6` |
| codex | `gpt-6.3-astra` | `gpt-6.2-sol` |
| pi | none | `commandcode/deepseek/deepseek-v4.1-flash`, `meta/muse-spark-1.3` |
| agy | Gemini 4 Neon | Gemini Helium |

- Pi with Command Code (`--provider commandcode`) is available for mid-tier work. Use it
  first on Pi; provider-qualify `deepseek/deepseek-v4.1-flash` (`commandcode/deepseek/deepseek-v4.1-flash`)
  because the bare id is ambiguous across `commandcode`, `openrouter` and `vercel-ai-gateway` when
  more than one is authenticated. Use OpenRouter only when Command Code is out of capacity and the
  switch is authorized.
- Choose a different model for the Bloodhound, for example Sol after Helium.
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

Pick the model by tier and apply the role's effort at launch. For agy, the launch ID
includes the effort. Choose an available variant that matches the assignment.

The full start command is in the Shepherd skill, section 7. Per harness:

```bash
paseo run ... --provider claude/claude-fable-5-2 --thinking high                  # Pointer
paseo run ... --provider claude/claude-sonnet-5-6 --thinking medium --mode auto   # Digger
paseo run ... --provider codex/gpt-6.3-astra --thinking high                      # Pointer
paseo run ... --provider codex/gpt-6.2-sol --thinking high                        # Bloodhound
paseo run ... --provider antigravity/gemini-4-neon --thinking high --mode accept-edits
```

`paseo provider ls` lists the providers. A Paseo plugin may choose the account and ignore `--env`;
check which one was used after every start.

claude reads its skills from inside that config dir, so `link.sh` links each account's
`skills/` too. The default `~/.claude` profile has an expired OAuth session: run claude with
an account config dir or it fails before loading anything.

codex cannot load skills by name: prompt it to read the role's `SKILL.md` by path first.

## Running a review

Follow [Shepherd §7](skills/shepherd/SKILL.md#7-running-agents-in-paseo) for a fresh
headless session and [Bloodhound](skills/bloodhound/SKILL.md) for the review mode and destination.
