# Local unit test runner: compile, run (optionally filtered), report, clean up.
# Usage: powershell -File tools\ci\run_tests_local.ps1 [-Filter vehicle,geoclimate] [-SkipBuild] [-FullMap] [-TimeoutSec 600]
# Slow, opt-in tests: -Filter screenshot
param(
	[string]$Filter = "",
	[switch]$SkipBuild,
	[switch]$FullMap,
	[int]$TimeoutSec = 600
)

$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Set-Location $root

$byond = "C:\Program Files (x86)\BYOND\bin"
$log = "data\logs\ci\tests.log"
$clean = "data\logs\ci\clean_run.lk"

$stale = Get-Process -Name dreamdaemon -ErrorAction SilentlyContinue
if ($stale) {
	Write-Host "dreamdaemon is already running (PID $($stale.Id -join ', ')); stop it first." -ForegroundColor Red
	exit 2
}

if (-not $SkipBuild) {
	& "$byond\dm.exe" -DCIBUILDING -DCITESTING hailmary.dme | Select-Object -Last 4
	if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Remove-Item $log, $clean, "data\logs\ci\runtime.log" -ErrorAction SilentlyContinue
$params = "log-directory=ci"
if ($Filter) { $params += "&unit_tests=$Filter" }
# A tiny one-level map boots far faster than Pahrump; -FullMap matches what CI loads.
if (-not $FullMap) { $params += "&test_map=unit_test" }

$proc = Start-Process "$byond\dreamdaemon.exe" -ArgumentList "hailmary.dmb", "-close", "-trusted", "-verbose", "-params", "`"$params`"" -WindowStyle Hidden -PassThru
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
	# The run is over once the daemon exits on its own or the clean-run marker appears.
	while (-not $proc.HasExited -and -not (Test-Path $clean) -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
		Start-Sleep -Seconds 2
	}
	Start-Sleep -Seconds 1
}
finally {
	if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force }
}

if (Test-Path $log) {
	Get-Content $log | Where-Object { $_ -match "(PASS|FAIL):|REASON" }
}
else {
	Write-Host "No tests.log produced." -ForegroundColor Red
}
Write-Host ("Elapsed: {0:N0}s" -f $sw.Elapsed.TotalSeconds)

git clean -fq code/modules/unit_tests/screenshots
if (Test-Path $clean) { Write-Host "CLEAN RUN" -ForegroundColor Green; exit 0 }
Write-Host "NOT CLEAN" -ForegroundColor Yellow
exit 1
