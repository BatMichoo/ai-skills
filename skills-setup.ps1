# AI Skills Setup Script (Windows). Mirrors skills-setup.sh.
# Copies every skill under skills\ into the skills directory of the selected
# AI tool(s). Existing skills with the same name are overwritten: this repo is
# the source of truth. Works on Windows PowerShell 5.1 and PowerShell 7+.
param(
    [Alias('c')][switch]$Claude,
    [Alias('g')][switch]$Gemini,
    [switch]$All,
    [Alias('h')][switch]$Help
)
$ErrorActionPreference = 'Stop'

function Write-Info([string]$Message) {
    Write-Host '[INFO] ' -ForegroundColor Blue -NoNewline
    Write-Host $Message
}

function Write-Err([string]$Message) {
    Write-Host '[ERROR] ' -ForegroundColor Red -NoNewline
    Write-Host $Message
}

$SkillsSrc = Join-Path $PSScriptRoot 'skills'
$ClaudeSkillsDir = Join-Path $HOME (Join-Path '.claude' 'skills')
$GeminiSkillsDir = Join-Path $HOME (Join-Path '.gemini' 'skills')

function Show-Help {
    Write-Host "Usage: skills-setup.ps1 [options]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -c, -Claude    Copy skills to Claude Code ($ClaudeSkillsDir)"
    Write-Host "  -g, -Gemini    Copy skills to Gemini CLI / Antigravity ($GeminiSkillsDir)"
    Write-Host "  -All           Copy skills to every supported AI"
    Write-Host "  -h, -Help      Show this help message"
}

if ($Help) {
    Show-Help
    exit 0
}

if ($All) {
    $Claude = $true
    $Gemini = $true
}

# If no flags are set, run the interactive menu
if (-not $Claude -and -not $Gemini) {
    Write-Host '==========================================='
    Write-Host '    AI Skills Setup'
    Write-Host '==========================================='
    Write-Host '1) Claude Code'
    Write-Host '2) Gemini CLI / Antigravity'
    Write-Host '3) All'
    Write-Host '4) Exit'
    Write-Host '==========================================='
    switch (Read-Host 'Select option [1-4]') {
        '1' { $Claude = $true }
        '2' { $Gemini = $true }
        '3' { $Claude = $true; $Gemini = $true }
        default {
            Write-Host 'Exiting...'
            exit 0
        }
    }
}

# Copies each skills\<name>\ directory into the target dir, replacing any
# existing copy so files removed from the repo don't linger.
function Copy-Skills([string]$Label, [string]$Target) {
    Write-Info "Copying skills to $Label ($Target)..."
    New-Item -ItemType Directory -Force -Path $Target | Out-Null
    $count = 0
    foreach ($skill in Get-ChildItem -Path $SkillsSrc -Directory) {
        if (-not (Test-Path (Join-Path $skill.FullName 'SKILL.md'))) { continue }
        $dest = Join-Path $Target $skill.Name
        if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
        Copy-Item -Recurse -Path $skill.FullName -Destination $dest
        Write-Host "  Copied: $($skill.Name)"
        $count++
    }
    Write-Info "$count skill(s) copied to $Label."
}

if (-not (Test-Path $SkillsSrc)) {
    Write-Err "Skills directory not found: $SkillsSrc"
    exit 1
}

if ($Claude) { Copy-Skills 'Claude Code' $ClaudeSkillsDir }
if ($Gemini) { Copy-Skills 'Gemini CLI' $GeminiSkillsDir }
