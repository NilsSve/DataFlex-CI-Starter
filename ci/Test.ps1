<#
.SYNOPSIS
    Runs the DFUnit test program unattended, with a time limit - the test step of the CI pipeline.

.DESCRIPTION
    Starts the test program with -c -o <xml>: DFUnit then runs every test without a window and
    writes the results as JUnit XML. The script reads that file, prints every failed test, and ends
    with exit code 0 when all tests passed, 1 when not.

    The time limit matters on a build server. A DataFlex program that shows an error box waits for
    someone to click OK - and on a build server no one ever does. Without a limit the run would hang
    until GitHub cancels it, hours later. With one, the program is stopped and the run fails with a
    message that says what probably happened.

    On GitHub Actions the failed tests are also written as error annotations and as a table on the
    run's summary page.

    Run it on your own PC exactly as the pipeline runs it:
        .\ci\Test.ps1
        .\ci\Test.ps1 -TestProgram Programs\UnitTests.exe -TimeoutMinutes 5

.PARAMETER TestProgram
    The test program, from the repository root. Default Programs\UnitTests64.exe.

.PARAMETER ResultFile
    Where the JUnit XML goes, from the repository root. Default test-results.xml.

.PARAMETER TimeoutMinutes
    How long the tests may run before the program is stopped. Default 10.
#>
param(
    [string]$TestProgram = 'Programs\UnitTests64.exe',
    [string]$ResultFile = 'test-results.xml',
    [int]$TimeoutMinutes = 10
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$onGitHub = [bool]$env:GITHUB_ACTIONS

function Resolve-FromRoot([string]$path) {
    if ([IO.Path]::IsPathRooted($path)) { return $path }
    return (Join-Path $root $path)
}

function Write-Summary([string]$text) {
    if ($env:GITHUB_STEP_SUMMARY) { Add-Content -Path $env:GITHUB_STEP_SUMMARY -Value $text -Encoding utf8 }
}

$exe = Resolve-FromRoot $TestProgram
$xml = Resolve-FromRoot $ResultFile
if (-not (Test-Path $exe)) {
    Write-Host "The test program '$exe' is not there - did the build step run?" -ForegroundColor Red
    exit 1
}
if (Test-Path $xml) { Remove-Item $xml -Force }

Write-Host "Running $TestProgram -c -o $ResultFile (time limit $TimeoutMinutes min)" -ForegroundColor Cyan
$started = Get-Date
$p = Start-Process -FilePath $exe -ArgumentList @('-c', '-o', "`"$xml`"") `
        -WorkingDirectory (Split-Path -Parent $exe) -PassThru
if (-not $p.WaitForExit($TimeoutMinutes * 60 * 1000)) {
    Stop-Process -Id $p.Id -Force
    $msg = "The tests did not finish within $TimeoutMinutes minutes, so the test program was stopped. " +
           "This is usually an error box waiting for someone to click OK. Run the test program on your own PC to see it."
    Write-Host $msg -ForegroundColor Red
    if ($onGitHub) { Write-Host "::error title=Tests timed out::$msg" }
    Write-Summary "### Unit tests: TIMED OUT`n`n$msg"
    exit 1
}
$seconds = [math]::Round(((Get-Date) - $started).TotalSeconds, 1)

if (-not (Test-Path $xml)) {
    $msg = "The test program ended (exit code $($p.ExitCode)) without writing $ResultFile. It probably stopped on an error at startup."
    Write-Host $msg -ForegroundColor Red
    if ($onGitHub) { Write-Host "::error title=No test results::$msg" }
    Write-Summary "### Unit tests: NO RESULTS`n`n$msg"
    exit 1
}

[xml]$doc = Get-Content $xml -Raw
$total = 0; $failed = 0; $errors = 0
foreach ($suite in $doc.SelectNodes('//testsuite')) {
    # Nested suites repeat their children's counts: count only the innermost ones.
    if ($suite.SelectNodes('testsuite').Count -gt 0) { continue }
    $total += [int]$suite.tests; $failed += [int]$suite.failures; $errors += [int]$suite.errors
}
if ($total -eq 0) { $total = @($doc.SelectNodes('//testcase')).Count }

$bad = @($doc.SelectNodes('//testcase[failure or error]') | ForEach-Object {
    $node = if ($_.failure) { $_.SelectSingleNode('failure') } else { $_.SelectSingleNode('error') }
    # The text holds the message plus DFUnit's "Should have been [x] but was [y]"; the attribute only the message.
    $why = ($node.InnerText.Trim() -replace '\s*\r?\n\s*', ' - ')
    if (-not $why) { $why = $node.GetAttribute('message') }
    [pscustomobject]@{ Name = "$($_.classname) / $($_.name)"; Why = $why }
})

$line = "$total tests, $failed failed, $errors with errors ($seconds s)."
if ($bad.Count -eq 0 -and $total -gt 0) {
    Write-Host "PASSED  $line" -ForegroundColor Green
    Write-Summary "### Unit tests: passed`n`n$line"
    exit 0
}

if ($total -eq 0) {
    Write-Host "FAILED  No tests were run - is every test procedure marked { Published=True }?" -ForegroundColor Red
    if ($onGitHub) { Write-Host "::error title=No tests::No tests were run." }
    Write-Summary "### Unit tests: no tests were run"
    exit 1
}

Write-Host "FAILED  $line" -ForegroundColor Red
$table = "### Unit tests: FAILED`n`n$line`n`n| Test | Why |`n|---|---|"
foreach ($b in $bad) {
    Write-Host "   $($b.Name) - $($b.Why)" -ForegroundColor Red
    if ($onGitHub) { Write-Host "::error title=Test failed: $($b.Name)::$($b.Why)" }
    $table += "`n| $($b.Name) | $(($b.Why -replace '\|', '\|') -replace '\r?\n', ' ') |"
}
Write-Summary $table
exit 1
