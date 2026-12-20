// Shabbaton - drawing for the Shabbat / Yom Tov face and the erev candle-lighting line.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Graphics as Gfx;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application as App;
using Toybox.System as Sys;
using Toybox.Math;

module KodeshView {

	// Row tops, in percent of the screen height (KodeshLayoutTests checks the widest text fits).
	const Y_GREETING = 8;
	const Y_DATE = 20;
	const Y_NEXT = 69;
	const Y_DAF = 80;
	const Y_DAF_TEXT = 81;
	const Y_TIME = 50; // centre of the clock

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

	// Pixels kept clear between text and the round edge of the screen.
	const EDGE_MARGIN = 4;
	// Gap between a label and its value in a centred row.
	const ROW_GAP = 6;

	// Width available to a row whose font box spans [top, top + height) on a round screen of the
	// given size: the chord at the narrower of the two glyph lines, a quarter in from the box edges.
	function room(size as Number, top as Number, height as Number) as Number {
		var r = size / 2.0;
		var dy1 = (top + height / 4.0 - r).abs();
		var dy2 = (top + height * 3 / 4.0 - r).abs();
		var dy = (dy1 > dy2) ? dy1 : dy2;
		if (dy >= r) {
			return 0;
		}
		return (2 * Math.sqrt(r * r - dy * dy)).toNumber() - 2 * EDGE_MARGIN;
	}

	function maxHeight(dc, f1, f2) as Number {
		var a = dc.getFontHeight(f1);
		var b = dc.getFontHeight(f2);
		return (a > b) ? a : b;
	}

	// How far the clock (plus the seconds, if shown) overflows the round screen in this font (<= 0: fits).
	// The digits fill their font box, so the whole box height is what must fit.
	function clockOverflow(dc, size as Number, time as String, showSec as Boolean, font) as Number {
		var w = dc.getTextWidthInPixels(time, font);
		if (showSec) {
			w += 4 + dc.getTextWidthInPixels("88", Gfx.FONT_SMALL) + 2;
		}
		var fh = dc.getFontHeight(font);
		var top = size * Y_TIME / 100 - fh / 2;
		return w - room(size, top - fh / 2, fh * 2);
	}

	// The biggest number font in which the clock fits.
	function clockFont(dc, size as Number, time as String, showSec as Boolean) {
		var fonts = [Gfx.FONT_NUMBER_THAI_HOT, Gfx.FONT_NUMBER_HOT, Gfx.FONT_NUMBER_MEDIUM, Gfx.FONT_NUMBER_MILD];
		for (var i = 0; i < fonts.size() - 1; i++) {
			if (clockOverflow(dc, size, time, showSec, fonts[i]) <= 0) {
				return fonts[i];
			}
		}
		return fonts[fonts.size() - 1];
	}

	// Centre a label + value pair as one group. Returns the group's width.
	function centredRow(dc, cx as Number, y as Number, label as String, value as String, labelFont, valueFont, labelColour, valueColour) as Number {
		var gap = ROW_GAP;
		var lw = dc.getTextWidthInPixels(label, labelFont);
		var vw = dc.getTextWidthInPixels(value, valueFont);
		var total = lw + gap + vw;
		// The split point sits between label and value, so the whole group is centred.
		var split = Kodesh.isHebrew() ? cx - total / 2 + vw + gap / 2 : cx - total / 2 + lw + gap / 2;
		row(dc, split, y, label, value, labelFont, valueFont, labelColour, valueColour);
		return total;
	}

	function draw(dc, now as Number) as Void {
		var w = dc.getWidth();
		var h = dc.getHeight();
		var cx = w / 2;
		var s = Kodesh.display(now);
		var icons = Kodesh.showIcons();
		var white = Gfx.COLOR_WHITE;
		var accent = (gThemeColour != null) ? gThemeColour : white;

		dc.setColor(white, Gfx.COLOR_BLACK);
		dc.clear();

		// Top: candles icon, or the greeting in text mode.
		dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
		if (icons) {
			dc.drawText(cx, h * 7 / 100, kodeshFont(), KodeshText.ICON_CANDLES, Gfx.TEXT_JUSTIFY_CENTER);
		} else {
			drawGreeting(dc, cx, h, s[0]);
		}

		drawDate(dc, cx, h * Y_DATE / 100, now, s);

		// Time, as big as the system allows; seconds optional, smaller, to its right.
		var info = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
		var ft = App.getApp().getFormattedTime(info.hour, info.min);
		var time = ft[:hour] + ":" + ft[:min];
		var showSec = Kodesh.boolProp("KodeshShowSeconds", false);
		var timeFont = clockFont(dc, h, time, showSec);
		var timeY = h * Y_TIME / 100;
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
		drawNext(dc, cx, h, Kodesh.label(next[0]), Kodesh.formatTime(next[1], next[2]), accent, white);

		drawDaf(dc, cx, h, s[2], s[5]);
	}

