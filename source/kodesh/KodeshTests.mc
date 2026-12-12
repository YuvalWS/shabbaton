// Auto-Shabbat - unit tests (run with: .\tools\ciq.ps1 test).
// Expected values come from Hebcal (hebcal.com), Jerusalem 31.778N 35.2354E.

import Toybox.Lang;
using Toybox.Test;

(:debug)
function kodeshExpectNear(logger as Test.Logger, name as String, actual as Number?, expected as Number, tolerance as Number) as Boolean {
	if (actual == null) {
		logger.debug(name + ": got null");
		return false;
	}
	var diff = actual - expected;
	logger.debug(name + ": diff " + diff + "s");
	return diff <= tolerance && diff >= -tolerance;
}

(:debug)
function kodeshExpectHebDate(logger as Test.Logger, fixed as Number, y as Number, m as Number, d as Number) as Boolean {
	var h = HebCal.fromFixed(fixed);
	logger.debug(fixed + " -> " + h);
	return h[0] == y && h[1] == m && h[2] == d;
}

(:test)
function kodeshHebrewDates(logger as Test.Logger) as Boolean {
	var ok = true;
	ok = kodeshExpectHebDate(logger, 739959, 5787, HebCal.KISLEV, 29) && ok; // 2026-12-09
	ok = kodeshExpectHebDate(logger, 740050, 5787, HebCal.ADAR2, 1) && ok;   // 2027-03-10
	ok = kodeshExpectHebDate(logger, 740092, 5787, HebCal.NISAN, 14) && ok;  // 2027-04-21
	ok = kodeshExpectHebDate(logger, 738960, 5784, HebCal.ADAR2, 5) && ok;   // 2024-03-15
	ok = kodeshExpectHebDate(logger, 740256, 5788, HebCal.TISHREI, 1) && ok; // 2027-10-02
	ok = (HebCal.fixedFromGregorian(2026, 12, 9) == 739959) && ok;
	ok = (HebCal.dayOfWeek(739959) == 3) && ok; // Wednesday
	return ok;
}

(:test)
function kodeshYomTovDays(logger as Test.Logger) as Boolean {
	var ok = true;
	// Rosh Hashana 5788: Sat 2 Oct + Sun 3 Oct 2027.
	ok = !HebCal.isKodesh(740255, false) && ok;
	ok = HebCal.isKodesh(740256, false) && ok;
	ok = (HebCal.kodeshCode(740257, false) == 1) && ok;
	ok = !HebCal.isKodesh(740258, false) && ok;
	// Pesach 5787: Thu 22 Apr 2027. Israel: Fri 23 is chol hamoed; diaspora: Yom Tov.
	ok = (HebCal.kodeshCode(740093, false) == 5) && ok;
	ok = !HebCal.isKodesh(740094, false) && ok;
	ok = HebCal.isKodesh(740094, true) && ok;
	ok = (HebCal.kodeshCode(740095, false) == 8) && ok; // Shabbat chol hamoed
	return ok;
}

(:test)
function kodeshZmanimJerusalem(logger as Test.Logger) as Boolean {
	var lat = 31.778;
	var lon = 35.2354;
	var d = 739962; // Sat 2026-12-12
	var ok = true;
	ok = kodeshExpectNear(logger, "sunrise", Zmanim.sunrise(d, lat, lon), 1797049740, 60) && ok;
	ok = kodeshExpectNear(logger, "sunset", Zmanim.sunset(d, lat, lon), 1797086160, 60) && ok;
	ok = kodeshExpectNear(logger, "shema GRA", Zmanim.sofZmanShema(d, lat, lon, false), 1797058860, 60) && ok;
	ok = kodeshExpectNear(logger, "shema MGA", Zmanim.sofZmanShema(d, lat, lon, true), 1797056700, 60) && ok;
	ok = kodeshExpectNear(logger, "tzeit 8.5", Zmanim.exitTime(d, lat, lon, Zmanim.EXIT_8_5_DEG, 0), 1797088560, 60) && ok;
	ok = kodeshExpectNear(logger, "tzeit 7.083", Zmanim.exitTime(d, lat, lon, Zmanim.EXIT_7_083_DEG, 0), 1797088080, 60) && ok;
	ok = kodeshExpectNear(logger, "candles -40", Zmanim.sunset(d - 1, lat, lon) - 40 * 60, 1796997300, 60) && ok;
	return ok;
}

(:test)
function kodeshDafYomi(logger as Test.Logger) as Boolean {
	var a = DafYomi.forFixed(739959); // 2026-12-09: Arachin 22
	var b = DafYomi.forFixed(740133); // 2027-06-01: Niddah 67
	var c = DafYomi.forFixed(737429); // 2020-01-05: Berachot 2
	logger.debug("daf " + a + " " + b + " " + c);
	return a[0] == 32 && a[1] == 22 && b[0] == 39 && b[1] == 67 && c[0] == 0 && c[1] == 2;
}

(:test)
function kodeshGematria(logger as Test.Logger) as Boolean {
	var ok = KodeshText.gematria(15).equals("ט״ו");
	ok = KodeshText.gematria(787).equals("תשפ״ז") && ok;
	ok = KodeshText.gematria(1).equals("א׳") && ok;
	ok = KodeshText.gematria(22).equals("כ״ב") && ok;
	ok = KodeshText.daf([32, 22], true).equals("ער׳ כ״ב") && ok;
	ok = KodeshText.daf([20, 5], true).equals("ב״ק ה׳") && ok;
	logger.debug(KodeshText.gematria(787));
	return ok;
}

// --- Switching scenarios: which face shows, and which single time, at a given moment. ---
// Needs the device clock in Israel time (tools/ciq.ps1 passes TZ=Asia/Jerusalem) and the
// default settings (Jerusalem, Israel, 8.5 degrees). The last known GPS position is ignored.

