// Shabbaton - layout tests: the widest text of every row must fit inside the round screen.
// Measures with the same fonts and drawing functions as the face, for every date of a leap
// year (all Hebrew and civil months), every daf of the cycle, every label and greeting, in
// Hebrew and English. Run on each screen size: .\tools\ciq.ps1 test fenix6xpro / fenix6.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Test;
using Toybox.Graphics as Gfx;
using Toybox.Application as App;
using Toybox.System as Sys;
using Toybox.Time;

// Tiny bitmap: text is measured, not looked at, so the bitmap size does not matter.
(:debug)
function kodeshTestDc() {
	var opts = {:width => 4, :height => 4};
	if (Gfx has :createBufferedBitmap) {
		return Gfx.createBufferedBitmap(opts).get().getDc();
	}
	return new Gfx.BufferedBitmap(opts).getDc();
}

(:debug)
function kodeshFits(logger as Test.Logger, what as String, over as Number) as Boolean {
	if (over > 0) {
		logger.debug("TOO WIDE: " + what + " by " + over + "px");
		return false;
	}
	return true;
}

// Runs f(hebrew, icons) for both languages and label styles, restoring the settings afterwards.
(:debug)
function kodeshForEachStyle(logger as Test.Logger, f as Method) as Boolean {
	var oldLang = App.Properties.getValue("KodeshLanguage");
	var oldLabels = App.Properties.getValue("KodeshLabels");
	var oldFmt = App.Properties.getValue("KodeshDateFormat");
	var ok = true;
	for (var lang = 0; lang < 2; lang++) {
		for (var labels = 0; labels < 2; labels++) {
			App.Properties.setValue("KodeshLanguage", lang);
			App.Properties.setValue("KodeshLabels", labels);
			ok = f.invoke(logger) && ok;
		}
	}
	App.Properties.setValue("KodeshLanguage", oldLang);
	App.Properties.setValue("KodeshLabels", oldLabels);
	App.Properties.setValue("KodeshDateFormat", oldFmt);
	KodeshView.freeFonts();
	return ok;
}

// Every day of 5787 (a leap year: Adar I and II, both civil years' months), every date format.
(:debug)
function kodeshCheckDates(logger as Test.Logger) as Boolean {
	var dc = kodeshTestDc();
	var h = Sys.getDeviceSettings().screenHeight;
	var cx = Sys.getDeviceSettings().screenWidth / 2;
	var y = h * KodeshView.Y_DATE / 100;
	var he = Kodesh.isHebrew();
	var first = HebCal.fixedFromGregorian(2026, 9, 12); // 1 Tishrei 5787
	var last = HebCal.fixedFromGregorian(2027, 10, 1);  // 29 Elul 5787
	var epoch = HebCal.fixedFromGregorian(1970, 1, 1);
	var ok = true;
	var worst = -999;
	for (var fmt = 0; fmt < KodeshView.DATE_OFF; fmt++) {
		App.Properties.setValue("KodeshDateFormat", fmt);
		for (var d = first; d <= last; d++) {
			var hd = HebCal.fromFixed(d);
			var leap = HebCal.isLeapYear(hd[0]);
			var s = [null, KodeshText.hebrewDate(hd, he, leap, true), null, null, KodeshText.hebrewDate(hd, he, leap, false)];
			// Noon local time, so the civil date is that day in any time zone.
			var now = (d - epoch) * 86400 + 12 * 3600 - Sys.getClockTime().timeZoneOffset;
			var over = KodeshView.drawDate(dc, cx, y, now, s);
			if (over > worst) {
				worst = over;
			}
			if (!kodeshFits(logger, "date fmt " + fmt + " " + s[1], over)) {
				ok = false;
				break;
			}
		}
	}
	logger.debug("date row (" + (he ? "he" : "en") + "): tightest " + (-worst) + "px to spare");
	return ok;
}

// Every daf of the cycle, drawn by the face's own drawDaf (which shrinks a row that would not fit).
(:debug)
function kodeshCheckDaf(logger as Test.Logger) as Boolean {
	var dc = kodeshTestDc();
	var size = Sys.getDeviceSettings().screenHeight;
	var he = Kodesh.isHebrew();
	var worst = -999;
	for (var j = 0; j < DafYomi.BLATT.size(); j++) {
		var offset = (j == 36) ? 21 : (j == 37) ? 24 : (j == 38) ? 32 : 0;
		for (var daf = 2; daf <= DafYomi.BLATT[j]; daf++) {
			var text = KodeshText.daf([j, daf + offset], he);
			var over = KodeshView.drawDaf(dc, size / 2, size, text);
			if (over > worst) {
				worst = over;
			}
			if (!kodeshFits(logger, "daf " + text, over)) {
				return false;
			}
		}
	}
	logger.debug("daf row (" + (he ? "he" : "en") + (Kodesh.showIcons() ? ", icons" : ", text") + "): tightest " + (-worst) + "px to spare");
	return true;
}

// The time row with every label and the widest time ("12:59pm" with a 12-hour clock),
// and the greeting at the top (text labels only).
(:debug)
function kodeshCheckLabels(logger as Test.Logger) as Boolean {
	var dc = kodeshTestDc();
	var h = Sys.getDeviceSettings().screenHeight;
	var cx = Sys.getDeviceSettings().screenWidth / 2;
	var he = Kodesh.isHebrew();
	var ok = true;
	for (var kind = 0; kind < 3; kind++) {
		var over = KodeshView.drawNext(dc, cx, h, Kodesh.label(kind), "12:59pm", Gfx.COLOR_WHITE, Gfx.COLOR_WHITE);
		ok = kodeshFits(logger, "time row " + Kodesh.label(kind), over) && ok;
	}
	if (!Kodesh.showIcons()) {
		var greetings = he ? KodeshText.GREETING_HE : KodeshText.GREETING_EN;
		for (var i = 1; i < greetings.size(); i++) {
			ok = kodeshFits(logger, "greeting " + greetings[i], KodeshView.drawGreeting(dc, cx, h, greetings[i])) && ok;
		}
	}
	return ok;
}

(:test)
function kodeshLayoutDatesFit(logger as Test.Logger) as Boolean {
	return kodeshForEachStyle(logger, new Lang.Method($, :kodeshCheckDates));
}

(:test)
function kodeshLayoutDafFits(logger as Test.Logger) as Boolean {
	return kodeshForEachStyle(logger, new Lang.Method($, :kodeshCheckDaf));
}

(:test)
function kodeshLayoutLabelsFit(logger as Test.Logger) as Boolean {
	return kodeshForEachStyle(logger, new Lang.Method($, :kodeshCheckLabels));
}
