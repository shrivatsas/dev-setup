# DevSetup

Personal development environment setup scripts for macOS (Apple Silicon) and Ubuntu.

## Overview

This repository contains automated setup scripts and configuration files to quickly bootstrap a development environment with common tools, languages, and applications.

## Files

| File | Description |
|------|-------------|
| `mac.m1.sh` | Setup script for macOS on Apple Silicon (M1/M2/M3) |
| `ubuntu.sh` | Setup script for Ubuntu/Linux |
| `setup-mcps.sh` | Bootstrap script that renders `mcp/registry.yaml` into Codex config |
| `vscode-extensions.txt` | VS Code extensions to install |
| `conda-packages.txt` | Python packages for data science workflows |
| `mcp/registry.yaml` | Canonical MCP server list rendered into Codex config |
| `fishshell` | Fish shell installation notes |

## What Gets Installed

### Terminal & Shell
- iTerm2, tmux, Alfred
- Zsh with Oh My Zsh (agnoster theme)
- zsh-autosuggestions, zoxide, fzf

### Development Tools
- Git with common aliases
- VS Code with extensions
- DBeaver (database client)
- Docker CLI and Docker Compose plugin, powered by Colima (no Docker Desktop)

### Languages & Runtimes
- mise (runtime version manager)
- Go, Python, uv
- Node.js (via nvm on Ubuntu)

### Kubernetes & Cloud
- kubectl, kubectx, helm, OpenLens
- AWS CLI, Azure CLI, Terraform (commented out)

### Applications
- Browsers: Firefox Developer Edition
- Communication: Slack, Discord, Zoom
- Productivity: Logseq, Dropbox, Spotify
- AI Tools: Claude, ChatGPT, Claude Code, Codex, Gemini CLI

## Usage

### macOS (Apple Silicon)

```bash
# Review the script first, then run:
chmod +x mac.m1.sh
./mac.m1.sh
```

### Ubuntu

```bash
chmod +x ubuntu.sh
./ubuntu.sh
```

### Containers

Both setup scripts install Docker CLI, Docker Compose, and Colima instead of
Docker Desktop. On macOS, Colima is configured with a VZ VM, virtiofs mounts,
2 CPUs, and 4 GiB memory. On Linux, Colima uses its QEMU-based defaults with
2 CPUs and 4 GiB memory. The scripts also configure Docker to discover the
Homebrew-installed Compose plugin.

After setup, verify the runtime with:

```bash
colima status
docker compose version
docker run --rm hello-world
```

### VS Code Extensions

Install extensions separately:
```bash
xargs -n 1 code --install-extension < vscode-extensions.txt
```

### Dev Setup Skills Plugin

Register the local plugin that lets Codex copy this repo's `skills/` collection into another repository or skills directory:

```bash
./setup-skills-plugin.sh
```

Preview or run a copy into the current repository:

```bash
plugins/dev-skills/scripts/sync-dev-skills.sh --repo . --dry-run
plugins/dev-skills/scripts/sync-dev-skills.sh --repo .
```

### Cartograph Plugin

Treat a project as a fog-of-war map — areas crossed with layers — and explore it one expedition at a time, judging every decision against a shortlisted set of design principles. Existing systems are walked as built and get an advisory verdict per area. Seven skills live in `plugins/cartograph/`:

| Skill | What it does |
| --- | --- |
| `cartograph-survey` | Build the map, run a wide first pass, pick the judging principles |
| `cartograph-expedition` | Take the next frontier cell through scout, decide, prove, hand off |
| `cartograph-map` | Keep the map honest — validate, render `MAP.md`, rank the frontier |
| `cartograph-decide` | Settle one decision; one-way or two-way door, with a record |
| `cartograph-inspect` | Walk an existing system as built, advisory verdict per area |
| `cartograph-review` | Review a diff, PR or plan on the principles axis |
| `cartograph-principles` | The principles catalogue and the conflict ladder |

Like `dev-skills`, the plugin is installed explicitly — `./link.sh` wires only the top-level `skills/`. Manifests ship for Claude Code (`.claude-plugin/`) and Codex (`.codex-plugin/`), and each skill carries an `agents/openai.yaml` interface block for pi, agy and Codex:

| Agent | Install |
| --- | --- |
| Claude Code | install the folder as a plugin, or copy `skills/*` to `.claude/skills/` or `~/.claude/skills/` |
| Codex | register `.codex-plugin/plugin.json`, or copy `skills/*` to `~/.codex/skills/` |
| pi | copy `skills/*` to `~/.agents/skills/`, or the workspace's `.agents/skills/` |
| agy | copy `skills/*` to `~/.gemini/config/skills/` |

The map script needs Python 3 and PyYAML (`pyyaml` is in `conda-packages.txt`):

```bash
plugins/cartograph/skills/cartograph-map/scripts/map.py validate <map-dir>
python3 plugins/cartograph/tests/test_map.py
python3 plugins/cartograph/tests/test_manifests.py
```

### MCP Setup

MCP stands for Model Context Protocol. It is a standard way for an assistant to connect to external tools and data sources through a structured server interface.

Render the enabled MCP list from this repo into Codex's local config:

```bash
./setup-mcps.sh --dry-run
./setup-mcps.sh
```

## Skills, prompts, and review dispatch

`skills/` and `prompts/` are the only copies. `./link.sh` symlinks them into every agent that
needs them, so an edit here is live everywhere and nothing can drift:

