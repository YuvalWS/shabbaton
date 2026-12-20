// Shabbaton - decides whether it is now Shabbat / Yom Tov, and prepares what to show.
// Everything is computed on the watch and cached per day.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application as App;

module Kodesh {

	enum {
		MODE_NONE, // Weekday: the host face as usual.
		MODE_EREV, // Erev Shabbat / Yom Tov before candle lighting: host face + candle-lighting line.
		MODE_IN    // Shabbat / Yom Tov: kodesh face.
	}

	// [lat, lon, default candle-lighting minutes].
	// Index matches the KodeshCity setting list.
	const CITIES = [
		[31.7780, 35.2354, 40], // 0 Jerusalem
		[32.0853, 34.7818, 20], // 1 Tel Aviv
		[32.7940, 34.9896, 30], // 2 Haifa
		[31.2518, 34.7913, 20], // 3 Beer Sheva
		[32.0840, 34.8878, 20], // 4 Petah Tikva
		[32.3215, 34.8532, 20], // 5 Netanya
		[31.8044, 34.6553, 20], // 6 Ashdod
		[31.8980, 35.0104, 20], // 7 Modiin
		[31.9730, 34.7925, 20], // 8 Rishon LeZion
		[29.5577, 34.9519, 20]  // 9 Eilat
	];
	const CITY_CUSTOM = 10;

	// Cache for the current local day.
	var mDayKey = null;
	var mDay = null;     // Fixed date of the local day.
	var mKodeshToday = 0;
	var mKodeshTomorrow = 0;
	var mTzeitToday = null;
	var mCandleToday = null;
	var mCandleMinutes = 20;
	var mExit = null;    // End of the current/next kodesh block.
	var mLat = 0.0;
	var mLon = 0.0;
	var mPosLat = null; // Last known position, given by the host face (see setPosition).
	var mPosLon = null;

	// Display strings cache, per display day.
	var mDisplayDay = null;
	var mDisplayDafDay = null;
	var mDisplay = null;

	function invalidate() as Void {
		mDayKey = null;
		mDisplayDay = null;
		mDisplay = null;
	}

	// The host face passes the watch's last known position (degrees), or nulls if it has none.
	function setPosition(lat, lon) as Void {
		mPosLat = lat;
		mPosLon = lon;
	}

	function nowSec() as Number {
		if ($ has :kodeshDebugNow) {
			return $.kodeshDebugNow();
		}
		return Time.now().value();
	}

	// Debug builds (tools/docker/shot.sh) can override settings without the settings editor.
	function prop(key as String) {
		if ($ has :kodeshDebugProp) {
			var o = $.kodeshDebugProp(key);
			if (o != null) {
				return o;
			}
		}
		try {
			return App.Properties.getValue(key);
		} catch (e) {
			return null;
		}
	}

	function intProp(key as String, def as Number) as Number {
		var v = prop(key);
		if (v == null) {
			return def;
		}
		if (!(v instanceof Number)) {
			v = v.toNumber();
			if (v == null) {
				return def;
			}
		}
		return v;
	}

	function boolProp(key as String, def as Boolean) as Boolean {
		var v = prop(key);
		return (v == null) ? def : (v == true);
	}

	function floatProp(key as String, def as Float) as Float {
		var v = prop(key);
		if (v == null) {
			return def;
		}
		v = v.toFloat();
		return (v == null) ? def : v;
	}

	function isHebrew() as Boolean {
		return intProp("KodeshLanguage", 0) == 0;
	}

	function isDiaspora() as Boolean {
		return boolProp("KodeshDiaspora", false);
	}

	// Returns [lat, lon, defaultCandleMinutes].
	function location() as Array {
		var city = intProp("KodeshCity", 0);
		var lat;
		var lon;
		var candle;
		if (city == CITY_CUSTOM) {
			lat = floatProp("KodeshLat", 31.778);
			lon = floatProp("KodeshLon", 35.2354);
			candle = isDiaspora() ? 18 : 20;
		} else {
			if (city < 0 || city >= CITIES.size()) {
				city = 0;
			}
			lat = CITIES[city][0];
			lon = CITIES[city][1];
			candle = CITIES[city][2];
		}
		// Mode 0: use the watch's last known position (no extra GPS use), city as fallback.
		if (intProp("KodeshLocationMode", 0) == 0 && mPosLat != null && mPosLon != null) {
			lat = mPosLat;
			lon = mPosLon;
		}
		return [lat.toFloat(), lon.toFloat(), candle];
	}

	function localFixed(t as Number) as Number {
		var info = Gregorian.info(new Time.Moment(t), Time.FORMAT_SHORT);
		return HebCal.fixedFromGregorian(info.year, info.month as Number, info.day);
	}

	function exitFor(fixed as Number) as Number? {
		return Zmanim.exitTime(fixed, mLat, mLon,
			intProp("KodeshExitMethod", Zmanim.EXIT_8_5_DEG), intProp("KodeshExitMinutes", 40));
	}

	function candlesBeforeSunset(day as Number) as Number? {
		var set = Zmanim.sunset(day, mLat, mLon);
		return (set == null) ? null : set - 60 * mCandleMinutes;
	}

