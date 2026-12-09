// Crystal Kodesh - unit tests (run with: .\tools\ciq.ps1 test).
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
	ok = KodeshText.visual("אבג").equals("גבא") && ok;
	logger.debug(KodeshText.gematria(787));
	return ok;
}
