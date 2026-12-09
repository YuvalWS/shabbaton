// Crystal Kodesh - Hebrew / English text for the Shabbat face.
// Hebrew strings are stored in logical (reading) order; KodeshText.visual() reverses
// them for left-to-right drawing.
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.StringUtil;

module KodeshText {

	const GERESH = "׳";
	const GERSHAYIM = "״";

	// Index = HebCal month number (1 = Nisan ... 13 = Adar II). Index 0 unused.
	const MONTHS_HE = ["",
		"ניסן", "אייר", "סיון", "תמוז", "אב", "אלול",
		"תשרי", "חשון", "כסלו", "טבת", "שבט", "אדר", "אדר ב׳"];
	const MONTHS_EN = ["",
		"Nisan", "Iyyar", "Sivan", "Tamuz", "Av", "Elul",
		"Tishrei", "Cheshvan", "Kislev", "Tevet", "Shevat", "Adar", "Adar II"];

	const MASECHTOT_HE = [
		"ברכות", "שבת", "עירובין", "פסחים", "שקלים", "יומא", "סוכה", "ביצה", "ראש השנה",
		"תענית", "מגילה", "מועד קטן", "חגיגה", "יבמות", "כתובות", "נדרים", "נזיר", "סוטה",
		"גיטין", "קידושין", "בבא קמא", "בבא מציעא", "בבא בתרא", "סנהדרין", "מכות", "שבועות",
		"עבודה זרה", "הוריות", "זבחים", "מנחות", "חולין", "בכורות", "ערכין", "תמורה",
		"כריתות", "מעילה", "קינים", "תמיד", "מידות", "נדה"];
	const MASECHTOT_EN = [
		"Berachot", "Shabbat", "Eruvin", "Pesachim", "Shekalim", "Yoma", "Sukkah", "Beitzah", "Rosh Hashana",
		"Taanit", "Megillah", "Moed Katan", "Chagigah", "Yevamot", "Ketubot", "Nedarim", "Nazir", "Sotah",
		"Gittin", "Kiddushin", "Bava Kamma", "Bava Metzia", "Bava Batra", "Sanhedrin", "Makkot", "Shevuot",
		"Avodah Zarah", "Horayot", "Zevachim", "Menachot", "Chullin", "Bechorot", "Arachin", "Temurah",
		"Keritot", "Meilah", "Kinnim", "Tamid", "Middot", "Niddah"];

	// Index = HebCal.kodeshCode (1-7 Yom Tov, 8 Shabbat).
	const GREETING_HE = ["", "שנה טובה", "גמר חתימה טובה", "חג שמח", "חג שמח", "חג שמח", "חג שמח", "חג שמח", "שבת שלום"];
	const GREETING_EN = ["", "Shana Tova", "Gmar Chatima Tova", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Shabbat Shalom"];

	// Labels: [shema, shema MGA, exit, daf, candles, exit-of-chag]
	const LABELS_HE = ["ק״ש", "ק״ש מג״א", "צאת שבת", "דף", "נרות", "צאת החג"];
	const LABELS_EN = ["Shema", "MGA", "Havdalah", "Daf", "Candles", "Havdalah"];

	const LETTERS_ONES = ["", "א", "ב", "ג", "ד", "ה", "ו", "ז", "ח", "ט"];
	const LETTERS_TENS = ["", "י", "כ", "ל", "מ", "נ", "ס", "ע", "פ", "צ"];
	const LETTERS_HUNDREDS = ["", "ק", "ר", "ש", "ת"];

	// Hebrew numeral with geresh/gershayim, for 1..999 (e.g. 15 -> ט״ו, 787 -> תשפ״ז).
	function gematria(n as Number) as String {
		var s = "";
		var h = n / 100;
		while (h > 4) {
			s += "ת";
			h -= 4;
		}
		s += LETTERS_HUNDREDS[h];
		var rest = n % 100;
		if (rest == 15) {
			s += "טו";
		} else if (rest == 16) {
			s += "טז";
		} else {
			s += LETTERS_TENS[rest / 10] + LETTERS_ONES[rest % 10];
		}
		var len = s.length();
		if (len == 1) {
			return s + GERESH;
		}
		return s.substring(0, len - 1) + GERSHAYIM + s.substring(len - 1, len);
	}

	// Reverse a string so Hebrew reads right-to-left when drawn left-to-right.
	function visual(s as String) as String {
		var chars = s.toCharArray();
		var n = chars.size();
		for (var i = 0; i < n / 2; i++) {
			var c = chars[i];
			chars[i] = chars[n - 1 - i];
			chars[n - 1 - i] = c;
		}
		return StringUtil.charArrayToString(chars);
	}

	// e.g. "י״ח כסלו תשפ״ז" or "18 Kislev 5787". h = [year, month, day].
	function hebrewDate(h as Array<Number>, hebrew as Boolean, leap as Boolean) as String {
		if (hebrew) {
			var month = (h[1] == HebCal.ADAR && leap) ? "אדר א׳" : MONTHS_HE[h[1]];
			return gematria(h[2]) + " " + month + " " + gematria(h[0] % 1000);
		}
		var monthEn = (h[1] == HebCal.ADAR && leap) ? "Adar I" : MONTHS_EN[h[1]];
		return h[2] + " " + monthEn + " " + h[0];
	}

	// daf = [masechetIndex, daf].
	function daf(d as Array<Number>, hebrew as Boolean) as String {
		if (hebrew) {
			return MASECHTOT_HE[d[0]] + " " + gematria(d[1]);
		}
		return MASECHTOT_EN[d[0]] + " " + d[1];
	}
}
