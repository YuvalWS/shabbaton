#!/bin/sh
# One-time, interactive: accept Garmin's SDK agreement, sign in, and download the
# SDK + fenix6xpro device files into the ciq-sdk volume. Run it yourself:
#   docker run --rm -it -v ciq-sdk:/root/.Garmin -v "${PWD}:/work" ciq-dev sh tools/docker/garmin-setup.sh
set -e
M=connect-iq-sdk-manager

echo "=== Garmin Connect IQ SDK agreement (space = next page) ==="
$M agreement view | more
printf "Accept the agreement? [y/N] "; read ans
[ "$ans" = "y" ] || { echo "Not accepted; stopping."; exit 1; }
$M agreement accept

printf "Garmin account email: "; read GARMIN_USERNAME
stty -echo; printf "Garmin password (not shown): "; read GARMIN_PASSWORD; stty echo; echo
export GARMIN_USERNAME GARMIN_PASSWORD
$M login
unset GARMIN_PASSWORD

$M sdk set ">=8.0.0"
$M device download -d fenix6xpro --include-fonts
echo "Done. SDK at: $($M sdk current-path)"
