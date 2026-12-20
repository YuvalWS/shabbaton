// Shabbaton - Hebrew / English text for the Shabbat face.
// Hebrew strings are stored in logical (reading) order: the watch's text engine lays out
// right-to-left text itself.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;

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

	// Short Hebrew names: first two letters with a geresh, or the usual acronym for two-word names.
	const MASECHTOT_HE = [
		"בר׳", "שב׳", "עי׳", "פס׳", "שק׳", "יו׳", "סו׳", "בי׳", "ר״ה",
		"תע׳", "מג׳", "מו״ק", "חג׳", "יב׳", "כת׳", "נד׳", "נז׳", "סו׳",
		"גי׳", "קי׳", "ב״ק", "ב״מ", "ב״ב", "סנ׳", "מכ׳", "שב׳",
		"ע״ז", "הו׳", "זב׳", "מנ׳", "חו׳", "בכ׳", "ער׳", "תמ׳",
		"כר׳", "מע׳", "קי׳", "תמ׳", "מי׳", "נד׳"];
	const MASECHTOT_EN = [
		"Berachot", "Shabbat", "Eruvin", "Pesachim", "Shekalim", "Yoma", "Sukkah", "Beitzah", "Rosh Hashana",
		"Taanit", "Megillah", "Moed Katan", "Chagigah", "Yevamot", "Ketubot", "Nedarim", "Nazir", "Sotah",
		"Gittin", "Kiddushin", "Bava Kamma", "Bava Metzia", "Bava Batra", "Sanhedrin", "Makkot", "Shevuot",
		"Avodah Zarah", "Horayot", "Zevachim", "Menachot", "Chullin", "Bechorot", "Arachin", "Temurah",
		"Keritot", "Meilah", "Kinnim", "Tamid", "Middot", "Niddah"];

	// English short names and initials, for when the full name does not fit next to the book icon.
	const MASECHTOT_EN_SHORT = [
		"Ber'", "Shab'", "Eruv'", "Pes'", "Shek'", "Yoma", "Suk'", "Beitz'", "RH",
		"Taan'", "Meg'", "MK", "Chag'", "Yev'", "Ket'", "Ned'", "Nazir", "Sotah",
		"Git'", "Kid'", "BK", "BM", "BB", "Sanh'", "Mak'", "Shev'",
		"AZ", "Hor'", "Zev'", "Men'", "Chul'", "Bech'", "Arach'", "Tem'",
		"Ker'", "Meil'", "Kin'", "Tamid", "Mid'", "Nid'"];

	// Index = HebCal.kodeshCode (1-7 Yom Tov, 8 Shabbat). Shown in text mode only.
	const GREETING_HE = ["", "שנה טובה", "חתימה טובה", "חג שמח", "חג שמח", "חג שמח", "חג שמח", "חג שמח", "שבת שלום"];
	const GREETING_EN = ["", "Shana Tova", "Chatima Tova", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Chag Sameach", "Shabbat Shalom"];

	// Labels, indexed by Kodesh.NEXT_*: [shema, havdalah, candles].
	const LABELS_HE = ["ק״ש", "הבדלה", "נרות"];
	const LABELS_EN = ["Shema", "Havdalah", "Candles"];
	// Icon glyphs in the bundled font (see tools/fonts/make_hebrew_font.py), same order.
	const ICONS = ["", "", ""];
	const ICON_CANDLES = "";
	const ICON_BOOK = "";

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

	// e.g. "י״ח כסלו תשפ״ז" or "18 Kislev 5787". h = [year, month, day].
	function hebrewDate(h as Array<Number>, hebrew as Boolean, leap as Boolean, withYear as Boolean) as String {
		if (hebrew) {
			var month = (h[1] == HebCal.ADAR && leap) ? "אדר א׳" : MONTHS_HE[h[1]];
			return gematria(h[2]) + " " + month + (withYear ? " " + gematria(h[0] % 1000) : "");
		}
		var monthEn = (h[1] == HebCal.ADAR && leap) ? "Adar I" : MONTHS_EN[h[1]];
		return h[2] + " " + monthEn + (withYear ? " " + h[0] : "");
	}

	// A page number as the face prints it: Hebrew numeral or plain digits.
	function gematriaOrNumber(n as Number, hebrew as Boolean) as String {
		return hebrew ? gematria(n) : n.toString();
	}

	// daf = [masechetIndex, daf].
	function daf(d as Array<Number>, hebrew as Boolean) as String {
		if (hebrew) {
			return MASECHTOT_HE[d[0]] + " " + gematria(d[1]);
		}
		return MASECHTOT_EN[d[0]] + " " + d[1];
	}

	// Same, with the short English name (Hebrew names are already short).
	function dafShort(d as Array<Number>, hebrew as Boolean) as String {
		if (hebrew) {
			return daf(d, true);
		}
		return MASECHTOT_EN_SHORT[d[0]] + " " + d[1];
	}
}
