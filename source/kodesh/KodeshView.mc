// Shabbaton - drawing for the Shabbat / Yom Tov face and the erev candle-lighting line.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Graphics as Gfx;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application as App;
using Toybox.System as Sys;

module KodeshView {

	var mKodeshFont = null;

	// Seconds area, remembered for onPartialUpdate: [x, y, w, h], or null when seconds are off.
	var mSecRect = null;

	// The bundled font: Hebrew letters, digits and the icon glyphs.
	function kodeshFont() {
		if (mKodeshFont == null) {
			mKodeshFont = App.loadResource(Rez.Fonts.KodeshHebrewFont);
		}
		return mKodeshFont;
	}

	// Font for words: the bundled one for Hebrew (system fonts may lack Hebrew), system font for English.
	function textFont() {
		return Kodesh.isHebrew() ? kodeshFont() : Gfx.FONT_TINY;
	}

	// Font for a label from Kodesh.label(): icons live in the bundled font.
	function labelFont() {
		return Kodesh.showIcons() ? kodeshFont() : textFont();
	}

	function freeFonts() as Void {
		mKodeshFont = null;
	}

	// Two-column row around cx: label on the reading-start side, value on the other.
	function row(dc, cx as Number, y as Number, label as String, value as String, labelFont, valueFont, labelColour, valueColour) as Void {
		var he = Kodesh.isHebrew();
		var gap = 5;
		var lh = dc.getFontHeight(labelFont);
		var vh = dc.getFontHeight(valueFont);
		var yl = y + ((vh > lh) ? (vh - lh) / 2 : 0);
		var yv = y + ((lh > vh) ? (lh - vh) / 2 : 0);
		dc.setColor(labelColour, Gfx.COLOR_TRANSPARENT);
		dc.drawText(he ? cx + gap : cx - gap, yl, labelFont, label, he ? Gfx.TEXT_JUSTIFY_LEFT : Gfx.TEXT_JUSTIFY_RIGHT);
		dc.setColor(valueColour, Gfx.COLOR_TRANSPARENT);
		dc.drawText(he ? cx - gap : cx + gap, yv, valueFont, value, he ? Gfx.TEXT_JUSTIFY_RIGHT : Gfx.TEXT_JUSTIFY_LEFT);
	}

	// Centre a label + value pair as one group.
	function centredRow(dc, cx as Number, y as Number, label as String, value as String, labelFont, valueFont, labelColour, valueColour) as Void {
		var gap = 10;
		var lw = dc.getTextWidthInPixels(label, labelFont);
		var vw = dc.getTextWidthInPixels(value, valueFont);
		var total = lw + gap + vw;
		// The split point sits between label and value, so the whole group is centred.
		var split = Kodesh.isHebrew() ? cx - total / 2 + vw + gap / 2 : cx - total / 2 + lw + gap / 2;
		row(dc, split, y, label, value, labelFont, valueFont, labelColour, valueColour);
	}

