#!/usr/bin/env pwsh
# 用 PowerShell 自带解析器检查所有 .ps1 的语法（不需要 PSScriptAnalyzer）。
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$files = Get-ChildItem -Path $root -Recurse -Filter *.ps1 -File |
    Where-Object { $_.FullName -notmatch '\\\.git\\' }

if (-not $files) {
    Write-Host "没有找到 .ps1 文件"
    exit 0
}

$bad = 0
foreach ($f in $files) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) {
        $bad++
        foreach ($e in $errors) {
            Write-Host "::error file=$($f.FullName),line=$($e.Extent.StartLineNumber)::$($e.Message)"
        }
    }
}

Write-Host "checked $($files.Count) script(s), $bad with syntax errors"
exit $(if ($bad -gt 0) { 1 } else { 0 })
