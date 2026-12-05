<#
.SYNOPSIS
    Builds a DataFlex workspace with df-cli - the build step of the CI pipeline.

.DESCRIPTION
    Runs "df-cli build" on the workspace and ends with exit code 0 when every project compiled,
    1 when one did not. Compiler errors are printed, and on GitHub Actions they are also written as
    error annotations, so they show on the run's summary page.

    Run it on your own PC exactly as the pipeline runs it:
        .\ci\Build.ps1
        .\ci\Build.ps1 -Target UnitTests -Toolchain 26.0.0+windows-32

.PARAMETER Workspace
    The workspace file. Default: the only .sws file in the repository root.

.PARAMETER Target
    One project to build (its name without .src). Default: all projects of the workspace.

.PARAMETER Toolchain
    The df-cli toolchain. Default 26.0.0+windows-64; use 26.0.0+windows-32 for 32-bit programs.

.PARAMETER DfCli
    The full path of df-cli.exe. Default: the DF_CLI environment variable, else DataFlex 26.0's Bin folder.
#>
param(
    [string]$Workspace = '',
    [string]$Target = '',
    [string]$Toolchain = '26.0.0+windows-64',
    [string]$DfCli = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$onGitHub = [bool]$env:GITHUB_ACTIONS

if (-not $DfCli) { $DfCli = $env:DF_CLI }
if (-not $DfCli) { $DfCli = 'C:\Program Files\DataFlex 26.0\Bin\df-cli.exe' }
if (-not (Test-Path $DfCli)) {
    Write-Host "df-cli was not found at '$DfCli'. Install DataFlex 26 on this machine, or set DF_CLI." -ForegroundColor Red
    exit 1
}

if (-not $Workspace) {
    $found = @(Get-ChildItem -Path $root -Filter *.sws -File)
    if ($found.Count -ne 1) {
        Write-Host "Found $($found.Count) .sws files in $root - pass -Workspace." -ForegroundColor Red
        exit 1
    }
    $Workspace = $found[0].FullName
}

# Old error files would be reported again: remove them first.
Get-ChildItem -Path $root -Filter *.err -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notlike '*\DfPkg\*' } | Remove-Item -Force

$cliArgs = @('build', '--toolchain', $Toolchain, '--write-errors')
if ($Target) { $cliArgs += @('--target', $Target) }
$cliArgs += $Workspace

Write-Host "df-cli $($cliArgs -join ' ')" -ForegroundColor Cyan
& $DfCli @cliArgs
$code = $LASTEXITCODE

# The compiler's own error list, one .err file per project that failed.
$errFiles = @(Get-ChildItem -Path $root -Filter *.err -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notlike '*\DfPkg\*' })
foreach ($f in $errFiles) {
    Write-Host ""
    Write-Host "Compiler errors in $($f.Name):" -ForegroundColor Red
    foreach ($line in (Get-Content $f.FullName)) {
        if (-not $line.Trim()) { continue }
        Write-Host "  $line"
        if ($onGitHub) { Write-Host "::error title=Compile error ($($f.BaseName))::$line" }
    }
}

if ($code -ne 0 -or $errFiles.Count -gt 0) {
    Write-Host ""
    Write-Host "BUILD FAILED (df-cli exit code $code)." -ForegroundColor Red
    exit 1
}
Write-Host ""
Write-Host "Build OK." -ForegroundColor Green
exit 0
