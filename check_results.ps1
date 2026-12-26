# Read SQL*Plus output only. No database connection is needed.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string] $Directory,
    [switch] $ReportsOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$results = (Resolve-Path -LiteralPath $Directory).Path

function Read-RunLog([string] $FileName) {
    $path = Join-Path $results $FileName
    $content = [IO.File]::ReadAllText($path)
    if (-not $content.Trim()) { throw "Empty log: $FileName" }
    if ($content -match '(?im)^\s*(?:ORA-|SP2-|PLS-|TNS-)\d+') {
        throw "Unexpected error in $FileName - $($Matches[0])"
    }
    return $content
}

function Get-ReportRows([string] $stage) {
    $log = Read-RunLog "s2_10_$stage.log"
    $snapshot = [regex]::Match($log, '(?s)===== BEGIN REPORT ROWS =====(.*?)===== END REPORT ROWS =====')
    if (-not $snapshot.Success) { throw "Missing report snapshot: $stage" }
    $rows = @($snapshot.Groups[1].Value -split '\r?\n' | Where-Object { $_.Trim() })
    if ($rows.Count -ne 2003) { throw "Expected 2003 report rows at $stage, found $($rows.Count)." }
    foreach ($row in $rows) {
        if ($row -notmatch '^\s*\d+\s*\|' -or $row -match '##' -or ($row.Split('|').Length -ne 7)) {
            throw "Malformed or truncated report row at $stage."
        }
    }
    return $rows
}

if (-not $ReportsOnly) {
    $consoleLog = Read-RunLog 'install.log'
    if ($consoleLog -notmatch '(?m)^BANK_PROJECT_INSTALL_OK\s*$') { throw 'Final verification did not finish.' }
    $installSql = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'bank_project.sql'))
    $active = ($installSql -split '(?m)^EXIT SUCCESS ROLLBACK', 2)[0]
    foreach ($spool in [regex]::Matches($active, '(?im)^SPOOL +(\S+\.log) CREATE\s*$')) {
        $file = $spool.Groups[1].Value
        if (-not $file.Contains('&')) { $null = Read-RunLog $file }
    }
    $seed = Read-RunLog 'seed_output.log'
    $rules = ($seed -split 'Business rules \(all must be 0\)', 2)[-1]
    if ($rules -eq $seed -or $rules -match '(?m)\s[1-9]\d*\s*$' -or
        [regex]::Matches($rules,'(?m)^[^\r\n]+?\s+0\s*$').Count -lt 10) {
        throw 'Review the initial seed business-rule checks.'
    }
}

$intermediate = @(Get-ReportRows 'after_s2_09')
$final = @(Get-ReportRows 'after_s2_10')
for ($i = 0; $i -lt $intermediate.Count; $i++) {
    if ($intermediate[$i] -cne $final[$i]) { throw "Report mismatch at row $($i + 1)." }
}
Write-Output 'OK: all 2003 ordered report rows match between the two point 10 snapshots.'

$benchmarks = [ordered]@{
    's2_09_10_before_indexes_stats.log' = @(80, 80, 2003, 2003)
    's2_09_loan_payments_output.log' = @(80, 80)
    's2_10_after_s2_09.log' = @(2003, 2003)
    's2_10_after_s2_10.log' = @(2003, 2003)
}
foreach ($file in $benchmarks.Keys) {
    $content = Read-RunLog $file
    $gets = [regex]::Matches($content, '(?im)^\s*(\d+)\s+consistent gets\s*$')
    $rows = [regex]::Matches($content, '(?im)^\s*(\d+)\s+rows processed\s*$')
    if ($rows.Count -ne $benchmarks[$file].Count -or $gets.Count -ne $rows.Count) {
        throw "Missing SQL*Plus statistics: $file"
    }
    for ($i = 0; $i -lt $rows.Count; $i++) {
        if ([int]$rows[$i].Groups[1].Value -ne $benchmarks[$file][$i]) { throw "Unexpected row count in $file" }
        if ($i % 2 -eq 1) {
            Write-Output "$file (run $($i+1)): $($gets[$i].Groups[1].Value) consistent gets"
        }
    }
}
