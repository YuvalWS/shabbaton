#!/bin/sh
# Runs inside ciq-dev. Renders the face at a fake time and saves a screenshot.
# Usage: sh tools/docker/shot.sh <unix-seconds> <out-name> [Key=value ...]
#   e.g. sh tools/docker/shot.sh 1797001200 friday KodeshLanguage=1
set -e
NOW=$1; OUT=$2; shift 2
SDK=$(connect-iq-sdk-manager sdk current-path 2>/dev/null); export PATH="$SDK/bin:$PATH"
mkdir -p /work/tools/debug-source /work/screenshots /work/bin
{
  echo 'import Toybox.Lang;'
  echo 'var kodeshDebugStart = Toybox.Time.now().value();'
  echo "function kodeshDebugNow() as Number { return $NOW + (Toybox.Time.now().value() - kodeshDebugStart); }"
  echo 'function kodeshDebugMem() as Void { var s = Toybox.System.getSystemStats(); Toybox.System.println("mem " + s.usedMemory + "/" + s.totalMemory); }'
  echo 'function kodeshDebugProp(key as String) {'
  for kv in "$@"; do k=${kv%%=*}; v=${kv#*=}; echo "  if (key.equals(\"$k\")) { return $v; }"; done
  echo '  return null;'
  echo '}'
} > /work/tools/debug-source/DebugNow.mc
monkeyc -f "/work/monkey.jungle;/work/tools/debug.jungle${EXTRA_JUNGLE:+;$EXTRA_JUNGLE}" -d ${DEV:-fenix6xpro} -o /work/bin/Debug.prg -y /work/developer_key.der -w 2>&1 | grep -v "WARNING" || true
export LIBGL_ALWAYS_SOFTWARE=1 WEBKIT_DISABLE_COMPOSITING_MODE=1 WEBKIT_DISABLE_DMABUF_RENDERER=1 GDK_BACKEND=x11
Xvfb :1 -screen 0 1280x1024x24 >/dev/null 2>&1 & export DISPLAY=:1; sleep 1
simulator >/tmp/sim.log 2>&1 & sleep 10
monkeydo /work/bin/Debug.prg ${DEV:-fenix6xpro} >/tmp/run.log 2>&1 & sleep 15
import -window root /tmp/full.png && convert /tmp/full.png -crop 397x545+0+28 +repage /work/screenshots/$OUT.png; cp /tmp/full.png /work/screenshots/full-$OUT.png
echo RUN; cat /tmp/run.log; echo SIM; tail -20 /tmp/sim.log
