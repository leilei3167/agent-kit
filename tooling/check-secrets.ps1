$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Files = Get-ChildItem -Path $RepoRoot -Recurse -File | Where-Object {
    $_.FullName -notmatch '[\\/]\.git[\\/]' -and
    $_.Name -notin @('check-secrets.ps1', 'check-secrets.sh')
}

$Violations = New-Object System.Collections.Generic.List[string]

$TokenPatterns = @(
    @{ Name = "Private Key Header"; Regex = '-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----' },
    @{ Name = "GitHub Token"; Regex = '(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' },
    @{ Name = "OpenAI-style Key"; Regex = '(?<![A-Za-z0-9])sk-[A-Za-z0-9]{16,}' },
    @{ Name = "Google API Key"; Regex = 'AIza[0-9A-Za-z_-]{30,}' },
    @{ Name = "AWS Access Key"; Regex = 'AKIA[0-9A-Z]{16}' },
    @{ Name = "Secret Gist URL"; Regex = 'https?://gist\.github(usercontent)?\.com/[^/\s]+/[0-9a-fA-F]{20,40}' },
    @{ Name = "GCP Billing Account ID"; Regex = '(?<![0-9A-F-])[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}(?![0-9A-F-])' }
)

$UuidRegex = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
$IpRegex = '(?<![0-9.])(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(?![0-9.])'
$EmailRegex = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'

function Test-AllowedIp([int]$a, [int]$b, [int]$c, [int]$d) {
    if ($a -gt 255 -or $b -gt 255 -or $c -gt 255 -or $d -gt 255) { return $true }
    if ($a -eq 0 -or $a -eq 10 -or $a -eq 127 -or $a -ge 240) { return $true }
    if ($a -eq 172 -and $b -ge 16 -and $b -le 31) { return $true }
    if ($a -eq 192 -and $b -eq 168) { return $true }
    if ($a -eq 100 -and $b -ge 64 -and $b -le 127) { return $true }
    if ($a -eq 198 -and ($b -eq 18 -or $b -eq 19)) { return $true }
    if ($a -eq 169 -and $b -eq 254) { return $true }
    # RFC 5737 documentation IP blocks
    if ($a -eq 192 -and $b -eq 0 -and $c -eq 2) { return $true }
    if ($a -eq 198 -and $b -eq 51 -and $c -eq 100) { return $true }
    if ($a -eq 203 -and $b -eq 0 -and $c -eq 113) { return $true }
    # Public DNS resolvers
    $ip = "$a.$b.$c.$d"
    if ($ip -in @('1.1.1.1', '1.0.0.1', '8.8.8.8', '8.8.4.4', '9.9.9.9', '223.5.5.5', '223.6.6.6', '119.29.29.29')) { return $true }
    return $false
}

foreach ($File in $Files) {
    $RelPath = $File.FullName.Substring($RepoRoot.Length + 1)
    $Lines = Get-Content -Path $File.FullName -Encoding UTF8 -ErrorAction SilentlyContinue
    if (-not $Lines) { continue }

    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $LineNo = $i + 1
        $Line = $Lines[$i]

        foreach ($P in $TokenPatterns) {
            if ($Line -match $P.Regex) {
                $Violations.Add("${RelPath}:${LineNo} [$($P.Name)] -> $($Matches[0])")
            }
        }

        foreach ($m in [regex]::Matches($Line, $UuidRegex)) {
            if ($m.Value -ne '00000000-0000-0000-0000-000000000000') {
                $Violations.Add("${RelPath}:${LineNo} [UUID] -> $($m.Value)")
            }
        }

        foreach ($m in [regex]::Matches($Line, $IpRegex)) {
            $a = [int]$m.Groups[1].Value; $b = [int]$m.Groups[2].Value
            $c = [int]$m.Groups[3].Value; $d = [int]$m.Groups[4].Value
            if (-not (Test-AllowedIp $a $b $c $d)) {
                $Violations.Add("${RelPath}:${LineNo} [Public IPv4] -> $($m.Value)")
            }
        }

        foreach ($m in [regex]::Matches($Line, $EmailRegex)) {
            if ($m.Value -notmatch '@(cn\.mrs|example\.(com|org|net)|users\.noreply\.github\.com)$') {
                $Violations.Add("${RelPath}:${LineNo} [Email] -> $($m.Value)")
            }
        }
    }
}

if ($Violations.Count -gt 0) {
    Write-Host "SECRET CHECK FAILED! Potential sensitive items found:" -ForegroundColor Red
    $Violations | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}

Write-Host "SECRET CHECK PASSED: Scanned $($Files.Count) files, 0 violations found." -ForegroundColor Green
exit 0
