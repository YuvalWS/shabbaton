// Crystal Kodesh - drawing for the Shabbat / Yom Tov face and the erev candle-lighting line.
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Graphics as Gfx;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application as App;

module KodeshView {

	var mHebrewFont = null;

	function textFont() {
		// Hebrew text uses a bundled font (system fonts may lack Hebrew glyphs); English uses system fonts.
		if (Kodesh.isHebrew()) {
			if (mHebrewFont == null) {
				mHebrewFont = App.loadResource(Rez.Fonts.KodeshHebrewFont);
			}
			return mHebrewFont;
		}
		return Gfx.FONT_TINY;
	}

	function freeFonts() as Void {
		mHebrewFont = null;
	}

	function vis(s as String?) as String {
		if (s == null) {
			return "";
		}
		return Kodesh.isHebrew() ? KodeshText.visual(s) : s;
	}

	// Two-column row around the centre: label on the reading-start side, value on the other.
	function row(dc, cx as Number, y as Number, label as String, value as String, font, labelColour, valueColour) as Void {
		var he = Kodesh.isHebrew();
		dc.setColor(labelColour, Gfx.COLOR_TRANSPARENT);
		dc.drawText(he ? cx + 6 : cx - 6, y, font, vis(label), he ? Gfx.TEXT_JUSTIFY_LEFT : Gfx.TEXT_JUSTIFY_RIGHT);
		dc.setColor(valueColour, Gfx.COLOR_TRANSPARENT);
		dc.drawText(he ? cx - 6 : cx + 6, y, Gfx.FONT_TINY, value, he ? Gfx.TEXT_JUSTIFY_RIGHT : Gfx.TEXT_JUSTIFY_LEFT);
	}

	function draw(dc, now as Number) as Void {
		var w = dc.getWidth();
		var h = dc.getHeight();
		var cx = w / 2;
		var s = Kodesh.display(now);
		var font = textFont();
		var white = Gfx.COLOR_WHITE;
		var grey = Gfx.COLOR_LT_GRAY;
		var accent = (gThemeColour != null) ? gThemeColour : white;

		dc.setColor(white, Gfx.COLOR_BLACK);
		dc.clear();

		// Greeting and Hebrew date.
		dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
		dc.drawText(cx, h * 8 / 100, font, vis(s[0]), Gfx.TEXT_JUSTIFY_CENTER);
		dc.setColor(white, Gfx.COLOR_TRANSPARENT);
		dc.drawText(cx, h * 17 / 100, font, vis(s[1]), Gfx.TEXT_JUSTIFY_CENTER);

		// Time.
		var info = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
		var ft = App.getApp().getFormattedTime(info.hour, info.min);
		dc.drawText(cx, h * 39 / 100, Gfx.FONT_NUMBER_HOT, ft[:hour] + ":" + ft[:min],
			Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);

		// Zmanim rows.
		var y = (s[8] != null) ? h * 52 / 100 : h * 55 / 100;
		var step = h * 9 / 100;
		if (s[8] != null) {
			row(dc, cx, y, s[8], s[9], font, grey, white);
			y += step;
		}
		row(dc, cx, y, s[2], s[3], font, grey, white);
		y += step;
		row(dc, cx, y, s[4], s[5], font, grey, white);
		y += step;

		// Daf yomi, one centred line.
		dc.setColor(grey, Gfx.COLOR_TRANSPARENT);
		dc.drawText(cx, y, font, vis(s[6] + " " + s[7]), Gfx.TEXT_JUSTIFY_CENTER);
	}

	// Erev Shabbat / Yom Tov: candle-lighting line on the regular Crystal face, in place of the move bar.
	function drawCandleLine(dc, cx as Number, y as Number) as Void {
		var t = Kodesh.candleToday();
		if (t == null) {
			return;
		}
		row(dc, cx, y, Kodesh.candleLabel(), Kodesh.formatTime(t, false), textFont(),
			(gThemeColour != null) ? gThemeColour : Gfx.COLOR_WHITE, (gMonoLightColour != null) ? gMonoLightColour : Gfx.COLOR_WHITE);
	}
}
