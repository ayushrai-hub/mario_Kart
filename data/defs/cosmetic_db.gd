class_name CosmeticDB
extends RefCounted

const DECALS := [
	{"id": "decal_stripes", "name": "Twin Stripes"},
	{"id": "decal_chevron", "name": "Chevron Rush"},
	{"id": "decal_bolt", "name": "Static Bolt"},
	{"id": "decal_starburst", "name": "Starburst"},
	{"id": "decal_hexgrid", "name": "Hex Grid"},
	{"id": "decal_circuit", "name": "Circuit Trace"},
	{"id": "decal_flame_edge", "name": "Flame Edge"},
	{"id": "decal_wave", "name": "Long Wave"},
	{"id": "decal_target", "name": "Bullseye"},
	{"id": "decal_arrow_up", "name": "Onward Arrow"},
	{"id": "decal_zigzag", "name": "Zig Zag"},
	{"id": "decal_diamond_plate", "name": "Diamond Plate"},
	{"id": "decal_sunburst", "name": "Sunburst"},
	{"id": "decal_comet", "name": "Comet Trail"},
	{"id": "decal_leaf", "name": "Meadow Leaf"},
	{"id": "decal_gear", "name": "Gear Mark"},
	{"id": "decal_lightning", "name": "Fork Lightning"},
	{"id": "decal_checkers", "name": "Finish Checkers"},
	{"id": "decal_halo", "name": "Halo Ring"},
	{"id": "decal_vortex", "name": "Vortex Swirl"},
	{"id": "decal_orbit", "name": "Orbit Lines"},
	{"id": "decal_shard", "name": "Shard Cluster"},
	{"id": "decal_ribbon", "name": "Ribbon Loop"},
	{"id": "decal_pixel", "name": "Pixel Pack"}
]

const PAINTS := [
	{"id": "paint_sunburst", "name": "Sunburst", "main": "#ffb454", "secondary": "#eef2ff", "accent": "#3d8bff"},
	{"id": "paint_oceanic", "name": "Oceanic", "main": "#2e86c1", "secondary": "#d6eaf8", "accent": "#f7dc6f"},
	{"id": "paint_ember", "name": "Ember", "main": "#c0392b", "secondary": "#f9e79f", "accent": "#1c2833"},
	{"id": "paint_forest", "name": "Forest", "main": "#1e8449", "secondary": "#eaeded", "accent": "#f39c12"},
	{"id": "paint_violet_dusk", "name": "Violet Dusk", "main": "#7d3c98", "secondary": "#f4ecf7", "accent": "#48c9b0"},
	{"id": "paint_arctic", "name": "Arctic", "main": "#eaf4fb", "secondary": "#5dade2", "accent": "#17202a"},
	{"id": "paint_sandstorm", "name": "Sandstorm", "main": "#d4ac0d", "secondary": "#fdf2d0", "accent": "#7b241c"},
	{"id": "paint_midnight", "name": "Midnight", "main": "#17202a", "secondary": "#85c1e9", "accent": "#ff7f50"},
	{"id": "paint_candy", "name": "Candy Pop", "main": "#ff6fa5", "secondary": "#fff5fa", "accent": "#5cd6c0"},
	{"id": "paint_rust", "name": "Yard Rust", "main": "#a0522d", "secondary": "#e8d8c3", "accent": "#34495e"},
	{"id": "paint_aurora", "name": "Aurora", "main": "#27ae60", "secondary": "#8e44ad", "accent": "#f1c40f"},
	{"id": "paint_mono", "name": "Monochrome", "main": "#2c313a", "secondary": "#babfc7", "accent": "#ffffff"}
]

const HORNS := [
	{"id": "horn_happy", "name": "Happy Beep", "sfx": "horn_happy"},
	{"id": "horn_classic", "name": "Classic Ooga", "sfx": "horn_classic"},
	{"id": "horn_bike", "name": "Metro Bell", "sfx": "horn_bike"},
	{"id": "horn_ship", "name": "Harbour Horn", "sfx": "horn_ship"},
	{"id": "horn_chirp", "name": "Chirp", "sfx": "horn_chirp"},
	{"id": "horn_klaxon", "name": "Klaxon", "sfx": "horn_klaxon"},
	{"id": "horn_melody", "name": "Little Melody", "sfx": "horn_melody"},
	{"id": "horn_deep", "name": "Deep Bellow", "sfx": "horn_deep"}
]

const TRAILS := [
	{"id": "trail_sparks", "name": "Sparks", "color": "#ffd166"},
	{"id": "trail_surge_stream", "name": "Surge Stream", "color": "#59d6ff"},
	{"id": "trail_plasma_ribbon", "name": "Plasma Ribbon", "color": "#b388ff"},
	{"id": "trail_bubble_pop", "name": "Bubble Pop", "color": "#7ae582"},
	{"id": "trail_stardust", "name": "Stardust", "color": "#fff1b8"},
	{"id": "trail_oil_gleam", "name": "Oil Gleam", "color": "#9aa3ad"}
]

const HEAD_ACCESSORIES := [
	{"id": "none", "name": "None"},
	{"id": "ha_cap", "name": "Courier Cap"},
	{"id": "ha_goggles", "name": "Wind Goggles"},
	{"id": "ha_antenna", "name": "Antenna Ball"},
	{"id": "ha_flower", "name": "Meadow Bloom"},
	{"id": "ha_headband", "name": "Race Headband"},
	{"id": "ha_helmet_fin", "name": "Helmet Fin"},
	{"id": "ha_satellite", "name": "Mini Dish"}
]

const VICTORY_POSES := ["Fist Pump", "Victory Spin", "Cool Nod"]

static func get_decal(id: String) -> Dictionary:
	for d in DECALS:
		if d["id"] == id:
			return d
	return DECALS[0]

static func get_paint(id: String) -> Dictionary:
	for p in PAINTS:
		if p["id"] == id:
			return p
	return PAINTS[0]
