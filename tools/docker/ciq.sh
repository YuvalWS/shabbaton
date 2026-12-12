#!/bin/sh
# Runs inside the ciq-dev container. Usage: sh tools/docker/ciq.sh build|test [device]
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
case "$1" in
  build) monkeyc -f /work/monkey.jungle -d "$DEV" -o /work/bin/AutoShabbat.prg -y "$KEY" -w -r ;;
  personal) monkeyc -f "/work/monkey.jungle;/work/tools/personal.jungle" -d "$DEV" -o /work/bin/AutoShabbat.prg -y "$KEY" -w -r ;;
  test)  monkeyc -f /work/monkey.jungle -d "$DEV" -o /work/bin/AutoShabbatTest.prg -y "$KEY" -t
         Xvfb :1 -screen 0 1024x768x24 >/dev/null 2>&1 & export DISPLAY=:1; sleep 1
         simulator >/dev/null 2>&1 & sleep 6
         monkeydo /work/bin/AutoShabbatTest.prg "$DEV" -t ;;
  *) echo "usage: build|personal|test [device]"; exit 2 ;;
esac
