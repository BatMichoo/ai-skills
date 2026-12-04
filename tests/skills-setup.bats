#!/usr/bin/env bats

# Runs skills-setup.sh against a fake HOME and a fake skills/ tree, so the
# real ~/.claude/skills and ~/.gemini/skills are never touched.

setup() {
    FAKE_REPO="$BATS_TEST_TMPDIR/repo"
    FAKE_HOME="$BATS_TEST_TMPDIR/home"
    mkdir -p "$FAKE_REPO/skills/alpha" "$FAKE_REPO/skills/beta/references" "$FAKE_HOME"
    cp "$BATS_TEST_DIRNAME/../skills-setup.sh" "$FAKE_REPO/"
    echo "alpha" > "$FAKE_REPO/skills/alpha/SKILL.md"
    echo "beta" > "$FAKE_REPO/skills/beta/SKILL.md"
    echo "ref" > "$FAKE_REPO/skills/beta/references/notes.md"
    SCRIPT="$FAKE_REPO/skills-setup.sh"
    HOME="$FAKE_HOME"
    export HOME
}

@test "-h shows help and exits 0" {
    run bash "$SCRIPT" -h
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "unknown option fails with usage" {
    run bash "$SCRIPT" --nope
    [ "$status" -eq 1 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "no args shows the menu; option 4 exits without copying" {
    run bash "$SCRIPT" <<< "4"
    [ "$status" -eq 0 ]
    [[ "$output" == *"AI Skills Setup"* ]]
    [ ! -e "$FAKE_HOME/.claude/skills" ]
    [ ! -e "$FAKE_HOME/.gemini/skills" ]
}

@test "menu option 1 copies to Claude only" {
    run bash "$SCRIPT" <<< "1"
    [ "$status" -eq 0 ]
    [ -f "$FAKE_HOME/.claude/skills/alpha/SKILL.md" ]
    [ ! -e "$FAKE_HOME/.gemini/skills" ]
}

@test "-c copies every skill, nested files included, to ~/.claude/skills" {
    run bash "$SCRIPT" -c
    [ "$status" -eq 0 ]
    [ "$(cat "$FAKE_HOME/.claude/skills/alpha/SKILL.md")" = "alpha" ]
    [ "$(cat "$FAKE_HOME/.claude/skills/beta/references/notes.md")" = "ref" ]
    [ ! -e "$FAKE_HOME/.gemini/skills" ]
    [[ "$output" == *"2 skill(s) copied to Claude Code"* ]]
}

@test "-g copies to ~/.gemini/skills only" {
    run bash "$SCRIPT" -g
    [ "$status" -eq 0 ]
    [ -f "$FAKE_HOME/.gemini/skills/alpha/SKILL.md" ]
    [ ! -e "$FAKE_HOME/.claude/skills" ]
}

@test "--all copies to both AIs" {
    run bash "$SCRIPT" --all
    [ "$status" -eq 0 ]
    [ -f "$FAKE_HOME/.claude/skills/beta/SKILL.md" ]
    [ -f "$FAKE_HOME/.gemini/skills/beta/SKILL.md" ]
}

@test "overwrites an existing skill and drops files no longer in the repo" {
    mkdir -p "$FAKE_HOME/.claude/skills/alpha"
    echo "old" > "$FAKE_HOME/.claude/skills/alpha/SKILL.md"
    echo "stale" > "$FAKE_HOME/.claude/skills/alpha/stale.md"
    run bash "$SCRIPT" -c
    [ "$status" -eq 0 ]
    [ "$(cat "$FAKE_HOME/.claude/skills/alpha/SKILL.md")" = "alpha" ]
    [ ! -e "$FAKE_HOME/.claude/skills/alpha/stale.md" ]
}

@test "leaves skills not managed by this repo alone" {
    mkdir -p "$FAKE_HOME/.claude/skills/mine"
    echo "keep" > "$FAKE_HOME/.claude/skills/mine/SKILL.md"
    run bash "$SCRIPT" -c
    [ "$status" -eq 0 ]
    [ "$(cat "$FAKE_HOME/.claude/skills/mine/SKILL.md")" = "keep" ]
}

@test "skips directories under skills/ that have no SKILL.md" {
    mkdir -p "$FAKE_REPO/skills/not-a-skill"
    run bash "$SCRIPT" -c
    [ "$status" -eq 0 ]
    [ ! -e "$FAKE_HOME/.claude/skills/not-a-skill" ]
}

@test "real repo: every skill has a SKILL.md with name and description frontmatter" {
    for skill in "$BATS_TEST_DIRNAME"/../skills/*/; do
        name="$(basename "$skill")"
        [ -f "$skill/SKILL.md" ]
        head -1 "$skill/SKILL.md" | grep -qx -- "---"
        grep -qx "name: $name" "$skill/SKILL.md"
        grep -q "^description: ." "$skill/SKILL.md"
    done
}
