// Stub app for the layout-test build (see tools/layout/layout.jungle). Not shipped.
import Toybox.Lang;
using Toybox.Application as App;
using Toybox.WatchUi as Ui;

// Globals the Shabbat drawing code reads from the host face.
var gThemeColour = null;
var gMonoLightColour = null;

class LayoutApp extends App.AppBase {
	function initialize() {
		AppBase.initialize();
	}

	function getInitialView() {
		return [new Ui.WatchFace()];
	}

	// The host face provides this (12/24 h aware); a fixed 12-hour format is the widest case.
	function getFormattedTime(hour as Number, min as Number) as Dictionary {
		var h = hour % 12;
		return {:hour => (h == 0) ? 12 : h, :min => min.format("%02d"), :amPm => (hour >= 12) ? "p" : "a"};
	}
}
