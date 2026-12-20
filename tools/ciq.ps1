# Windows wrapper: runs tools/docker/ciq.sh in the ciq-dev container.
# Usage: .\tools\ciq.ps1 build | personal | export | test [device] | layout [device] | test-all
#   test      all unit + layout tests on the whole face (slow: ~1 min)
#   layout    the same tests on the small layout project (tools/layout), a few seconds
#   test-all  the layout project on every watch in manifest.xml, one per distinct screen size and set of
#             system fonts (tools/docker/device_groups.py), all in parallel, ~30 s. Run before every store
#             upload. The unit tests run in one more container. -Exact tests every distinct font file set (slower).
param([string]$Cmd = "build", [string]$Device = "fenix6xpro", [switch]$Exact)
$root = Split-Path -Parent $PSScriptRoot
if ($Cmd -eq "test-all") {
	$sw = [Diagnostics.Stopwatch]::StartNew()
	$devices = Select-String -Path "$root\manifest.xml" -Pattern '<iq:product id="([^"]+)"' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value }
	# Watches with the same screen size and the same system font files lay out identically: test one of each.
	$ordered = @("fenix6xpro") + @($devices | Where-Object { $_ -ne "fenix6xpro" })
	Write-Host ("setup {0:N0} s" -f $sw.Elapsed.TotalSeconds)
	$groupLines = & docker run --rm -v ciq-sdk:/root/.Garmin -v "${root}:/work" -w /work ciq-dev python3 tools/docker/device_groups.py $(if ($Exact) { "--exact" }) @ordered
	$groups = @($groupLines | ForEach-Object { ,($_ -split " ") })
	Write-Host ("grouping done at {0:N0} s" -f $sw.Elapsed.TotalSeconds)
	$reps = @($groups | ForEach-Object { $_[0] })
	# One docker process per watch, started at once (Start-Job would start them one by one, ~3 s each).
	# The unit tests (calendar, zmanim, switching) do not depend on the watch: one more container, on fenix6xpro.
	$jobsToRun = @($reps | ForEach-Object { @{ Device = $_; Mode = "layout"; Label = $_ } }) + @(@{ Device = "fenix6xpro"; Mode = "unit"; Label = "(unit tests)" })
	$procs = foreach ($j in $jobsToRun) {
		$d = $j.Device; $mode = $j.Mode
		$psi = New-Object Diagnostics.ProcessStartInfo
		$psi.FileName = "docker"
		$psi.Arguments = "run --rm -e TZ=Asia/Jerusalem -v ciq-sdk:/root/.Garmin -v `"${root}:/work`" -w /work ciq-dev sh tools/docker/ciq.sh layout $d $mode"
		$psi.RedirectStandardOutput = $true
		$psi.RedirectStandardError = $true
		$psi.UseShellExecute = $false
		$p = [Diagnostics.Process]::Start($psi)
		[pscustomobject]@{ Device = $j.Label; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync(); Start = $sw.Elapsed.TotalSeconds }
	}
	$results = foreach ($x in $procs) {
		$x.Process.WaitForExit()
		$out = ($x.Out.Result + "`n" + $x.Err.Result) -split "`r?`n"
		[pscustomobject]@{
			Device = $x.Device
			Seconds = [int]($sw.Elapsed.TotalSeconds - $x.Start)
			Passed = [bool]($out | Select-String -Pattern "^PASSED" -Quiet)
			Detail = @($out | Select-String -Pattern "TOO WIDE|^FAILED|ERROR|rror:" | ForEach-Object { $_.Line })
		}
	}
	foreach ($r in ($results | Sort-Object Device)) {
		$same = if ($r.Device -like "(*") { "" } else { ($groups | Where-Object { $_[0] -eq $r.Device })[1..99] -join ", " }
		Write-Host ("{0,-18} {1,3}s {2}{3}" -f $r.Device, $r.Seconds, $(if ($r.Passed) { "PASSED" } else { "FAILED" }), $(if ($same) { "  (same screen and fonts: $same)" } else { "" }))
		$r.Detail | ForEach-Object { Write-Host "    $_" }
	}
	$bad = @($results | Where-Object { -not $_.Passed })
	Write-Host ("{0:N0} s" -f $sw.Elapsed.TotalSeconds)
	if ($bad.Count -gt 0) { Write-Host "FAILED on: $(($bad | ForEach-Object { $_.Device }) -join ', ')"; exit 1 }
	Write-Host "ALL $($devices.Count) DEVICES PASSED ($($reps.Count) distinct screen/font sets tested)"
	exit 0
}
docker run --rm -e TZ=Asia/Jerusalem -v ciq-sdk:/root/.Garmin -v "${root}:/work" -w /work ciq-dev sh tools/docker/ciq.sh $Cmd $Device
