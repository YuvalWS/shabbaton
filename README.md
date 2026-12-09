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

> Status: early version, tested in the simulator only.

| Erev Shabbat (Crystal + candle lighting) | Shabbat (Hebrew) | Shabbat (English, GRA + MGA) | Rosh Hashana |
|---|---|---|---|
| ![](docs/erev.png) | ![](docs/shabbat-he.png) | ![](docs/shabbat-en.png) | ![](docs/rosh-hashana.png) |

*(Simulator screenshots. The weekday part shows the simulator's real clock.)*

## How it switches

- **Weekdays:** regular Crystal, with all its settings.
- **Erev Shabbat / erev Yom Tov:** Crystal, with the candle-lighting time in place of the move bar.
- **From candle lighting until the exit time:** the Shabbat face. Back-to-back days (Yom Tov next to
  Shabbat, two-day Rosh Hashana, diaspora second days) are treated as one block, and the exit time shown
  is the end of the whole block.
- It is one watch face, so no app or button press is needed. On the Shabbat face the screen updates once a minute.

## Settings

All settings are in the Connect IQ app (or Garmin Express), at the top of the list:

| Setting | Options (default first) |
|---|---|
| Shabbat/Yom Tov face | on / off |
| Language | Hebrew / English |
| Location | watch's last known position with the city as fallback / city only |
| City | Jerusalem, Tel Aviv, Haifa, Beer Sheva, Petah Tikva, Netanya, Ashdod, Modiin, Rishon LeZion, Eilat, custom lat/lon |
| Candle lighting | city default (Jerusalem 40, Haifa 30, others 20 min) or N minutes before sunset |
| Sof zman kriat shema | GRA / Magen Avraham (72 min) / both |
| Exit (havdalah) | tzeit 8.5° / 7.083° / N minutes after sunset / Rabbeinu Tam 72 min |
| Diaspora | off (1-day Yom Tov) / on (2-day) |
| Candle-lighting line on erev | on / off |

Times are rounded to the safe side: candle lighting and sof zman shema are rounded down,
the exit time is rounded up. In tests they match Hebcal to within a minute.

The location setting uses the position the watch already has (from activities or weather);
the face never turns GPS on by itself. After travel, check that the location is fresh or pick a city.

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
