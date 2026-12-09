# Crystal Kodesh

A Garmin Connect IQ watch face for the **fēnix 6X** that is the regular
[Crystal](https://github.com/warmsound/crystal-face) face during the week and
switches by itself to a clean Shabbat / Yom Tov face, showing:

- Hebrew date
- סוף זמן קריאת שמע (GRA and/or MGA)
- צאת השבת / החג
- דף יומי
- הדלקת נרות on Fridays and erev Yom Tov

Everything is computed on the watch (sun position, Hebrew calendar, daf yomi).
No phone or internet connection is needed for the Shabbat features.

> Status: work in progress.

## Credits and license

This is a fork of **Crystal** by Vince Wong (warmsound) ([warmsound/crystal-face](https://github.com/warmsound/crystal-face)),
licensed under the GNU GPL v3. This fork is distributed under the same license; see [LICENSE.txt](LICENSE.txt).
Crystal's original README is kept in [README-crystal.md](README-crystal.md).

## Building

The build runs in Docker, so nothing besides Docker is installed on the host.

```powershell
docker build -t ciq-dev tools/docker
docker volume create ciq-sdk
# One-time, interactive: accept Garmin's SDK agreement, sign in, download SDK + fēnix 6X files
docker run --rm -it -v ciq-sdk:/root/.Garmin -v "${PWD}:/work" -w /work ciq-dev sh tools/docker/garmin-setup.sh
.\tools\ciq.ps1 build     # -> bin/CrystalKodesh.prg
.\tools\ciq.ps1 test      # unit tests in the headless simulator
```

A developer signing key (`developer_key.der`) is generated on first build and is git-ignored.

To install, copy `bin/CrystalKodesh.prg` to `GARMIN/APPS/` on the watch over USB.
