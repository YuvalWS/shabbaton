# Auto-Shabbat

A Garmin Connect IQ watch face for the **fēnix 6X** that is the regular
[Crystal](https://github.com/warmsound/crystal-face) face during the week and
switches by itself to a clean Shabbat / Yom Tov face, showing:

- Hebrew date and a large clock (seconds optional)
- the next time that matters: סוף זמן קריאת שמע until it passes, then הבדלה, or, inside a
  multi-day block, the next candle lighting (after nightfall into Yom Tov, before sunset into Shabbat)
- דף יומי (short masechet name)
- הדלקת נרות on Fridays and erev Yom Tov

Labels are small icons by default (candles, a hand over the eyes for Shema, three stars for
havdalah, a book for the daf), or words in Hebrew or English.

Everything is computed on the watch (sun position, Hebrew calendar, daf yomi).
No phone or internet connection is needed for the Shabbat features.

> Status: early version, tested in the simulator only.

| Erev Shabbat (Crystal + candle lighting) | Friday night: next is Shema | Shabbat day: next is havdalah, with seconds | Rosh Hashana, English text labels |
|---|---|---|---|
| ![](docs/erev.png) | ![](docs/shabbat-he.png) | ![](docs/shabbat-havdalah.png) | ![](docs/rosh-hashana.png) |

*(Simulator screenshots. The weekday part shows the simulator's real clock.)*

## How it switches

- **Weekdays:** regular Crystal, with all its settings.
- **Erev Shabbat / erev Yom Tov:** Crystal, with the candle-lighting time in place of the move bar.
- **From candle lighting until the exit time:** the Shabbat face. Back-to-back days (Yom Tov next to
  Shabbat, two-day Rosh Hashana, diaspora second days) are treated as one block, and the exit time shown
  is the end of the whole block.
- It is one watch face, so no app or button press is needed. On the Shabbat face the screen updates once a minute (once a second only for the optional seconds).

## Settings

All settings are in the Connect IQ app (or Garmin Express), at the top of the list:

| Setting | Options (default first) |
|---|---|
| Shabbat/Yom Tov face | on / off |
| Language | Hebrew / English |
| Labels | icons / text |
| Seconds on the Shabbat face | off / on |
| Hebrew date on the Shabbat face | on / off |
| Daf yomi changes | at midnight / with the Hebrew date (at nightfall) |
| Always show the Shabbat face | off / on (for trying it out on a weekday) |
| Location | watch's last known position with the city as fallback / city only |
| City | Jerusalem, Tel Aviv, Haifa, Beer Sheva, Petah Tikva, Netanya, Ashdod, Modiin, Rishon LeZion, Eilat, custom lat/lon |
| Candle lighting | city default (Jerusalem 40, Haifa 30, others 20 min) or N minutes before sunset |
| Sof zman kriat shema | GRA / Magen Avraham (72 min) |
| Exit (havdalah) | tzeit 8.5° / 7.083° / N minutes after sunset / Rabbeinu Tam 72 min |
| Diaspora | off (1-day Yom Tov) / on (2-day) |
| Candle-lighting line on erev | on / off |

Times are rounded to the safe side: candle lighting and sof zman shema are rounded down,
the exit time is rounded up. In tests they match Hebcal to within a minute.

The location setting uses the position the watch already has (from activities or weather);
the face never turns GPS on by itself. After travel, check that the location is fresh or pick a city.

## Credits and license

Auto-Shabbat is a fork of **[Crystal](https://github.com/warmsound/crystal-face)** by Vince Wong (warmsound)
and its contributors. The whole weekday face (layout, themes, data fields, goal meters, settings) is
Crystal's work; this fork adds the Shabbat / Yom Tov mode on top of it. Crystal is licensed under the
GNU GPL v3, and this fork is distributed under the same license; see [LICENSE.txt](LICENSE.txt).
Crystal's original README, with its changelog and credits, is kept in [README-crystal.md](README-crystal.md).
If you like the weekday face, consider supporting Crystal's author (link in that README).

Other work this project relies on:

| What | Used for | License |
|---|---|---|
| [Noto Sans Hebrew](https://github.com/notofonts/hebrew), Google | Hebrew text on the Shabbat face (bitmap subset) | SIL OFL 1.1, see [resources/fonts/NOTO-SANS-HEBREW-LICENSE.txt](resources/fonts/NOTO-SANS-HEBREW-LICENSE.txt) |
| *Calendrical Calculations*, Edward M. Reingold and Nachum Dershowitz | Hebrew calendar algorithms (re-implemented, no code copied) | book |
| [NOAA Solar Calculator](https://gml.noaa.gov/grad/solcalc/) equations (after Jean Meeus, *Astronomical Algorithms*) | sunrise, sunset and depression-angle times (re-implemented) | US government, public domain |
| [Hebcal](https://www.hebcal.com/) | daf yomi numbering scheme and the reference values in the unit tests (no code copied) | reference only |
| Fonts that came with Crystal: [Titillium Web](https://fonts.google.com/specimen/Titillium+Web), [Weather Icons](https://erikflowers.github.io/weather-icons/), Noto Sans CJK / Noto Sans, Nanum Gothic | weekday face (time, date, data fields, weather) | SIL OFL 1.1 (as published by their authors) |
| [connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli), Johan Lindell | downloading the Garmin SDK in the build container (not shipped) | build tool |
| Garmin Connect IQ SDK | building and simulating (not shipped) | Garmin SDK license |

The icons on the Shabbat face (candles, hand over the eyes, three stars, book) are drawn by
[tools/fonts/make_hebrew_font.py](tools/fonts/make_hebrew_font.py) for this project.

## Building

The build runs in Docker, so nothing besides Docker is installed on the host.

```powershell
docker build -t ciq-dev tools/docker
docker volume create ciq-sdk
# One-time, interactive: accept Garmin's SDK agreement, sign in, download SDK + fēnix 6X files
docker run --rm -it -v ciq-sdk:/root/.Garmin -v "${PWD}:/work" -w /work ciq-dev sh tools/docker/garmin-setup.sh
.\tools\ciq.ps1 build     # -> bin/AutoShabbat.prg
.\tools\ciq.ps1 test      # unit tests in the headless simulator
```

A developer signing key (`developer_key.der`) is generated on first build and is git-ignored.

To install, copy `bin/AutoShabbat.prg` to `GARMIN/APPS/` on the watch over USB.
