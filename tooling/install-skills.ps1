param(
    [string]$Skill = ""
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$SkillsSource = Join-Path $RepoRoot "skills"

if (-not (Test-Path $SkillsSource)) {
    Write-Error "Skills directory not found: $SkillsSource"
}

$Targets = @(
    (Join-Path $HOME ".agents\skills"),
    (Join-Path $HOME ".gemini\config\skills")
)

$SkillDirs = Get-ChildItem -Path $SkillsSource -Directory
if ($Skill -ne "") {
    $SkillDirs = $SkillDirs | Where-Object { $_.Name -eq $Skill }
    if (-not $SkillDirs) {
        Write-Error "Skill '$Skill' not found under $SkillsSource"
    }
}

foreach ($TargetRoot in $Targets) {
    if (-not (Test-Path $TargetRoot)) {
        New-Item -ItemType Directory -Force -Path $TargetRoot | Out-Null
    }
}

foreach ($Dir in $SkillDirs) {
    $SkillMd = Join-Path $Dir.FullName "SKILL.md"
    if (-not (Test-Path $SkillMd)) {
        Write-Warning "Skipping $($Dir.Name): missing SKILL.md"
        continue
    }

    foreach ($TargetRoot in $Targets) {
        $Dest = Join-Path $TargetRoot $Dir.Name
        if (Test-Path $Dest) {
            Remove-Item -Recurse -Force $Dest
        }
        Copy-Item -Recurse -Force $Dir.FullName $Dest
        Write-Host "Installed [$($Dir.Name)] -> $Dest"
    }
}
