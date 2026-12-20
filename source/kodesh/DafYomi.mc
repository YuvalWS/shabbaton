// Shabbaton - Daf Yomi (Bavli), computed locally.
// Same scheme as Hebcal: each masechet covers dafim 2..N, a cycle is 2711 days.
// Copyright (C) 2026 Shabbaton contributors. GPL-3.0-or-later.

import Toybox.Lang;

module DafYomi {

	const CYCLE_START = 737429; // R.D. of 5 Jan 2020, start of cycle 14.
	const CYCLE_DAYS = 2711;

	// Last daf (blatt) of each masechet, in order.
	const BLATT = [
		64, 157, 105, 121, 22, 88, 56, 40, 35, 31, 32, 29, 27,
		122, 112, 91, 66, 49, 90, 82,
		119, 119, 176, 113, 24, 49, 76, 14,
		120, 110, 142, 61, 34, 34, 28, 22, 4, 10, 4,
		73
	];

	// Kinnim, Tamid and Middot continue Meilah's pagination.
	function offsetOf(j as Number) as Number {
		return (j == 36) ? 21 : (j == 37) ? 24 : (j == 38) ? 32 : 0;
	}

	// The highest page number printed in any masechet.
	function maxPage() as Number {
		var m = 0;
		for (var j = 0; j < BLATT.size(); j++) {
			var p = BLATT[j] + offsetOf(j);
			if (p > m) {
				m = p;
			}
		}
		return m;
	}

	// Returns [masechetIndex, daf].
	function forFixed(fixed as Number) as Array<Number> {
		var dno = (fixed - CYCLE_START) % CYCLE_DAYS;
		if (dno < 0) {
			dno += CYCLE_DAYS;
		}
		var total = 0;
		for (var j = 0; j < BLATT.size(); j++) {
			total += BLATT[j] - 1;
			if (dno < total) {
				var daf = BLATT[j] + 1 - (total - dno);
				return [j, daf + offsetOf(j)];
			}
		}
		return [0, 2]; // Unreachable.
	}
}
