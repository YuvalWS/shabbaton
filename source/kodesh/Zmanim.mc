// Crystal Kodesh - sun position and zmanim.
// Solar equations from the NOAA Solar Calculator (Meeus-based), computed locally.
// All results are Unix seconds (UTC), or null if the sun never reaches the angle.
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

import Toybox.Lang;
using Toybox.Math;

module Zmanim {

	const ZENITH_SUNRISE = 90.833; // Geometric horizon + refraction + solar radius.

	// Minutes after 00:00 UTC of the given fixed date at which the sun is at `zenith` degrees,
	// rising (morning) or setting (evening). lon is east-positive.
	function sunEventMinutes(fixed as Number, lat as Float, lon as Float, zenith as Float, rising as Boolean) as Float? {
		var time = 720.0 - 4.0 * lon; // First guess: solar noon.
		var day = (fixed - 730120).toFloat() - 0.5; // Days from J2000.0 at 00:00 UTC.
		for (var i = 0; i < 3; i++) {
			var t = (day + time / 1440.0) / 36525.0;
			var r = solar(t);
			var cosHa = Math.cos(Math.toRadians(zenith)) / (Math.cos(Math.toRadians(lat)) * Math.cos(r[1]))
				- Math.tan(Math.toRadians(lat)) * Math.tan(r[1]);
			if (cosHa > 1.0 || cosHa < -1.0) {
				return null;
			}
			var ha = Math.toDegrees(Math.acos(cosHa));
			var noon = 720.0 - 4.0 * lon - r[0];
			time = rising ? noon - 4.0 * ha : noon + 4.0 * ha;
		}
		return time;
	}

	// Returns [equationOfTime (minutes), declination (radians)] for Julian century t.
	function solar(t as Float) as Array<Float> {
		var l0 = 280.46646 + t * (36000.76983 + 0.0003032 * t);
		l0 = l0 - 360.0 * Math.floor(l0 / 360.0);
		var m = Math.toRadians(357.52911 + t * (35999.05029 - 0.0001537 * t));
		var e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
		var c = Math.sin(m) * (1.914602 - t * (0.004817 + 0.000014 * t))
			+ Math.sin(2 * m) * (0.019993 - 0.000101 * t)
			+ Math.sin(3 * m) * 0.000289;
		var omega = Math.toRadians(125.04 - 1934.136 * t);
		var lambda = Math.toRadians(l0 + c - 0.00569 - 0.00478 * Math.sin(omega));
		var eps0 = 23.0 + (26.0 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60.0) / 60.0;
		var eps = Math.toRadians(eps0 + 0.00256 * Math.cos(omega));
		var decl = Math.asin(Math.sin(eps) * Math.sin(lambda));
		var y = Math.tan(eps / 2.0);
		y = y * y;
		var l0r = Math.toRadians(l0);
		var eqTime = 4.0 * Math.toDegrees(
			y * Math.sin(2 * l0r)
			- 2 * e * Math.sin(m)
			+ 4 * e * y * Math.sin(m) * Math.cos(2 * l0r)
			- 0.5 * y * y * Math.sin(4 * l0r)
			- 1.25 * e * e * Math.sin(2 * m));
		return [eqTime.toFloat(), decl.toFloat()];
	}

	function sunEvent(fixed as Number, lat as Float, lon as Float, zenith as Float, rising as Boolean) as Number? {
		var mins = sunEventMinutes(fixed, lat, lon, zenith, rising);
		if (mins == null) {
			return null;
		}
		return HebCal.utcMidnight(fixed) + Math.round(mins * 60.0).toNumber();
	}

	function sunrise(fixed as Number, lat as Float, lon as Float) as Number? {
		return sunEvent(fixed, lat, lon, ZENITH_SUNRISE, true);
	}

	function sunset(fixed as Number, lat as Float, lon as Float) as Number? {
		return sunEvent(fixed, lat, lon, ZENITH_SUNRISE, false);
	}

	// Sof zman kriat shema. mga: Magen Avraham (alot/tzeit 72 fixed minutes), else GRA.
	function sofZmanShema(fixed as Number, lat as Float, lon as Float, mga as Boolean) as Number? {
		var rise = sunrise(fixed, lat, lon);
		var set = sunset(fixed, lat, lon);
		if (rise == null || set == null) {
			return null;
		}
		if (mga) {
			rise -= 72 * 60;
			set += 72 * 60;
		}
		return rise + (set - rise) / 4;
	}

	// Havdalah / tzeit methods.
	enum {
		EXIT_8_5_DEG,   // Tzeit 8.5 degrees (default)
		EXIT_7_083_DEG, // Tzeit 7.083 degrees (3 small stars)
		EXIT_MINUTES,   // Fixed minutes after sunset
		EXIT_RT_72      // Rabbeinu Tam: 72 minutes after sunset
	}

	function exitTime(fixed as Number, lat as Float, lon as Float, method as Number, minutes as Number) as Number? {
		if (method == EXIT_8_5_DEG || method == EXIT_7_083_DEG) {
			var t = sunEvent(fixed, lat, lon, (method == EXIT_8_5_DEG) ? 98.5 : 97.083, false);
			if (t != null) {
				return t;
			}
			// Sun never gets that low (far north in summer): fall back to minutes.
		}
		var set = sunset(fixed, lat, lon);
		if (set == null) {
			return null;
		}
		return set + 60 * ((method == EXIT_RT_72) ? 72 : minutes);
	}
}