| Linked into | What |
| --- | --- |
| `~/.agents/skills`, `~/.claude/skills`, `~/.codex/skills` | one link per skill |
| `~/.gemini/config/skills` | agy (antigravity-cli) reads skills only from a customization root, and its global one is `~/.gemini/config/` |
| `~/.claude-accounts/*/skills` | claude's skill root lives inside its config dir |
| `~/.pi/agent/prompts`, `~/.claude/commands` | one link per prompt, as a slash command |

`./link.sh --check` reports anything unwired, copied, or pointing elsewhere.

Optional skill sets live in `skills-optional/<set>/` and are linked only on request, because
every linked skill's description is sent with every session. Today there is one set, `aws`
(the AWS agent toolkit skills: Bedrock, CDK, SageMaker and the rest):

```
./link.sh --with aws   # core skills plus the aws set
./link.sh              # core skills only; removes the aws links
```

`--check` checks a set wherever any of its links are present, so either state passes. Each
set keeps its own `SOURCES.yaml`.

`plugins/dev-skills/scripts/sync-dev-skills.sh` links only — a copy is what drifts. The
`SOURCES.yaml` manifest records a monotonic version and checksum per skill and is regenerated
on every run. It refuses to replace a real directory: move that content into `skills/` instead
of maintaining a second copy.

Prompts are slash commands in pi and claude. Codex has no prompt directory, so send the
prompt text to a codex pane instead: `herdr agent prompt <pane> "$(cat prompts/review.md)"`.

Which model to use, and the commands to launch it, are in [models.md](models.md).

## A new machine

```bash
git clone git@github.com:shrivatsas/dev-setup.git && cd dev-setup
./install.sh              # check tools, wire this checkout, list what a human must do
./install.sh --install    # additionally install codex and the herdr plugin
```

`install.sh` links and adopts; it never invents an install command or a login. Credentials are
not in this repository: claude and codex accounts, `gh auth login`, and the AWS profiles are
per machine and per account.

Agent configuration is adopted the same way as skills, so one file serves every machine:

| source | linked to |
| --- | --- |
| `agents/claude/settings.json`, `agents/claude/hooks/*` | `~/.claude/` and every `~/.claude-accounts/*/` |
| `agents/pi/AGENTS.md`, `agents/pi/extensions/*`, `agents/pi/bin/*` | `~/.pi/agent/` |
| `agents/herdr/config.toml` | `~/.config/herdr/config.toml` (then `herdr server reload-config`) |
| `agents/codex/rules/services.rules` | `~/.codex/rules/services.rules` and every `~/.codex-accounts/*/rules/services.rules` |

Two files are **seeded, never linked**: `agents/codex/config.toml` and `agents/pi/settings.json`.
Pi and Codex rewrite those themselves — device ids, changelog markers, plugin and marketplace
state — so a link would push the agent's own state into this repository. `install.sh` copies
them only when the destination is missing. For Codex, `link.sh` then refreshes only the
portable settings from `agents/codex/config.toml` in the base and every existing account.

The shared defaults include `approval_policy = "on-request"` and
`approvals_reviewer = "auto_review"`. Start plain `codex`; no profile flag is required.
The shared model default is GPT-6 Astra at medium effort; explicit CLI model options
take precedence. Project trust, hook trust, credentials,
local MCP endpoints, and Desktop runtime/plugin registrations remain in each local config.
Do not copy those values into the shared defaults. Updating existing preferences saves a
local `.bak-` copy first. The sync verifies that every other parsed setting is preserved.
Rerun `link.sh` after editing the shared defaults. Python 3.11 or newer is required.
The former `shared.config.toml` links into this repository are removed during migration;
remove `--profile shared` from any launcher where you previously added it.

To wire only Codex without changing the other agents:

```bash
./link.sh --codex-only
./link.sh --codex-only --check
```

The shared command rules allow routine `gh pr`, `gh issue`, `gh run`, and `linear issue`
read commands outside the sandbox without prompting. Writes and arbitrary API/GraphQL calls
retain normal approval handling. Rules load at startup even without selecting the profile.
A managed session policy that rejects sandbox escalation must be changed at its source;
the shared defaults cannot override enforced policy. Restart Codex after wiring.

When a real file is in the way and differs, `link.sh` saves a `.bak-` copy before linking, so
the first run on an existing machine is reversible.

## Customization

The scripts contain many commented-out sections for optional tools. Uncomment what you need:
- Cloud CLIs (AWS, Azure, Terraform)
- Formal methods tools (TLA+, Alloy)
- Additional languages (Elixir, Haskell, Rust, Scala)
- VirtualBox/Vagrant for VMs

## License

MIT License - See [LICENSE](LICENSE) for details.


### GitHub attribution for Codex

`agents/codex/bin/agent-attribution` prints the required attribution line from the current
session's rollout log. `./link.sh --codex-only` links it and the shared Codex `AGENTS.md` into
`~/.codex` and each existing `~/.codex-accounts/*` directory.

```bash
python3 "${CODEX_HOME:-$HOME/.codex}/bin/agent-attribution"
python3 agents/codex/tests/test_attribution.py
```

The helper uses `CODEX_THREAD_ID`, or accepts `--session <id>` and an optional `--log <path>`.
It uses the latest recorded model and effort (including after a model switch), with cumulative
input/output totals from the latest usage record, not a sum of cumulative records. Missing usage
prints `tokens: unknown`; missing model or effort, ambiguous logs, and mismatched session IDs
return an error. A partially written final log record is ignored. Requires Python 3 and no packages.