	function draw(dc, now as Number) as Void {
		var w = dc.getWidth();
		var h = dc.getHeight();
		var cx = w / 2;
		var s = Kodesh.display(now);
		var icons = Kodesh.showIcons();
		var white = Gfx.COLOR_WHITE;
		var grey = Gfx.COLOR_LT_GRAY;
		var accent = (gThemeColour != null) ? gThemeColour : white;

		dc.setColor(white, Gfx.COLOR_BLACK);
		dc.clear();

		// Top: candles icon, or the greeting in text mode.
		dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
		if (icons) {
			dc.drawText(cx, h * 7 / 100, kodeshFont(), KodeshText.ICON_CANDLES, Gfx.TEXT_JUSTIFY_CENTER);
		} else {
			dc.drawText(cx, h * 8 / 100, textFont(), s[0], Gfx.TEXT_JUSTIFY_CENTER);
		}

		drawDate(dc, cx, h * 20 / 100, now, s);

		// Time, as big as the system allows; seconds optional, smaller, to its right.
		var info = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
		var ft = App.getApp().getFormattedTime(info.hour, info.min);
		var time = ft[:hour] + ":" + ft[:min];
		var timeFont = Gfx.FONT_NUMBER_THAI_HOT;
		var timeY = h * 50 / 100;
		var showSec = Kodesh.boolProp("KodeshShowSeconds", false);
		var tw = dc.getTextWidthInPixels(time, timeFont);
		var timeX = cx;
		mSecRect = null;
		if (showSec) {
			var sw = dc.getTextWidthInPixels("88", Gfx.FONT_SMALL);
			timeX = cx - (sw + 4) / 2;
			var sh = dc.getFontHeight(Gfx.FONT_SMALL);
			// Seconds bottom-aligned with the digits.
			mSecRect = [timeX + tw / 2 + 4, timeY + dc.getFontHeight(timeFont) * 30 / 100 - sh, sw + 2, sh];
		}
		dc.setColor(white, Gfx.COLOR_TRANSPARENT);
		dc.drawText(timeX, timeY, timeFont, time, Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
		if (mSecRect != null) {
			drawSecondsText(dc, info.sec);
		}

		// The one upcoming time.
		var next = Kodesh.upcoming(now);
		centredRow(dc, cx, h * 69 / 100, Kodesh.label(next[0]), Kodesh.formatTime(next[1], next[2]),
			labelFont(), Gfx.FONT_MEDIUM, accent, white);

		// Daf yomi: book icon + short name, or just the name in text mode.
		if (icons) {
			centredRow(dc, cx, h * 80 / 100, KodeshText.ICON_BOOK, s[2], kodeshFont(), textFont(), grey, grey);
		} else {
			dc.setColor(grey, Gfx.COLOR_TRANSPARENT);
			dc.drawText(cx, h * 81 / 100, textFont(), s[2], Gfx.TEXT_JUSTIFY_CENTER);
		}
	}

	// Date row formats (KodeshDateFormat).
	enum {
		DATE_BOTH,        // Hebrew day + month, then civil day + month (default)
		DATE_HEBREW_YEAR, // Hebrew day, month, year
		DATE_HEBREW,      // Hebrew day + month
		DATE_CIVIL_YEAR,  // civil day, month, year
		DATE_OFF
	}

	// Civil date: "19.12" / "19.12.2026" with Hebrew labels, "19 Dec" / "19 Dec 2026" with English.
	function civilDate(now as Number, withYear as Boolean) as String {
		if (Kodesh.isHebrew()) {
			var i = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
			return i.day + "." + i.month + (withYear ? "." + i.year : "");
		}
		var m = Gregorian.info(new Time.Moment(now), Time.FORMAT_MEDIUM);
		return m.day + " " + m.month + (withYear ? " " + m.year : "");
	}

	// The date row, top at y. Hebrew letters use the bundled font; digits always use a system font.
	function drawDate(dc, cx as Number, y as Number, now as Number, s as Array) as Void {
		var fmt = Kodesh.intProp("KodeshDateFormat", DATE_BOTH);
		if (fmt == DATE_OFF) {
			return;
		}
		dc.setColor(Gfx.COLOR_LT_GRAY, Gfx.COLOR_TRANSPARENT);
		var jf = textFont();
		var cf = Gfx.FONT_TINY;
		var mid = y + dc.getFontHeight(jf) / 2;
		var centre = Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER;
		if (fmt == DATE_CIVIL_YEAR) {
			dc.drawText(cx, mid, cf, civilDate(now, true), centre);
			return;
		}
		if (fmt != DATE_BOTH) {
			dc.drawText(cx, mid, jf, s[(fmt == DATE_HEBREW_YEAR) ? 1 : 4], centre);
			return;
		}
		// Both: Hebrew date first in reading order, then the civil one, as one centred group.
		var jewish = s[4];
		var civil = civilDate(now, false);
		var sep = "|";
		var gap = 8;
		var jw = dc.getTextWidthInPixels(jewish, jf);
		var cw = dc.getTextWidthInPixels(civil, cf);
		var sw = dc.getTextWidthInPixels(sep, cf);
		var x = cx - (jw + cw + sw + 2 * gap) / 2;
		var he = Kodesh.isHebrew();
		var vc = Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER;
		// Right-to-left: civil on the left, Hebrew on the right.
		dc.drawText(x, mid, he ? cf : jf, he ? civil : jewish, vc);
		x += (he ? cw : jw) + gap;
		dc.drawText(x, mid, cf, sep, vc);
		x += sw + gap;
		dc.drawText(x, mid, he ? jf : cf, he ? jewish : civil, vc);
	}

	function drawSecondsText(dc, sec as Number) as Void {
		var r = mSecRect;
		dc.setColor(Gfx.COLOR_LT_GRAY, Gfx.COLOR_TRANSPARENT);
		dc.drawText(r[0], r[1], Gfx.FONT_SMALL, sec.format("%02d"), Gfx.TEXT_JUSTIFY_LEFT);
	}

	// Called from onPartialUpdate (low power, once a second): redraw only the seconds.
	function drawSeconds(dc) as Void {
		var r = mSecRect;
		if (r == null) {
			return;
		}
		dc.setClip(r[0], r[1], r[2], r[3]);
		dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
		dc.fillRectangle(r[0], r[1], r[2], r[3]);
		drawSecondsText(dc, Sys.getClockTime().sec);
		dc.clearClip();
	}

	// Erev Shabbat / Yom Tov: candle-lighting line on the regular Crystal face, in place of the move bar.
	function drawCandleLine(dc, cx as Number, y as Number) as Void {
		var t = Kodesh.candleToday();
		if (t == null) {
			return;
		}
		row(dc, cx, y, Kodesh.candleLabel(), Kodesh.formatTime(t, false), labelFont(), Gfx.FONT_TINY,
			(gThemeColour != null) ? gThemeColour : Gfx.COLOR_WHITE, (gMonoLightColour != null) ? gMonoLightColour : Gfx.COLOR_WHITE);
	}
}
