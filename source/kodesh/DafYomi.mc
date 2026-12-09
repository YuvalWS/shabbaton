// Crystal Kodesh - Daf Yomi (Bavli), computed locally.
// Same scheme as Hebcal: each masechet covers dafim 2..N, a cycle is 2711 days.
// Copyright (C) 2026 Crystal Kodesh contributors. GPL-3.0-or-later.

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
				// Kinnim, Tamid and Middot continue Meilah's pagination.
				if (j == 36) { daf += 21; }
				else if (j == 37) { daf += 24; }
				else if (j == 38) { daf += 32; }
				return [j, daf];
			}
		}
		return [0, 2]; // Unreachable.
	}
}