	// Greeting at the top (text labels). Too wide for a small screen: a smaller font (English).
	// Returns how far it overflows its room (<= 0: it fits).
	function drawGreeting(dc, cx as Number, size as Number, text as String) as Number {
		var y = size * Y_GREETING / 100;
		var f = textFont();
		var w = dc.getTextWidthInPixels(text, f);
		var r = room(size, y, dc.getFontHeight(f));
		if (w > r && !Kodesh.isHebrew()) {
			f = Gfx.FONT_XTINY;
			w = dc.getTextWidthInPixels(text, f);
			r = room(size, y, dc.getFontHeight(f));
		}
		dc.drawText(cx, y, f, text, Gfx.TEXT_JUSTIFY_CENTER);
		return w - r;
	}

	// Daf yomi: book icon + name, or the name alone in text mode. A name too wide for the round
	// screen (long English names with a 3-digit daf) is replaced by its short form or initials.
	// Returns how far the drawn row overflows its room (<= 0: it fits).
	function drawDaf(dc, cx as Number, size as Number, full as String, short as String) as Number {
		var tf = textFont();
		var kf = kodeshFont();
		var icons = Kodesh.showIcons();
		var y = size * (icons ? Y_DAF : Y_DAF_TEXT) / 100;
		var r = icons ? room(size, y, maxHeight(dc, kf, tf)) : room(size, y, dc.getFontHeight(tf));
		var extra = icons ? dc.getTextWidthInPixels(KodeshText.ICON_BOOK, kf) + ROW_GAP : 0;
		var text = full;
		var over = extra + dc.getTextWidthInPixels(text, tf) - r;
		if (over > 0) {
			text = short;
			over = extra + dc.getTextWidthInPixels(text, tf) - r;
		}
		var grey = Gfx.COLOR_LT_GRAY;
		if (icons) {
			centredRow(dc, cx, y, KodeshText.ICON_BOOK, text, kf, tf, grey, grey);
		} else {
			dc.setColor(grey, Gfx.COLOR_TRANSPARENT);
			dc.drawText(cx, y, tf, text, Gfx.TEXT_JUSTIFY_CENTER);
		}
		return over;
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
	// Too wide for the screen (wide system fonts): smaller fonts. Returns the overflow (<= 0: fits).
	function drawDate(dc, cx as Number, y as Number, now as Number, s as Array) as Number {
		var fmt = Kodesh.intProp("KodeshDateFormat", DATE_BOTH);
		if (fmt == DATE_OFF) {
			return -1;
		}
		var he = Kodesh.isHebrew();
		var jf = textFont();
		var cf = Gfx.FONT_TINY;
		var mid = y + dc.getFontHeight(jf) / 2;
		// Parts left to right, and whether each is Hebrew-calendar text (bundled font in Hebrew).
		var texts;
		var jewishPart;
		if (fmt == DATE_CIVIL_YEAR) {
			texts = [civilDate(now, true)];
			jewishPart = [false];
		} else if (fmt != DATE_BOTH) {
			texts = [s[(fmt == DATE_HEBREW_YEAR) ? 1 : 4]];
			jewishPart = [true];
		} else if (he) {
			// Right-to-left: civil on the left, Hebrew on the right.
			texts = [civilDate(now, false), "|", s[4]];
			jewishPart = [false, false, true];
		} else {
			texts = [s[4], "|", civilDate(now, false)];
			jewishPart = [true, false, false];
		}
		var gap = 8;
		var n = texts.size();
		var total = 0;
		var r = 0;
		for (var pass = 0; pass < 2; pass++) {
			total = gap * (n - 1);
			for (var i = 0; i < n; i++) {
				total += dc.getTextWidthInPixels(texts[i], jewishPart[i] ? jf : cf);
			}
			var boxH = maxHeight(dc, jf, cf);
			r = room(cx * 2, mid - boxH / 2, boxH);
			if (total <= r || pass == 1) {
				break;
			}
			cf = Gfx.FONT_XTINY;
			if (!he) {
				jf = Gfx.FONT_XTINY;
			}
		}
		dc.setColor(Gfx.COLOR_LT_GRAY, Gfx.COLOR_TRANSPARENT);
		var x = cx - total / 2;
		for (var i = 0; i < n; i++) {
			var f = jewishPart[i] ? jf : cf;
			dc.drawText(x, mid, f, texts[i], Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
			x += dc.getTextWidthInPixels(texts[i], f) + gap;
		}
		return total - r;
	}

	// The upcoming-time row: label + time, the time in a smaller font if the row is too wide.
	// Returns the overflow (<= 0: fits).
	function drawNext(dc, cx as Number, size as Number, label as String, value as String, labelColour, valueColour) as Number {
		var y = size * Y_NEXT / 100;
		var lf = labelFont();
		var fonts = [Gfx.FONT_MEDIUM, Gfx.FONT_SMALL, Gfx.FONT_TINY];
		var lw = dc.getTextWidthInPixels(label, lf) + ROW_GAP;
		var vf = fonts[0];
		var over = 0;
		for (var i = 0; i < fonts.size(); i++) {
			vf = fonts[i];
			over = lw + dc.getTextWidthInPixels(value, vf) - room(size, y, maxHeight(dc, lf, vf));
			if (over <= 0) {
				break;
			}
		}
		centredRow(dc, cx, y, label, value, lf, vf, labelColour, valueColour);
		return over;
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
