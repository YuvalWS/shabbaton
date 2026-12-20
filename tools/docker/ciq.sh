#!/bin/sh
# Runs inside the ciq-dev container. Usage: sh tools/docker/ciq.sh build|personal|export|test [device]
set -e
DEV=${2:-fenix6xpro}
SDK=$(connect-iq-sdk-manager sdk current-path 2>/dev/null)
export PATH="$SDK/bin:$PATH"
KEY=/work/developer_key.der
if [ ! -f "$KEY" ]; then
  openssl genrsa -out /tmp/k.pem 4096 2>/dev/null
  openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/k.pem -out "$KEY" -nocrypt
  rm /tmp/k.pem
fi
mkdir -p /work/bin
# Short JVM runs (the test builds) need far less CPU with the light JIT and the serial GC: 6 s instead of 33 CPU-seconds.
fast_jvm() { export JAVA_TOOL_OPTIONS="-XX:TieredStopAtLevel=1 -XX:+UseSerialGC"; }

# Start the headless simulator in the background (boot_sim), then wait until it accepts connections
# (wait_sim; port 1234 is 0x04D2). Booting it while the program compiles saves its start-up time.
boot_sim() {
  Xvfb :1 -screen 0 1024x768x24 >/dev/null 2>&1 &
  export DISPLAY=:1
  until xdpyinfo -display :1 >/dev/null 2>&1; do sleep 0.1; done
  simulator >/dev/null 2>&1 &
}
wait_sim() {
  until awk 'NR>1 && $4=="0A" && $2 ~ /:04D2$/ {f=1} END{exit !f}' /proc/net/tcp; do sleep 0.1; done
  sleep 1
}
start_sim() { boot_sim; wait_sim; }

case "$1" in
  build) monkeyc -f /work/monkey.jungle -d "$DEV" -o /work/bin/Shabbaton.prg -y "$KEY" -w -r ;;
  personal) monkeyc -f "/work/monkey.jungle;/work/tools/personal.jungle" -d "$DEV" -o /work/bin/Shabbaton.prg -y "$KEY" -w -r ;;
  export) monkeyc -f /work/monkey.jungle -o /work/bin/Shabbaton.iq -y "$KEY" -e -w -r ;;  # store upload package
  test)  fast_jvm
         monkeyc -f /work/monkey.jungle -d "$DEV" -o /work/bin/ShabbatonTest.prg -y "$KEY" -t
         start_sim
         monkeydo /work/bin/ShabbatonTest.prg "$DEV" -t ;;
  # Fast tests (tools/layout): the Shabbat code only. $3 = layout (default: the layout tests),
  # unit (the calendar, zmanim and switching tests; they do not depend on the watch) or all.
  # Works on a local copy: the Windows bind mount is slow, and slower still with many containers at once.
  layout) fast_jvm
         boot_sim
         W=/tmp/w; mkdir -p $W/tools $W/bin/layout
         cp -r /work/source /work/resources /work/manifest.xml $W/
         cp -r /work/tools/layout $W/tools/
         cp /work/resources/settings/properties.xml $W/tools/layout/resources/
         sed 's/entry="CrystalApp"/entry="LayoutApp"/' $W/manifest.xml > $W/bin/layout/manifest.xml
         monkeyc -f $W/tools/layout/layout.jungle -d "$DEV" -o $W/bin/layout/layout.prg -y "$KEY" -t -w
         # Test names: the functions that follow a (:test) annotation.
         names() { grep -A1 '^(:test)' "$1" | sed -n 's/^function \([A-Za-z0-9_]*\).*/\1/p'; }
         case "$3" in
           unit) T=$(names $W/source/kodesh/KodeshTests.mc) ;;
           all) T="" ;;
           *) T=$(names $W/source/kodesh/KodeshLayoutTests.mc) ;;
         esac
         wait_sim
         monkeydo $W/bin/layout/layout.prg "$DEV" -t $T ;;
  *) echo "usage: build|personal|export|test|layout [device] [all]"; exit 2 ;;
esac
