# Windows wrapper: runs tools/docker/ciq.sh in the ciq-dev container.
# Usage: .\tools\ciq.ps1 build | personal | export | test
param([string]$Cmd = "build", [string]$Device = "fenix6xpro")
$root = Split-Path -Parent $PSScriptRoot
docker run --rm -e TZ=Asia/Jerusalem -v ciq-sdk:/root/.Garmin -v "${root}:/work" -w /work ciq-dev sh tools/docker/ciq.sh $Cmd $Device
