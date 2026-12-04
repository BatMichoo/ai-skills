# 🤖 BatMichoo's AI Skills

Personal agent skills, kept in one repo and copied into each AI tool's skills directory.

## 🚀 Install

The [dotfiles](https://github.com/BatMichoo/dotfiles) setup does this automatically: installing Claude Code or Gemini CLI through `sys-setup.sh` (or `sys-setup.ps1` on Windows) clones this repo to `~/.ai-skills` and copies the skills for that AI. Re-running the install pulls the latest skills first.

To install by hand:

```bash
git clone https://github.com/BatMichoo/ai-skills.git ~/.ai-skills
~/.ai-skills/skills-setup.sh --all
```

### 🪟 Windows

```powershell
git clone https://github.com/BatMichoo/ai-skills.git $HOME\.ai-skills
powershell -ExecutionPolicy Bypass -File $HOME\.ai-skills\skills-setup.ps1 -All
```

## 🛠️ Usage

```
skills-setup.sh [options]

  -c, --claude    Copy skills to Claude Code (~/.claude/skills)
  -g, --gemini    Copy skills to Gemini CLI / Antigravity (~/.gemini/skills)
  --all           Copy skills to every supported AI
  -h, --help      Show this help message
```

Run without options for an interactive menu. The PowerShell script takes `-c`/`-Claude`, `-g`/`-Gemini`, `-All` and `-h`/`-Help`.

Copying overwrites any skill of the same name in the target directory, so the repo stays the source of truth. Skills installed from elsewhere are left alone. To update after editing a skill, run the script again.

## 📚 Skills

- **`docker-image-best-practices`**: writing, reviewing and optimizing Dockerfiles: layer caching, multi-stage builds, image size, build secrets, non-root users and signal handling.

## 📁 Layout

```
skills/<name>/SKILL.md   one directory per skill, plus any extra files it uses
skills-setup.sh          Linux installer
skills-setup.ps1         Windows installer
tests/                   bats suite (run: bats tests/)
```
