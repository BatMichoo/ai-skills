# AGENTS.md

Instructions for AI coding agents working in this repository.

## What this is

A collection of personal AI agent skills, kept in one place and copied into each AI tool's skills directory by `skills-setup.sh` (Linux) or `skills-setup.ps1` (Windows). It is a normal git repository, cloned to `~/.ai-skills`. Unlike the `dotfiles` repo it is **not** a bare repo, so plain `git` works.

Supported targets:

| AI | Skills directory |
|----|------------------|
| Claude Code | `~/.claude/skills/<name>/` |
| Gemini CLI / Antigravity | `~/.gemini/skills/<name>/` |

## Repository layout

- `skills/<name>/SKILL.md`: one directory per skill. The directory name must match the `name:` field in the frontmatter, and the frontmatter must have a `description:`. Extra files (references, scripts) go next to `SKILL.md` and are copied with it.
- `skills-setup.sh` / `skills-setup.ps1`: copy every `skills/*/` that has a `SKILL.md` into the selected AI's skills directory. Same-named skills there are overwritten; other skills are left alone.
- `tests/*.bats`: bats suite. Tests always run against a fake `HOME`, never the real skills directories. Run with `bats tests/`.
- `README.md`: keep it in sync when adding a skill, a target AI, or a script option.

## Adding a skill

1. Create `skills/<name>/SKILL.md` with `name` and `description` frontmatter.
2. Add it to the skills list in `README.md`.
3. Run `bats tests/` (it checks every skill's frontmatter).
4. Run `./skills-setup.sh --all` to install it locally.

## Adding a target AI

Add a flag, a menu entry and a `copy_skills` call in both `skills-setup.sh` and `skills-setup.ps1`, add tests, and update the table above and `README.md`.

## Dotfiles integration

`sys-setup.sh` / `sys-setup.ps1` in the `dotfiles` repo (`BatMichoo/dotfiles`) clone or pull this repo into `~/.ai-skills` and run the setup script for the matching target right after installing Claude Code or Gemini CLI. Changing a script's flags here means updating those callers too.

## Commit conventions

Conventional Commits: `type(scope): short summary`, e.g. `feat(skills): add docker-image-best-practices`, `fix(setup): skip dirs without SKILL.md`. Keep unrelated changes in separate commits.

## Remote

`origin` is `git@github.com:BatMichoo/ai-skills.git` (public). Never force-push, and don't push without being explicitly asked to.
