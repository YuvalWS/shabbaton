# Shabbaton · שבתון: automatic Shabbat watch face for Garmin

Shabbaton is a free, open-source Shabbat / Shabbos / Yom Tov mode for Garmin watches: zmanim, candle lighting, havdalah, the Hebrew date and daf yomi, calculated on the watch. Install it from the [Connect IQ Store](https://apps.garmin.com/apps/22261933-680c-4370-a044-731902c4f182).

It is a Garmin Connect IQ watch face for round 260/280 px MIP Garmin watches (fēnix 6 / 6 Pro / 6X, fēnix 7 / 7 Pro / 7X, Forerunner 255 / 955, Enduro, Enduro 3, Descent Mk2) that is the regular
[Crystal](https://github.com/warmsound/crystal-face) face during the week and
switches by itself to a clean Shabbat / Yom Tov face, showing:

- the date (Hebrew, civil or both) and a large clock (seconds optional)
- the next time that matters: סוף זמן קריאת שמע until it passes, then הבדלה, or, inside a
  multi-day block, the next candle lighting (after nightfall into Yom Tov, before sunset into Shabbat)
- דף יומי (short masechet name)
- הדלקת נרות on Fridays and erev Yom Tov

Labels are small icons by default (candles, a hand over the eyes for Shema, three stars for
havdalah, a book for the daf), or words in Hebrew or English.

Everything is computed on the watch (sun position, Hebrew calendar, daf yomi).
No phone or internet connection is needed for the Shabbat features.

> Status: early version, worn on a fēnix 6X Sapphire for one Shabbat so far; the other models are built and checked in the simulator only.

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

All settings are in the Connect IQ app (or Garmin Express). The Shabbat settings are in their own group, **Shabbat / Yom Tov face**, above the weekday group, **Weekday face (Crystal)**:

| Setting | Options (default first) |
|---|---|
| Shabbat/Yom Tov face | on / off |
| Always show the Shabbat face | off / on (for trying it out on a weekday) |
| Language | Hebrew / English |
| Labels | icons / text |
| Seconds on the Shabbat face | off / on |
| Date | Hebrew day and month \| civil day and month / Hebrew with year / Hebrew without year / civil with year / off |
| Daf yomi changes | at midnight / with the Hebrew date (at nightfall) |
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

## Using the Shabbat part with another watch face

The Shabbat code is self-contained in [source/kodesh/](source/kodesh/) and does not depend on Crystal.
To add it to another Connect IQ face:

1. Copy `source/kodesh/`, the Hebrew font (`resources/fonts/noto-sans-hebrew-24.*` and its entry in
   `fonts.xml`), and the `Kodesh*` entries from `properties.xml`, `settings.xml` and `strings.xml`.
2. At the top of your view's `onUpdate(dc)`:
   ```
   Kodesh.setPosition(lat, lon); // the watch's last known position, or null, null
   var now = Kodesh.nowSec();
   var mode = Kodesh.mode(now);
   if (mode == Kodesh.MODE_IN) { KodeshView.draw(dc, now); return; }
   if (mode == Kodesh.MODE_NONE) { KodeshView.freeFonts(); }
   // ...your normal face; on MODE_EREV you may call KodeshView.drawCandleLine(dc, x, y)
   ```
3. Call `Kodesh.invalidate()` from `onSettingsChanged()`, and optionally `KodeshView.drawSeconds(dc)`
   from `onPartialUpdate(dc)`.

In this repo those hooks are the only changes to Crystal's own files (`CrystalView.mc`, plus the
optional seed settings in `CrystalApp.mc` and a hidden move-bar option).

## Credits and license

Shabbaton is a fork of **[Crystal](https://github.com/warmsound/crystal-face)** by Vince Wong (warmsound)
and its contributors, who wrote the whole weekday face. Like Crystal, it is licensed under the GNU GPL v3
([LICENSE.txt](LICENSE.txt)). Crystal's original README is kept in [README-crystal.md](README-crystal.md).

Hebrew text uses [Noto Sans Hebrew](https://github.com/notofonts/hebrew) (SIL OFL 1.1).
The calendar and sun calculations follow *Calendrical Calculations* (Reingold & Dershowitz) and the
NOAA solar equations; results are checked against [Hebcal](https://www.hebcal.com/).

## Building

The build runs in Docker, so nothing besides Docker is installed on the host.

```powershell
docker build -t ciq-dev tools/docker
docker volume create ciq-sdk
# One-time, interactive: accept Garmin's SDK agreement, sign in, download SDK + device files
docker run --rm -it -v ciq-sdk:/root/.Garmin -v "${PWD}:/work" -w /work ciq-dev sh tools/docker/garmin-setup.sh
.\tools\ciq.ps1 build [device]     # default fenix6xpro; -> bin/Shabbaton.prg
.\tools\ciq.ps1 layout [device]    # unit + layout tests on a small build of the Shabbat code, ~20 s
.\tools\ciq.ps1 test-all          # the tests on every watch in manifest.xml, in parallel, ~40 s
.\tools\ciq.ps1 test [device]     # the same tests inside the whole face (slow: ~1 min per watch)
.\tools\ciq.ps1 export    # -> bin/Shabbaton.iq, the package for the Connect IQ Store
```

A developer signing key (`developer_key.der`) is generated on first build and is git-ignored.
Keep a backup of it: every store update must be signed with the same key.

### Layout rule

Every row of the Shabbat face must fit inside the round screen with its longest possible text.
`source/kodesh/KodeshLayoutTests.mc` enforces this, with the face's own fonts and drawing code:
every date of a leap year in every date format (all Hebrew and civil months), the widest daf of
every masechet, every label with the widest time ("12:59pm"), every greeting and the clock (with
seconds), in Hebrew and English, with icons and with text labels. A row that would not fit drops
to its short form or a smaller font (`KodeshView.drawDaf`, `drawDate`, `drawNext`, ...), and the
test fails if even that does not fit.

Run `.\tools\ciq.ps1 test-all` after any change to the layout, fonts, strings or the device list,
and before every store upload. It tests one watch of each distinct screen size and set of system
fonts (`tools/docker/device_groups.py`; `-Exact` tests every font file set) on a small build
(`tools/layout`), all in parallel. A new row, setting value or string must be added to these tests.

To install, copy `bin/Shabbaton.prg` to `GARMIN/APPS/` on the watch over USB.
