# Windows wrapper: runs tools/docker/ciq.sh in the ciq-dev container.
# Usage: .\tools\ciq.ps1 build | personal | export | test [device] | test-all
#   test-all runs the unit and layout tests on every watch in manifest.xml (run it before a store upload).
param([string]$Cmd = "build", [string]$Device = "fenix6xpro")
$root = Split-Path -Parent $PSScriptRoot
if ($Cmd -eq "test-all") {
	$devices = Select-String -Path "$root\manifest.xml" -Pattern '<iq:product id="([^"]+)"' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value }
	$failed = @()
	foreach ($d in $devices) {
		Write-Host "=== $d ==="
		$out = & docker run --rm -e TZ=Asia/Jerusalem -v ciq-sdk:/root/.Garmin -v "${root}:/work" -w /work ciq-dev sh tools/docker/ciq.sh test $d 2>&1
		$out | Select-String -Pattern "TOO WIDE|^PASSED|^FAILED|ERROR" | ForEach-Object { Write-Host $_.Line }
		if (-not ($out | Select-String -Pattern "^PASSED" -Quiet)) { $failed += $d }
	}
	if ($failed.Count -gt 0) { Write-Host "FAILED on: $($failed -join ', ')"; exit 1 }
	Write-Host "ALL $($devices.Count) DEVICES PASSED"
	exit 0
}
docker run --rm -e TZ=Asia/Jerusalem -v ciq-sdk:/root/.Garmin -v "${root}:/work" -w /work ciq-dev sh tools/docker/ciq.sh $Cmd $Device