(:debug)
function kodeshExpectScene(logger as Test.Logger, name as String, now as Number, mode as Number, next as Number?) as Boolean {
	gLocationLat = null;
	gLocationLng = null;
	Kodesh.invalidate();
	var m = Kodesh.mode(now);
	var n = (m == Kodesh.MODE_IN) ? Kodesh.upcoming(now)[0] : null;
	logger.debug(name + ": mode " + m + " next " + n);
	return m == mode && n == next;
}

(:test)
function kodeshScenesShabbat(logger as Test.Logger) as Boolean {
	var ok = true;
	ok = kodeshExpectScene(logger, "Wed noon", 1796810400, Kodesh.MODE_NONE, null) && ok;
	ok = kodeshExpectScene(logger, "Fri noon", 1796983200, Kodesh.MODE_EREV, null) && ok;
	ok = kodeshExpectScene(logger, "Fri 17:00", 1797001200, Kodesh.MODE_IN, Kodesh.NEXT_SHEMA) && ok;
	ok = kodeshExpectScene(logger, "Sat 08:00", 1797055200, Kodesh.MODE_IN, Kodesh.NEXT_SHEMA) && ok;
	ok = kodeshExpectScene(logger, "Sat noon", 1797069600, Kodesh.MODE_IN, Kodesh.NEXT_HAVDALAH) && ok;
	ok = kodeshExpectScene(logger, "Sat 18:00", 1797091200, Kodesh.MODE_NONE, null) && ok;
	// Edges: one minute either side of candle lighting (15:56) and havdalah (17:16 rounded up).
	Kodesh.invalidate();
	Kodesh.mode(1796983200);
	var candles = Kodesh.candleToday();
	ok = (candles != null) && ok;
	if (candles != null) {
		ok = kodeshExpectScene(logger, "candles -1m", candles - 60, Kodesh.MODE_EREV, null) && ok;
		ok = kodeshExpectScene(logger, "candles +1m", candles + 1, Kodesh.MODE_IN, Kodesh.NEXT_SHEMA) && ok;
	}
	var exit = Zmanim.exitTime(739962, 31.778, 35.2354, Zmanim.EXIT_8_5_DEG, 0);
	ok = kodeshExpectScene(logger, "havdalah -1m", exit - 60, Kodesh.MODE_IN, Kodesh.NEXT_HAVDALAH) && ok;
	ok = kodeshExpectScene(logger, "havdalah +1m", exit + 60, Kodesh.MODE_NONE, null) && ok;
	return ok;
}

(:test)
function kodeshScenesRoshHashana(logger as Test.Logger) as Boolean {
	// Rosh Hashana 5787: Sat 12 + Sun 13 Sep 2026, one two-day block.
	var ok = true;
	ok = kodeshExpectScene(logger, "erev RH", 1789117200, Kodesh.MODE_EREV, null) && ok;
	ok = kodeshExpectScene(logger, "RH1 noon", 1789203600, Kodesh.MODE_IN, Kodesh.NEXT_CANDLES) && ok;
	ok = kodeshExpectScene(logger, "RH1 21:00", 1789236000, Kodesh.MODE_IN, Kodesh.NEXT_SHEMA) && ok;
	ok = kodeshExpectScene(logger, "RH2 14:00", 1789297200, Kodesh.MODE_IN, Kodesh.NEXT_HAVDALAH) && ok;
	ok = kodeshExpectScene(logger, "after RH", 1789376400, Kodesh.MODE_NONE, null) && ok;
	return ok;
}

(:test)
function kodeshScenesYomTovIntoShabbat(logger as Test.Logger) as Boolean {
	// Rosh Hashana 5789: Thu 21 + Fri 22 Sep 2028, then Shabbat: one three-day block.
	var lat = 31.778;
	var lon = 35.2354;
	var ok = true;
	// Thursday afternoon: next is candle lighting for night 2, at nightfall (Yom Tov into Yom Tov).
	ok = kodeshExpectScene(logger, "RH1 noon", 1853139600, Kodesh.MODE_IN, Kodesh.NEXT_CANDLES) && ok;
	var t = Kodesh.upcoming(1853139600)[1];
	ok = kodeshExpectNear(logger, "night-2 candles = tzeit", t, Zmanim.exitTime(740611, lat, lon, Zmanim.EXIT_8_5_DEG, 0), 1) && ok;
	// Friday afternoon: next is Shabbat candle lighting, before sunset (Yom Tov into Shabbat).
	ok = kodeshExpectScene(logger, "RH2 noon", 1853226000, Kodesh.MODE_IN, Kodesh.NEXT_CANDLES) && ok;
	t = Kodesh.upcoming(1853226000)[1];
	ok = kodeshExpectNear(logger, "Shabbat candles = sunset - 40", t, Zmanim.sunset(740612, lat, lon) - 40 * 60, 1) && ok;
	ok = kodeshExpectScene(logger, "Shabbat noon", 1853312400, Kodesh.MODE_IN, Kodesh.NEXT_HAVDALAH) && ok;
	return ok;
}

(:test)
function kodeshDafChangesAtMidnight(logger as Test.Logger) as Boolean {
	// Friday 11 Dec 2026, 17:00: Shabbat has started, but the daf (default) is still Friday's.
	gLocationLat = null;
	gLocationLng = null;
	Kodesh.invalidate();
	var now = 1797001200;
	Kodesh.mode(now);
	var shown = Kodesh.display(now)[2];
	var friday = KodeshText.daf(DafYomi.forFixed(739961), Kodesh.isHebrew());
	logger.debug("daf shown " + shown + ", Friday's " + friday);
	return shown.equals(friday);
}
