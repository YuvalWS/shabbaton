// Crystal Kodesh - Hebrew calendar arithmetic.
// Algorithms follow Dershowitz & Reingold, "Calendrical Calculations".
// Dates are R.D. fixed day numbers (1 = Monday, 1 Jan 0001 Gregorian).
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

import Toybox.Lang;

module HebCal {

	// Hebrew months, D&R numbering.
	enum {
		NISAN = 1, IYYAR, SIVAN, TAMMUZ, AV, ELUL,
		TISHREI, CHESHVAN, KISLEV, TEVET, SHEVAT, ADAR, ADAR2
	}

	const EPOCH = -1373427; // R.D. of 1 Tishrei AM 1.
	const UNIX_EPOCH_RD = 719163; // R.D. of 1 Jan 1970.

	function isGregorianLeap(y as Number) as Boolean {
		return (y % 4 == 0) && ((y % 100 != 0) || (y % 400 == 0));
	}

	function fixedFromGregorian(y as Number, m as Number, d as Number) as Number {
		var y1 = y - 1;
		var f = 365 * y1 + y1 / 4 - y1 / 100 + y1 / 400 + (367 * m - 362) / 12 + d;
		if (m > 2) {
			f -= isGregorianLeap(y) ? 1 : 2;
		}
		return f;
	}

	// 0 = Sunday ... 6 = Saturday.
	function dayOfWeek(fixed as Number) as Number {
		var r = fixed % 7;
		return (r < 0) ? r + 7 : r;
	}

	function isLeapYear(y as Number) as Boolean {
		return ((7 * y + 1) % 19) < 7;
	}

	function elapsedDays(y as Number) as Number {
		var months = (235 * y - 234) / 19;
		var parts = 12084l + 13753l * months;
		var days = 29 * months + (parts / 25920l).toNumber();
		if ((3 * (days + 1)) % 7 < 3) {
			days += 1;
		}
		return days;
	}

	function newYear(y as Number) as Number {
		var ny0 = elapsedDays(y - 1);
		var ny1 = elapsedDays(y);
		var ny2 = elapsedDays(y + 1);
		var correction = 0;
		if (ny2 - ny1 == 356) {
			correction = 2;
		} else if (ny1 - ny0 == 382) {
			correction = 1;
		}
		return EPOCH + ny1 + correction;
	}

	// yearDays: number of days in the Hebrew year (353-355 or 383-385).
	function monthLength(m as Number, leap as Boolean, yearDays as Number) as Number {
		if (m == IYYAR || m == TAMMUZ || m == ELUL || m == TEVET || m == ADAR2) {
			return 29;
		}
		if (m == ADAR && !leap) {
			return 29;
		}
		var y = yearDays % 10; // 3 = deficient, 4 = regular, 5 = complete.
		if (m == CHESHVAN && y != 5) {
			return 29;
		}
		if (m == KISLEV && y == 3) {
			return 29;
		}
		return 30;
	}

	// Returns [year, month, day].
	function fromFixed(fixed as Number) as Array<Number> {
		var y = ((fixed - EPOCH).toLong() * 98496l / 35975351l).toNumber();
		while (newYear(y + 1) <= fixed) {
			y++;
		}
		var start = newYear(y);
		var yearDays = newYear(y + 1) - start;
		var leap = isLeapYear(y);
		var d = fixed - start;
		var m = TISHREI;
		while (true) {
			var len = monthLength(m, leap, yearDays);
			if (d < len) {
				break;
			}
			d -= len;
			if (m == ADAR) {
				m = leap ? ADAR2 : NISAN;
			} else if (m == ADAR2) {
				m = NISAN;
			} else {
				m++;
			}
		}
		return [y, m, d + 1];
	}

	// Yom Tov days on which melacha is forbidden.
	// Returns 0 if not Yom Tov, otherwise a holiday code (see KodeshText.holidayName).
	function yomTov(m as Number, d as Number, diaspora as Boolean) as Number {
		if (m == TISHREI) {
			if (d == 1 || d == 2) { return 1; }  // Rosh Hashana
			if (d == 10) { return 2; }           // Yom Kippur
			if (d == 15 || (diaspora && d == 16)) { return 3; } // Sukkot
			if (d == 22 || (diaspora && d == 23)) { return 4; } // Shemini Atzeret / Simchat Torah
		} else if (m == NISAN) {
			if (d == 15 || (diaspora && d == 16)) { return 5; } // Pesach
			if (d == 21 || (diaspora && d == 22)) { return 6; } // Shvi'i shel Pesach
		} else if (m == SIVAN) {
			if (d == 6 || (diaspora && d == 7)) { return 7; }  // Shavuot
		}
		return 0;
	}

	// Holiday code for a fixed date: 0 none/weekday, 8 Shabbat (no Yom Tov), 1-7 Yom Tov.
	function kodeshCode(fixed as Number, diaspora as Boolean) as Number {
		var h = fromFixed(fixed);
		var yt = yomTov(h[1], h[2], diaspora);
		if (yt != 0) {
			return yt;
		}
		return (dayOfWeek(fixed) == 6) ? 8 : 0;
	}

	function isKodesh(fixed as Number, diaspora as Boolean) as Boolean {
		return kodeshCode(fixed, diaspora) != 0;
	}

	// Unix seconds of 00:00 UTC on a fixed date.
	function utcMidnight(fixed as Number) as Number {
		return (fixed - UNIX_EPOCH_RD) * 86400;
	}
}
