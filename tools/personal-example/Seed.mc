// Example preset settings for a personal build (see tools/personal.jungle).
// Keys are property ids from resources/settings/properties.xml.
// Bump SeedVersion to write the settings again (it overwrites what is on the watch).
import Toybox.Lang;

function kodeshSeedSettings() as Dictionary {
	return {
		"SeedVersion" => 1,
		// Shabbat face
		"KodeshShemaOpinion" => 0,   // 0 GRA, 1 MGA
		"KodeshExitMethod" => 0,     // 0 = 8.5 degrees
		"KodeshShowSeconds" => true,
		"KodeshCity" => 10,          // 10 = custom lat/lon below
		"KodeshLat" => 31.778,
		"KodeshLon" => 35.2354,
		// Crystal
		"MoveBarStyle" => 1          // 0 all segments, 1 filled only, 2 hidden
	};
}
