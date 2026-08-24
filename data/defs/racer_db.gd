class_name RacerDB
extends RefCounted

const RACERS := {
	"pip": {
		"name": "Pip", "role": "Compact courier robot",
		"bio": "Rebuilt from a parcel drone, Pip delivers anything, anywhere, at any speed. Small frame, huge enthusiasm.",
		"stats": {"weight": 3, "handling": 8, "drift_control": 8, "recovery": 6, "aerial": 8, "item_eff": 6},
		"palette_base": "#59d6ff", "body_scale": Vector3(0.86, 0.84, 0.92),
		"head_style": "visor_dome", "variants": ["Courier Blue", "Express Red", "Night Shift"]
	},
	"kest": {
		"name": "Kest", "role": "Wind-suit test pilot",
		"bio": "Kest flies before falling and lands after everyone else. The wind-suit was built for karts nobody thought could jump.",
		"stats": {"weight": 4, "handling": 7, "drift_control": 7, "recovery": 5, "aerial": 9, "item_eff": 5},
		"palette_base": "#f2e9dc", "body_scale": Vector3(0.92, 0.94, 0.96),
		"head_style": "wind_hood", "variants": ["Gale White", "Storm Amber", "Testbed Grey"]
	},
	"lyra": {
		"name": "Lyra", "role": "Celestial mechanic",
		"bio": "Lyra tunes engines by starlight and swears the constellations hum in key. Balanced, precise, quietly competitive.",
		"stats": {"weight": 5, "handling": 7, "drift_control": 7, "recovery": 7, "aerial": 6, "item_eff": 6},
		"palette_base": "#b39ddb", "body_scale": Vector3(1.0, 1.0, 1.0),
		"head_style": "star_cap", "variants": ["Nebula Violet", "Observatory Navy", "Solar Gold"]
	},
	"rook": {
		"name": "Rook", "role": "Scrapyard engineer",
		"bio": "If it breaks, Rook fixes it. If it cannot break, Rook takes it apart anyway to see why.",
		"stats": {"weight": 6, "handling": 6, "drift_control": 6, "recovery": 8, "aerial": 5, "item_eff": 6},
		"palette_base": "#e07a3f", "body_scale": Vector3(1.05, 1.02, 1.04),
		"head_style": "weld_mask", "variants": ["Foundry Orange", "Oxide Green", "Chrome Salvage"]
	},
	"sable": {
		"name": "Sable", "role": "Nocturnal navigator",
		"bio": "Sable maps roads nobody uses and wins corners nobody expects. Drift is less a technique than a habitat.",
		"stats": {"weight": 5, "handling": 6, "drift_control": 9, "recovery": 6, "aerial": 5, "item_eff": 6},
		"palette_base": "#37415c", "body_scale": Vector3(0.98, 0.97, 1.0),
		"head_style": "moon_cloak", "variants": ["Dusk Indigo", "Lantern Cream", "Eclipse Black"]
	},
	"bramble": {
		"name": "Bramble", "role": "Moss-covered guardian",
		"bio": "Older than the meadow roads and twice as patient. Bramble grips the earth like a promise.",
		"stats": {"weight": 8, "handling": 5, "drift_control": 5, "recovery": 7, "aerial": 3, "item_eff": 6},
		"palette_base": "#6da34d", "body_scale": Vector3(1.12, 1.1, 1.1),
		"head_style": "moss_crown", "variants": ["Meadow Moss", "Fern Frost", "Autumn Rust"]
	},
	"morrow": {
		"name": "Morrow", "role": "Stone sentinel",
		"bio": "Carved as a gatekeeper, reactivated as a racer. Morrow does not flinch. Morrow does not hurry either.",
		"stats": {"weight": 9, "handling": 4, "drift_control": 4, "recovery": 8, "aerial": 2, "item_eff": 7},
		"palette_base": "#9aa3ad", "body_scale": Vector3(1.18, 1.16, 1.14),
		"head_style": "stone_brow", "variants": ["Granite Grey", "Basalt Night", "Sandstone Warm"]
	},
	"tundra": {
		"name": "Tundra", "role": "Polar exploration automaton",
		"bio": "Built for whiteouts and switched to raceways. Tundra treats every shoulder of the road as optional terrain.",
		"stats": {"weight": 8, "handling": 5, "drift_control": 5, "recovery": 6, "aerial": 4, "item_eff": 7},
		"palette_base": "#dff1f7", "body_scale": Vector3(1.1, 1.08, 1.08),
		"head_style": "arctic_lamp", "variants": ["Glacier White", "Signal Orange", "Deep Ice"]
	}
}

static func get_racer(id: String) -> Dictionary:
	return RACERS.get(id, RACERS["pip"])

static func all() -> Dictionary:
	return RACERS

static func stat_budget_ok() -> bool:
	for id in RACERS.keys():
		var stats: Dictionary = RACERS[id]["stats"]
		var total := 0
		for v in stats.values():
			total += int(v)
			if int(v) < 1 or int(v) > 9:
				return false
		if total < 32 or total > 40:
			return false
	return true