	function update(now as Number) as Void {
		var day = localFixed(now);
		var loc = location();
		var key = day + "|" + loc[0].format("%.2f") + "|" + loc[1].format("%.2f");
		if (key.equals(mDayKey)) {
			return;
		}
		mDayKey = key;
		mDay = day;
		mLat = loc[0];
		mLon = loc[1];
		mDisplayDay = null;
		var dia = isDiaspora();
		mKodeshToday = HebCal.kodeshCode(day, dia);
		mKodeshTomorrow = HebCal.kodeshCode(day + 1, dia);
		mTzeitToday = (mKodeshToday != 0) ? exitFor(day) : null;
		mCandleMinutes = intProp("KodeshCandleMinutes", -1);
		if (mCandleMinutes < 0) {
			mCandleMinutes = loc[2];
		}
		mCandleToday = (mKodeshToday == 0 && mKodeshTomorrow != 0) ? candlesBeforeSunset(day) : null;
		mExit = null;
		if (mKodeshToday != 0 || mKodeshTomorrow != 0) {
			var e = (mKodeshToday != 0) ? day : day + 1;
			while (HebCal.isKodesh(e + 1, dia)) {
				e++;
			}
			mExit = exitFor(e);
		}
	}

	function mode(now as Number) as Number {
		if (!boolProp("KodeshEnabled", true)) {
			return MODE_NONE;
		}
		update(now);
		if (boolProp("KodeshAlways", false)) {
			return MODE_IN; // Testing: show the Shabbat face on any day.
		}
		if (mKodeshToday != 0) {
			if (mKodeshTomorrow != 0 || mTzeitToday == null || now < mTzeitToday) {
				return MODE_IN;
			}
			return MODE_NONE;
		}
		if (mKodeshTomorrow != 0) {
			if (mCandleToday != null && now >= mCandleToday) {
				return MODE_IN;
			}
			return MODE_EREV;
		}
		return MODE_NONE;
	}

	function candleToday() as Number? {
		return mCandleToday;
	}

	// Times are truncated to the minute; roundUp rounds up instead (for exit times, to be safe).
	function formatTime(t as Number?, roundUp as Boolean) as String {
		if (t == null) {
			return "--:--";
		}
		if (roundUp) {
			t += 59;
		}
		var info = Gregorian.info(new Time.Moment(t), Time.FORMAT_SHORT);
		var ft = App.getApp().getFormattedTime(info.hour, info.min);
		return ft[:hour] + ":" + ft[:min] + ft[:amPm];
	}

	// What the single time row shows next (also indexes KodeshText.LABELS_* and ICONS).
	enum {
		NEXT_SHEMA,    // Sof zman Shema of the coming morning.
		NEXT_HAVDALAH, // End of the kodesh block.
		NEXT_CANDLES   // Candle lighting for the next day of a block (2-day Yom Tov, Yom Tov next to Shabbat).
	}

	function showIcons() as Boolean {
		return intProp("KodeshLabels", 0) == 0;
	}

	// The "Hebrew day" being shown: after candle lighting / nightfall it is already tomorrow.
	function displayDay(now as Number) as Number {
		update(now);
		if (mKodeshToday == 0 && mKodeshTomorrow == 0) {
			return mDay;
		}
		return (mKodeshToday != 0 && mTzeitToday != null && now < mTzeitToday) ? mDay : mDay + 1;
	}

	// Per-display-day strings and times:
	// [greeting, hebrewDate, daf, shemaTime(sec), hebrewDateNoYear, dafShort]  (logical order, as the text engine expects).
	function display(now as Number) as Array {
		var dd = displayDay(now);
		// Daf yomi follows the civil date (changes at midnight) unless set to follow the Hebrew date.
		var dafDay = (intProp("KodeshDafChange", 0) == 0) ? mDay : dd;
		if (dd == mDisplayDay && dafDay == mDisplayDafDay && mDisplay != null) {
			return mDisplay;
		}
		var he = isHebrew();
		var h = HebCal.fromFixed(dd);
		var leap = HebCal.isLeapYear(h[0]);
		var dafPage = DafYomi.forFixed(dafDay);
		mDisplay = [
			(he ? KodeshText.GREETING_HE : KodeshText.GREETING_EN)[HebCal.kodeshCode(dd, isDiaspora())],
			KodeshText.hebrewDate(h, he, leap, true),
			KodeshText.daf(dafPage, he),
			Zmanim.sofZmanShema(dd, mLat, mLon, intProp("KodeshShemaOpinion", 0) == 1),
			KodeshText.hebrewDate(h, he, leap, false),
			KodeshText.dafShort(dafPage, he)
		];
		mDisplayDay = dd;
		mDisplayDafDay = dafDay;
		return mDisplay;
	}

	// The one upcoming time: [NEXT_*, unix seconds or null, round up?].
	function upcoming(now as Number) as Array {
		var shema = display(now)[3];
		if (shema != null && now < shema) {
			return [NEXT_SHEMA, shema, false];
		}
		if (mKodeshToday != 0 && mKodeshTomorrow != 0) {
			// Into Shabbat: light before sunset as usual. Into Yom Tov: light after nightfall.
			if (HebCal.dayOfWeek(mDay + 1) == 6) {
				return [NEXT_CANDLES, candlesBeforeSunset(mDay), false];
			}
			return [NEXT_CANDLES, mTzeitToday, true];
		}
		// On a weekday (only with "always Shabbat"), show tonight's nightfall.
		return [NEXT_HAVDALAH, (mExit != null) ? mExit : exitFor(mDay), true];
	}

	// Label for a NEXT_* kind: an icon glyph or a word.
	function label(kind as Number) as String {
		if (showIcons()) {
			return KodeshText.ICONS[kind];
		}
		return (isHebrew() ? KodeshText.LABELS_HE : KodeshText.LABELS_EN)[kind];
	}

	function candleLabel() as String {
		return label(NEXT_CANDLES);
	}
}
