// Crystal Kodesh - decides whether it is now Shabbat / Yom Tov, and prepares what to show.
// Everything is computed on the watch and cached per day.
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Application as App;

module Kodesh {

	enum {
		MODE_NONE, // Weekday: regular Crystal.
		MODE_EREV, // Erev Shabbat / Yom Tov before candle lighting: Crystal + candle-lighting line.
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
	var mExit = null;    // End of the current/next kodesh block.
	var mExitIsShabbat = true;
	var mLat = 0.0;
	var mLon = 0.0;

	// Display strings cache, per display day.
	var mDisplayDay = null;
	var mDisplay = null;

	function invalidate() as Void {
		mDayKey = null;
		mDisplayDay = null;
		mDisplay = null;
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
		return getPropertyValue(key);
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
		if (intProp("KodeshLocationMode", 0) == 0 && gLocationLat != null && gLocationLng != null) {
			lat = gLocationLat;
			lon = gLocationLng;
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
		mCandleToday = null;
		if (mKodeshToday == 0 && mKodeshTomorrow != 0) {
			var set = Zmanim.sunset(day, mLat, mLon);
			if (set != null) {
				var mins = intProp("KodeshCandleMinutes", -1);
				mCandleToday = set - 60 * ((mins < 0) ? loc[2] : mins);
			}
		}
		mExit = null;
		if (mKodeshToday != 0 || mKodeshTomorrow != 0) {
			var e = (mKodeshToday != 0) ? day : day + 1;
			while (HebCal.isKodesh(e + 1, dia)) {
				e++;
			}
			mExit = exitFor(e);
			mExitIsShabbat = HebCal.kodeshCode(e, dia) == 8;
		}
	}

	function mode(now as Number) as Number {
		if (!boolProp("KodeshEnabled", true)) {
			return MODE_NONE;
		}
		update(now);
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

	// Strings for the kodesh face (logical order; caller reverses Hebrew):
	// [greeting, hebrewDate, shemaLabel, shemaTime, exitLabel, exitTime, dafLabel, daf, shema2Label, shema2Time]
	// shema2 entries are null unless both GRA and MGA are shown.
	function display(now as Number) as Array {
		update(now);
		// The "Hebrew day" being shown: tonight already counts as tomorrow.
		var dd = (mKodeshToday != 0 && mTzeitToday != null && now < mTzeitToday) ? mDay : mDay + 1;
		if (mKodeshToday == 0 && mKodeshTomorrow == 0) {
			dd = mDay;
		}
		if (dd == mDisplayDay && mDisplay != null) {
			return mDisplay;
		}
		var he = isHebrew();
		var labels = he ? KodeshText.LABELS_HE : KodeshText.LABELS_EN;
		var code = HebCal.kodeshCode(dd, isDiaspora());
		var h = HebCal.fromFixed(dd);
		var opinion = intProp("KodeshShemaOpinion", 0); // 0 GRA, 1 MGA, 2 both
		var shema = Zmanim.sofZmanShema(dd, mLat, mLon, opinion == 1);
		var shemaLabel = labels[(opinion == 1) ? 1 : 0];
		var shema2Label = null;
		var shema2 = null;
		if (opinion == 2) {
			shema2Label = labels[1];
			shema2 = formatTime(Zmanim.sofZmanShema(dd, mLat, mLon, true), false);
		}
		mDisplay = [
			(he ? KodeshText.GREETING_HE : KodeshText.GREETING_EN)[code],
			KodeshText.hebrewDate(h, he, HebCal.isLeapYear(h[0])),
			shemaLabel,
			formatTime(shema, false),
			labels[mExitIsShabbat ? 2 : 5],
			formatTime(mExit, true),
			labels[3],
			KodeshText.daf(DafYomi.forFixed(dd), he),
			shema2Label,
			shema2
		];
		mDisplayDay = dd;
		return mDisplay;
	}

	function candleLabel() as String {
		return (isHebrew() ? KodeshText.LABELS_HE : KodeshText.LABELS_EN)[4];
	}
}
