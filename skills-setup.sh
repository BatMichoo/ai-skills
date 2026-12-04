#!/usr/bin/env bash
# AI Skills Setup Script
# Copies every skill under skills/ into the skills directory of the selected
# AI tool(s). Existing skills with the same name are overwritten: this repo is
# the source of truth.
set -euo pipefail

log_info() {
    echo -e "\033[1;34m[INFO]\033[0m $1"
}

log_error() {
    echo -e "\033[1;31m[ERROR]\033[0m $1" >&2
}

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"

CLAUDE_SKILLS_DIR="$HOME/.claude/skills"
GEMINI_SKILLS_DIR="$HOME/.gemini/skills"

RUN_CLAUDE=false
RUN_GEMINI=false

show_help() {
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -c, --claude    Copy skills to Claude Code ($CLAUDE_SKILLS_DIR)"
    echo "  -g, --gemini    Copy skills to Gemini CLI / Antigravity ($GEMINI_SKILLS_DIR)"
    echo "  --all           Copy skills to every supported AI"
    echo "  -h, --help      Show this help message"
}

# Parse options
while [ $# -gt 0 ]; do
    case "$1" in
        -c|--claude)
            RUN_CLAUDE=true
            shift
            ;;
        -g|--gemini)
            RUN_GEMINI=true
            shift
            ;;
        --all)
            RUN_CLAUDE=true
            RUN_GEMINI=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            show_help
            exit 1
            ;;
    esac
done

# If no flags are set, run the interactive menu
if [ "$RUN_CLAUDE" = false ] && [ "$RUN_GEMINI" = false ]; then
    echo "==========================================="
    echo "    🤖 AI Skills Setup"
    echo "==========================================="
    echo "1) Claude Code"
    echo "2) Gemini CLI / Antigravity"
    echo "3) All"
    echo "4) Exit"
    echo "==========================================="
    read -p "Select option [1-4]: " OPTION
    case "$OPTION" in
        1)
            RUN_CLAUDE=true
            ;;
        2)
            RUN_GEMINI=true
            ;;
        3)
            RUN_CLAUDE=true
            RUN_GEMINI=true
            ;;
        *)
            echo "Exiting..."
            exit 0
            ;;
    esac
fi

# Copies each skills/<name>/ directory into the target dir, replacing any
# existing copy so files removed from the repo don't linger.
copy_skills() {
    local label="$1"
    local target="$2"
    local skill name count=0

    log_info "Copying skills to $label ($target)..."
    mkdir -p "$target"
    for skill in "$SKILLS_SRC"/*/; do
        [ -f "$skill/SKILL.md" ] || continue
        name="$(basename "$skill")"
        rm -rf "${target:?}/$name"
        cp -R "$skill" "$target/$name"
        echo "  Copied: $name"
        count=$((count + 1))
    done
    log_info "$count skill(s) copied to $label."
}

if [ ! -d "$SKILLS_SRC" ]; then
    log_error "Skills directory not found: $SKILLS_SRC"
    exit 1
fi

if [ "$RUN_CLAUDE" = true ]; then
    copy_skills "Claude Code" "$CLAUDE_SKILLS_DIR"
fi

if [ "$RUN_GEMINI" = true ]; then
    copy_skills "Gemini CLI" "$GEMINI_SKILLS_DIR"
fi
