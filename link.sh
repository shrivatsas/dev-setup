#!/usr/bin/env bash
# Wire this machine to dev-setup as the single source.
#
# Symlinks only. Skills and review prompts are edited in this checkout and are visible to
# every agent immediately; nothing is copied, so nothing can drift.
#
#   ./link.sh            link skills and prompts into every agent directory
#   ./link.sh --check    report drift only; exit 1 if anything is unwired
#   ./link.sh --codex-only  sync Codex preferences, instructions, helpers and command rules only
#   ./link.sh --with aws  also link the optional skill set skills-optional/aws (repeatable)
#
# Optional skill sets live in skills-optional/<set>/ and load only when asked for: every
# linked skill's description is sent with every session, so a set used on a few projects
# costs context on all of them. A run without --with <set> removes that set's links; --check
# treats a set as on wherever any of its links already exist.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS="$ROOT/skills"
OPTIONAL="$ROOT/skills-optional"
PROMPTS="$ROOT/prompts"
SYNC="$ROOT/plugins/dev-skills/scripts/sync-dev-skills.sh"

CHECK=0
CODEX_ONLY=0
WITH=()
usage() { echo "usage: $0 [--check] [--codex-only] [--with SET]..." >&2; exit 2; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) CHECK=1; shift ;;
    --codex-only) CODEX_ONLY=1; shift ;;
    --with)
      [[ $# -ge 2 ]] || usage
      [[ -d "$OPTIONAL/$2" ]] || { echo "no optional skill set: $2 (have: $(ls "$OPTIONAL" | tr '\n' ' '))" >&2; exit 2; }
      WITH+=("$2"); shift 2 ;;
    *) usage ;;
  esac
done

wanted_set() {
  local w
  for w in ${WITH[@]+"${WITH[@]}"}; do [[ "$w" == "$1" ]] && return 0; done
  return 1
}

# Is any skill of optional set $2 linked into directory $1?
set_linked() {
  local entry
  for entry in "$1"/*; do
    [[ -L "$entry" ]] || continue
    case "$(readlink "$entry")" in "$OPTIONAL/$2"/*) return 0 ;; esac
  done
  return 1
}

# Skill directories per agent:
#   ~/.agents/skills, ~/.claude/skills, ~/.codex/skills — pi, claude and codex all read more
#     than one of these, so keeping all three populated means no agent goes without skills
#   ~/.gemini/config/skills — antigravity-cli (agy) reads skills only from a customization
#     root: the workspace's .agents/skills (nothing to link there) or its global config dir,
#     ~/.gemini/config/, which is the one location shared by every project
#   ~/.claude-accounts/*/skills — claude's skill root lives inside its config dir, so each
#     account needs its own links
SKILL_TARGETS=(
  "$HOME/.agents/skills"
  "$HOME/.claude/skills"
  "$HOME/.codex/skills"
  "$HOME/.gemini/config/skills"
)
for acct in "$HOME"/.claude-accounts/*/; do
  [[ -d "$acct" ]] && SKILL_TARGETS+=("${acct}skills")
done

# Agent prompt/command directories: agent|dir. Codex is unlisted until its custom prompt
# format is verified on this machine.
PROMPT_TARGETS=(
  "pi|$HOME/.pi/agent/prompts"
  "claude|$HOME/.claude/commands"
)

fail=0

check_source() {
  local dir="$1" root="$2" src name dst
  for src in "$root"/*/; do
    name="$(basename "$src")"
    [[ -f "$src/SKILL.md" ]] || continue
    dst="$dir/$name"
    if [[ -L "$dst" ]]; then
      [[ "$(readlink "$dst")" == "${src%/}" ]] && continue
      echo "drift    ${dir/#$HOME/\~}/$name -> $(readlink "$dst")"
      fail=1
    elif [[ -e "$dst" ]]; then
      echo "copy     ${dir/#$HOME/\~}/$name (real path, not a link)"
      fail=1
    else
      echo "missing  ${dir/#$HOME/\~}/$name"
      fail=1
    fi
  done
}

link_skills() {
  local set setdir
  for dir in "${SKILL_TARGETS[@]}"; do
    if [[ "$CHECK" -eq 1 ]]; then
      check_source "$dir" "$SKILLS"
      for setdir in "$OPTIONAL"/*/; do
        set="$(basename "$setdir")"
        if wanted_set "$set" || set_linked "$dir" "$set"; then
          check_source "$dir" "${setdir%/}"
        fi
      done
      if [[ -d "$dir" ]]; then
        # Only a link into dev-setup whose source vanished is an orphan; the agent's own
        # entries in its skills directory are not ours to judge.
        for entry in "$dir"/*; do
          [[ -L "$entry" ]] || continue
          target="$(readlink "$entry")"
          case "$target" in "$SKILLS"/*|"$OPTIONAL"/*) ;; *) continue ;; esac
          [[ -e "$target" ]] && continue
          echo "orphan   ${entry/#$HOME/\~} (link to a removed skill)"
          fail=1
        done
      fi
    else
      echo "== ${dir/#$HOME/\~}"
      "$SYNC" --target "$dir" --prune --force >/dev/null
      for setdir in "$OPTIONAL"/*/; do
        set="$(basename "$setdir")"
        if wanted_set "$set"; then
          "$SYNC" --source "${setdir%/}" --target "$dir" --prune --force >/dev/null
          echo "   + $set"
        else
          for entry in "$dir"/*; do
            [[ -L "$entry" ]] || continue
            case "$(readlink "$entry")" in "$OPTIONAL/$set"/*) rm -f "$entry" ;; esac
          done
        fi
      done
    fi
  done
}

link_prompts() {
  for entry in "${PROMPT_TARGETS[@]}"; do
    agent="${entry%%|*}"
    dir="${entry#*|}"
    if [[ "$CHECK" -eq 1 ]]; then
      if [[ ! -d "$dir" ]]; then
        echo "missing  ${dir/#$HOME/\~} (no prompt dir for $agent)"
        fail=1
        continue
      fi
      for src in "$PROMPTS"/*.md; do
        [[ -e "$src" ]] || continue
        name="$(basename "$src")"
        dst="$dir/$name"
        if [[ ! -e "$dst" ]]; then
          echo "missing  ${dir/#$HOME/\~}/$name"
          fail=1
        elif [[ ! -L "$dst" ]] || [[ "$(readlink "$dst")" != "$src" ]]; then
          echo "drift    ${dir/#$HOME/\~}/$name (not a link to dev-setup)"
          fail=1
        fi
      done
      for dst in "$dir"/*.md; do
        [[ -e "$dst" ]] || continue
        [[ -L "$dst" ]] && continue
        echo "copy     ${dir/#$HOME/\~}/$(basename "$dst") (real file, not a link)"
        fail=1
      done
    else
      mkdir -p "$dir"
      echo "== ${dir/#$HOME/\~} ($agent)"
      for src in "$PROMPTS"/*.md; do
        [[ -e "$src" ]] || continue
        ln -sfn "$src" "$dir/$(basename "$src")"
      done
    fi
  done
}

# Agent configuration adopted from this checkout: one source, same as skills and prompts.
agent_pairs() {
  local f acct
  # config.toml stays writable and local; command rules link to the shared source.
  for acct in "$HOME/.codex" "$HOME"/.codex-accounts/*/; do
    [[ "$acct" == "$HOME/.codex" || -d "$acct" ]] || continue
    printf '%s\t%s\n' "agents/codex/rules/services.rules" "${acct%/}/rules/services.rules"
    printf '%s\t%s\n' "agents/codex/AGENTS.md" "${acct%/}/AGENTS.md"
    printf '%s\t%s\n' "agents/codex/bin/agent-attribution" "${acct%/}/bin/agent-attribution"
  done
  [[ "$CODEX_ONLY" -eq 0 ]] || return 0
  printf '%s\t%s\n' \
    "agents/pi/AGENTS.md"       "$HOME/.pi/agent/AGENTS.md" \
    "agents/herdr/config.toml"  "$HOME/.config/herdr/config.toml"
  for f in "$ROOT"/agents/pi/extensions/*; do
    [[ -e "$f" ]] || continue
    printf '%s\t%s\n' "agents/pi/extensions/$(basename "$f")" "$HOME/.pi/agent/extensions/$(basename "$f")"
  done
  # helper scripts pi runs from its own bin dir (pi's managed files, e.g. `pi` and `fd`,
  # live there too; only the names in this checkout are ours to own)
  for f in "$ROOT"/agents/pi/bin/*; do
    [[ -e "$f" ]] || continue
    printf '%s\t%s\n' "agents/pi/bin/$(basename "$f")" "$HOME/.pi/agent/bin/$(basename "$f")"
  done
  for f in "$ROOT"/agents/claude/hooks/*; do
    [[ -e "$f" ]] || continue
    printf '%s\t%s\n' "agents/claude/hooks/$(basename "$f")" "$HOME/.claude/hooks/$(basename "$f")"
  done
  # claude helper scripts sit on PATH rather than in its config dir
  for f in "$ROOT"/agents/claude/bin/*; do
    [[ -e "$f" ]] || continue
    printf '%s\t%s\n' "agents/claude/bin/$(basename "$f")" "$HOME/.local/bin/$(basename "$f")"
  done
  # claude reads its configuration from the active config dir, so each account needs the
  # same hooks as ~/.claude. settings.json is seeded by install.sh, not linked: claude
  # rewrites it (autoMode and friends), so a link pushes its own state into this repo.
  for acct in "$HOME"/.claude-accounts/*/; do
    [[ -d "$acct" ]] || continue
    for f in "$ROOT"/agents/claude/hooks/*; do
      [[ -e "$f" ]] || continue
      printf '%s\t%s\n' "agents/claude/hooks/$(basename "$f")" "${acct}hooks/$(basename "$f")"
    done
  done
}

link_agents() {
  local rel dst src
  while IFS=$'\t' read -r rel dst; do
    src="$ROOT/$rel"
    [[ -f "$src" ]] || continue

    if [[ "$CHECK" -eq 1 ]]; then
      if [[ ! -e "$dst" ]]; then
        echo "missing  ${dst/#$HOME/\~} (from $rel)"
        fail=1
      elif [[ ! -L "$dst" ]] || [[ "$(readlink "$dst")" != "$src" ]]; then
        echo "drift    ${dst/#$HOME/\~} (not a link to $rel)"
        fail=1
      fi
      continue
    fi

    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" ]]; then
      [[ "$(readlink "$dst")" == "$src" ]] || { ln -sfn "$src" "$dst"; echo "relink   ${dst/#$HOME/\~}"; }
    elif [[ -e "$dst" ]]; then
      if cmp -s "$dst" "$src"; then
        rm -f "$dst"; ln -s "$src" "$dst"
        echo "link     ${dst/#$HOME/\~}"
      else
        cp -p "$dst" "$dst.bak-$(date +%Y%m%d-%H%M%S)"
        ln -sfn "$src" "$dst"
        echo "adopt    ${dst/#$HOME/\~} (kept a .bak copy)"
      fi
    else
      ln -s "$src" "$dst"
      echo "link     ${dst/#$HOME/\~}"
    fi
  done < <(agent_pairs)
}

# Files an agent rewrites for itself are seeded by install.sh, never linked. A link into
# this checkout hands the agent's own state back to the repository as a diff, so one counts
# as drift rather than wiring.
check_seeded() {
  local seeded=(
    "$HOME/.claude/settings.json"
    "$HOME/.codex/config.toml"
    "$HOME/.pi/agent/settings.json"
    "$HOME/.gemini/config/config.json"
  )
  local acct dst target
  for acct in "$HOME"/.claude-accounts/*/; do
    [[ -d "$acct" ]] && seeded+=("${acct}settings.json")
  done
  for dst in "${seeded[@]}"; do
    [[ -L "$dst" ]] || continue
    target="$(readlink "$dst")"
    case "$target" in
      "$ROOT"/*)
        echo "linked   ${dst/#$HOME/\~} -> $target (agent rewrites this; run ./install.sh)"
        fail=1
        ;;
    esac
  done
}

markdown_commands_note() {  cat <<'NOTE'

Prompt templates are argument-free by design: pi substitutes $1/$@ and claude uses
$ARGUMENTS, so a shared file cannot rely on either. Each command names its target and
the skill it follows; the PR number comes from the invocation line.
NOTE
}

if [[ "$CODEX_ONLY" -eq 0 ]]; then
  link_skills
  link_prompts
fi
codex_args=()
[[ "$CHECK" -eq 0 ]] || codex_args+=(--check)
if ! python3 "$ROOT/agents/codex/sync-config.py" "${codex_args[@]}" \
  "$ROOT/agents/codex/config.toml" "$HOME/.codex" "$HOME"/.codex-accounts/*/; then
  fail=1
  [[ "$CHECK" -eq 1 ]] || exit 1
fi
link_agents
[[ "$CHECK" -eq 0 ]] || check_seeded

if [[ "$CHECK" -eq 1 ]]; then
  if [[ "$fail" -eq 0 ]]; then
    echo "ok: requested configuration matches $ROOT"
  else
    echo "unwired: run ./link.sh" >&2
    exit 1
  fi
else
  if [[ "$CODEX_ONLY" -eq 0 ]]; then
    markdown_commands_note
  fi
fi
