# Paseo runner reference

Reference for the `shepherd` skill when running agents in Paseo. Requires a running Paseo daemon
(`paseo status`).

## Pre-defined workspaces and visible workers

- **Pre-defined workspaces only.** Link every agent to one of Hooman's pre-defined workspaces
  (`paseo workspace ls --json`, then pass `--workspace <workspaceId>` or `workspaceId` in MCP
  `create_agent`). Never omit `--workspace`, never pass `--new-workspace` or a bare
  `--cwd <worktree>` (which registers each worktree as a separate project and creates a new
  workspace per round), and never archive Hooman's pre-defined workspaces.
- **Keep every worker visible.** Never pass `background: true` when creating subagents: Hooman
  wants every worker visible in Paseo so they can inspect and talk to any of them directly.
- **Absolute brief and worktree paths.** Because `--workspace <workspaceId>` starts the agent in
  the pre-defined workspace's directory rather than `<worktree>`, always pass the absolute
  `<worktree>/.tmp/handoffs/<brief>.md` path in the prompt and name `<worktree>` in the brief as
  the only checkout the agent touches.

## Commands

```
paseo workspace ls --json                  # pick the pre-defined <workspaceId> for this repo/task
paseo run "Read <worktree>/.tmp/handoffs/<brief>.md in full and do exactly what it says." --no-wait \
  --workspace <workspaceId> \
  --title "<Role> <ticket> <job>" --provider <provider>/<model> --thinking <effort> \
  [--mode <mode>] --label ticket=<ticket> --json   # prints agentId
paseo ls                                   # everything at once; archived agents are left out
paseo logs <id> | tail -20                 # what it is doing, and its last line
paseo send <id> "<answer>" --no-wait       # missing context, or an agent idle before it started
paseo archive <id>                         # when its result is verified (agent only, never the workspace)
```

- Models and efforts come from `models.md`. `paseo provider ls` lists available providers.
  Per-harness flags (Claude Diggers need `--mode auto`; Antigravity ones `--mode accept-edits`):

  ```bash
  paseo run ... --provider claude/<model> --thinking <effort>                     # Pointer / Bloodhound
  paseo run ... --provider claude/<model> --thinking <effort> --mode auto         # Digger
  paseo run ... --provider codex/<model> --thinking <effort>
  paseo run ... --provider antigravity/<model> --thinking <effort> --mode accept-edits
  ```
- Do not wrap `paseo run` in a short timeout: it can cut the start off and leave an idle agent.
- **Accounts and usage.** Check live usage (`paseo usage`) before each launch. A Paseo plugin may
  choose the account and ignore `--env`; after each start read the plugin's log
  (`paseo plugin logs <plugin> | grep <id>`) for the account really used, and check its live
  allowance, not an old log. Never run the base `claude` or `codex` profile. If an agent starts
  on an account that is not for this org, stop it and tell Hooman.

## Waiting

Start one background command per agent that watches for its last line, then end your turn; the
harness wakes you. Leave out `[User]` lines, or your own prompt matches. Always bound it:

```
for i in $(seq 1 360); do paseo logs <id> | grep -v '^\[User\]' | tail -12 \
  | grep -E '^[^A-Za-z]*(<signals>) <ticket>|hit your (usage|session) limit' && exit 0; sleep 20
done; echo TIMEOUT
```

- On `TIMEOUT`, read the log once (`paseo logs <id> | tail -20`). Still working: wait again. Go to
  Hooman only when the agent is blocked or shows the same point twice in a row.
- An agent can go idle while its tools still run. Confirm the last line, any background result and
  the pushed head before archiving it.
- If Hooman is talking to an agent in Paseo, do not send it anything until they are done.
- Archive only agents you started (`paseo archive <id>`). Stop only agents you started.
