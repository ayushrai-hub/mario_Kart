class_name TrackLibrary
extends RefCounted

const SCORING_TABLE := [15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

static func build_all() -> Array:
	var defs: Array = []
	defs.append(_meadowrise())
	defs.append(_copperport())
	defs.append(_sunstone())
	defs.append(_neon_junction())
	defs.append(_glacier())
	defs.append(_verdant_vaults())
	defs.append(_clockwork_carnival())
	defs.append(_stormwall())
	defs.append(_emberworks())
	defs.append(_cloudspire())
	defs.append(_aurora())
	defs.append(_eclipse_relay())
	return defs

static func build_arenas() -> Array:
	var defs: Array = []
	defs.append(_gearbox_yard())
	defs.append(_sky_garden())
	defs.append(_reactor_ring())
	return defs

static func build_drive_park() -> TrackDef:
	var t := _base("drive_park", "Drive Park", "A compact practice district with a test oval, drift circle, ramps, rails and item ranges.", "", "park", 1)
	t.theme = "park"
	t.is_free_hub = true
	t.points = TrackDef.generated_loop(95.0, 0.12, 2, 77, 1.5)
	t.base_width = 16.0
	t.reverse_ok = false
	t.mirror_ok = false
	t.boost_pads = [{"t": 0.12}, {"t": 0.45}, {"t": 0.78}]
	t.ramps = [{"t": 0.3}, {"t": 0.62}]
	t.rails = [{"t": 0.5, "len": 0.06}]
	t.wall_drives = [{"t": 0.85, "len": 0.05}]
	t.portals = [
		{"track": "meadowrise", "t": 0.02},
		{"track": "copperport", "t": 0.27},
		{"track": "sunstone", "t": 0.52},
		{"track": "neon_junction", "t": 0.72}
	]
	t.prop_seed = 770
	return t

static func get_track(id: String) -> TrackDef:
	for d in build_all():
		if d.id == id:
			return d
	if id == "drive_park":
		return build_drive_park()
	for a in build_arenas():
		if a.id == id:
			return a
	return build_all()[0]

static func find(id: String) -> TrackDef:
	return get_track(id)

static func _base(id: String, name_: String, desc: String, tour: String, theme: String, difficulty: int) -> TrackDef:
	var t := TrackDef.new()
	t.id = id
	t.display_name = name_
	t.description = desc
	t.tour = tour
	t.theme = theme
	t.difficulty = difficulty
	t.target_laps = {"0": str(58 + difficulty * 11).to_float(), "1": str(53 + difficulty * 10).to_float(), "2": str(49 + difficulty * 9).to_float()}
	return t

static func _meadowrise() -> TrackDef:
	var t := _base("meadowrise", "Meadowrise Circuit", "Rolling farmland, wind wheels and a forgiving wooden bridge over the stream.", "discovery", "meadow", 1)
	t.points = TrackDef.generated_loop(150.0, 0.14, 3, 101, 4.0)
	t.base_width = 15.0
	t.boost_pads = [{"t": 0.18}, {"t": 0.55}]
	t.ramps = [{"t": 0.42}]
	t.bridges = [{"t": 0.68, "len": 0.05}]
	t.water_zones = [{"t": 0.66, "len": 0.09}]
	t.shortcuts = [{"entry_t": 0.30, "exit_t": 0.38, "risk": "Narrow field lane; slow grass entry."}]
	t.hazards = [{"type": "wind_wheel", "t": 0.2, "period": 9.0}, {"type": "hay_bale", "t": 0.75, "period": 12.0}]
	t.surface_zones = [{"surface": "dirt", "t0": 0.31, "t1": 0.37}]
	t.weathers = ["clear", "cloudy"]
	t.times = ["day", "sunset"]
	t.prop_seed = 101
	return t

static func _copperport() -> TrackDef:
	var t := _base("copperport", "Copperport Run", "Working harbour bends, container lanes and wet dock metal under the crane line.", "discovery", "harbour", 2)
	t.points = TrackDef.generated_loop(135.0, 0.18, 4, 202, 2.0)
	t.base_width = 13.0
	t.boost_pads = [{"t": 0.08}, {"t": 0.48}, {"t": 0.83}]
	t.ramps = [{"t": 0.36}]
	t.shortcuts = [{"entry_t": 0.55, "exit_t": 0.64, "risk": "Container-top ramp; miss it and swim."}]
	t.hazards = [{"type": "crane_crossing", "t": 0.22, "period": 14.0}, {"type": "cargo_slide", "t": 0.6, "period": 11.0}]
	t.surface_zones = [
		{"surface": "metal", "t0": 0.05, "t1": 0.18},
		{"surface": "shallow_water", "t0": 0.44, "t1": 0.52},
		{"surface": "metal", "t0": 0.86, "t1": 0.94}
	]
	t.weathers = ["clear", "cloudy", "rain"]
	t.times = ["day", "dawn"]
	t.prop_seed = 202
	return t

static func _sunstone() -> TrackDef:
	var t := _base("sunstone", "Sunstone Canyon", "Banked red-stone sweepers, a rock tunnel and a narrow cave shortcut.", "discovery", "canyon", 3)
	t.points = TrackDef.generated_loop(120.0, 0.18, 4, 303, 4.5)
	t.base_width = 12.0
	t.banking = 0.45
	t.boost_pads = [{"t": 0.26}, {"t": 0.71}]
	t.tunnels = [{"t": 0.33, "len": 0.07}]
	t.wall_drives = [{"t": 0.58, "len": 0.06}]
	t.shortcuts = [{"entry_t": 0.78, "exit_t": 0.88, "risk": "Tight cave; walls are close."}]
	t.hazards = [{"type": "rockfall", "t": 0.4, "period": 13.0}, {"type": "dust_gust", "t": 0.65, "period": 8.0}]
	t.surface_zones = [
		{"surface": "sand", "t0": 0.47, "t1": 0.56},
		{"surface": "hi_grip", "t0": 0.9, "t1": 0.96}
	]
	t.weathers = ["clear", "sand_gust"]
	t.times = ["day", "sunset"]
	t.prop_seed = 303
	return t

static func _neon_junction() -> TrackDef:
	var t := _base("neon_junction", "Neon Junction", "Night boulevard, transit crossing, rooftop parking and a lit underpass split.", "discovery", "neon_city", 3)
	t.points = TrackDef.generated_loop(128.0, 0.18, 4, 404, 3.5)
	t.base_width = 13.5
	t.boost_pads = [{"t": 0.15}, {"t": 0.5}, {"t": 0.87}]
	t.ramps = [{"t": 0.28}]
	t.tunnels = [{"t": 0.62, "len": 0.06}]
	t.shortcuts = [{"entry_t": 0.24, "exit_t": 0.34, "risk": "Rooftop hop; service alley return is tight."}]
	t.hazards = [{"type": "transit_train", "t": 0.18, "period": 10.0}, {"type": "gate_shutter", "t": 0.74, "period": 9.0}]
	t.surface_zones = [{"surface": "metal", "t0": 0.6, "t1": 0.7}]
	t.weathers = ["clear", "rain"]
	t.times = ["night"]
	t.prop_seed = 404
	return t

static func _glacier() -> TrackDef:
	var t := _base("glacier", "Glacier Switchback", "Snowy alpine switchbacks, an ice cave and a frozen lake straight.", "adventure", "glacier", 3)
	t.points = TrackDef.generated_loop(125.0, 0.1, 3, 505, 3.0)
	t.base_width = 12.5
	t.boost_pads = [{"t": 0.32}, {"t": 0.69}]
	t.tunnels = [{"t": 0.25, "len": 0.06}]
	t.shortcuts = [{"entry_t": 0.5, "exit_t": 0.58, "risk": "Heated melt lane; refreezes fast."}]
	t.hazards = [{"type": "ice_crack", "t": 0.55, "period": 12.0}, {"type": "cross_wind", "t": 0.8, "period": 7.0}]
	t.surface_zones = [
		{"surface": "snow", "t0": 0.0, "t1": 0.3},
		{"surface": "ice", "t0": 0.45, "t1": 0.62},
		{"surface": "metal", "t0": 0.63, "t1": 0.72},
		{"surface": "snow", "t0": 0.72, "t1": 1.0}
	]
	t.weathers = ["snow", "cloudy", "polar_night"]
	t.times = ["day", "dawn", "night"]
	t.prop_seed = 505
	return t

static func _verdant_vaults() -> TrackDef:
	var t := _base("verdant_vaults", "Verdant Vaults", "Overgrown ruins, turbine hall and a suspended bridge behind the vine gate.", "adventure", "ruins", 3)
	t.points = TrackDef.generated_loop(130.0, 0.18, 4, 606, 4.5)
	t.base_width = 12.0
	t.boost_pads = [{"t": 0.21}, {"t": 0.58}]
	t.bridges = [{"t": 0.36, "len": 0.07}]
	t.water_zones = [{"t": 0.12, "len": 0.06}]
	t.shortcuts = [{"entry_t": 0.66, "exit_t": 0.76, "risk": "Temple two-route; collapsing tiles inside."}]
	t.hazards = [{"type": "log_swing", "t": 0.3, "period": 8.0}, {"type": "vine_gate", "t": 0.67, "period": 10.0}, {"type": "tile_collapse", "t": 0.84, "period": 15.0}]
	t.surface_zones = [{"surface": "shallow_water", "t0": 0.11, "t1": 0.17}, {"surface": "dirt", "t0": 0.42, "t1": 0.5}]
	t.weathers = ["rain", "cloudy"]
	t.times = ["day", "dawn"]
	t.prop_seed = 606
	return t

static func _clockwork_carnival() -> TrackDef:
	var t := _base("clockwork_carnival", "Clockwork Carnival", "Rotating platforms, spring ramps and the clock tower funhouse.", "adventure", "carnival", 4)
	t.points = TrackDef.generated_loop(115.0, 0.18, 4, 707, 4.0)
	t.base_width = 11.5
	t.boost_pads = [{"t": 0.11}, {"t": 0.44}, {"t": 0.79}]
	t.ramps = [{"t": 0.23}, {"t": 0.57}, {"t": 0.91}]
	t.shortcuts = [{"entry_t": 0.38, "exit_t": 0.46, "risk": "Timed rotating gate; wait for the gap."}]
	t.hazards = [{"type": "rotor_arm", "t": 0.39, "period": 6.0}, {"type": "bumper_row", "t": 0.52, "period": 5.0}, {"type": "parade_float", "t": 0.68, "period": 12.0}]
	t.surface_zones = [{"surface": "hi_grip", "t0": 0.2, "t1": 0.28}, {"surface": "metal", "t0": 0.5, "t1": 0.6}]
	t.weathers = ["clear", "cloudy"]
	t.times = ["sunset", "night"]
	t.prop_seed = 707
	return t

static func _stormwall() -> TrackDef:
	var t := _base("stormwall", "Stormwall Dam", "Dam crest in a storm: turbine tunnel, spillway crossing and closing barriers.", "adventure", "dam", 4)
	t.points = TrackDef.generated_loop(140.0, 0.16, 3, 808, 4.5)
	t.base_width = 12.5
	t.boost_pads = [{"t": 0.17}, {"t": 0.53}, {"t": 0.85}]
	t.tunnels = [{"t": 0.29, "len": 0.08}]
	t.water_zones = [{"t": 0.6, "len": 0.08}]
	t.shortcuts = [{"entry_t": 0.71, "exit_t": 0.8, "risk": "Lower service route; floods during release."}]
	t.hazards = [{"type": "water_release", "t": 0.59, "period": 20.0}, {"type": "maintenance_barrier", "t": 0.76, "period": 9.0}, {"type": "turbine_gust", "t": 0.33, "period": 7.0}]
	t.surface_zones = [{"surface": "metal", "t0": 0.28, "t1": 0.38}, {"surface": "shallow_water", "t0": 0.59, "t1": 0.68}]
	t.weathers = ["storm", "rain"]
	t.times = ["day", "dawn"]
	t.prop_seed = 808
	return t

static func _emberworks() -> TrackDef:
	var t := _base("emberworks", "Emberworks Foundry", "Conveyor routes, cooling chamber and a magnetic wall through the smelting hall.", "apex", "foundry", 4)
	t.points = TrackDef.generated_loop(122.0, 0.18, 4, 909, 4.5)
	t.base_width = 11.5
	t.banking = 0.35
	t.boost_pads = [{"t": 0.14}, {"t": 0.47}, {"t": 0.81}]
	t.wall_drives = [{"t": 0.36, "len": 0.07}]
	t.ramps = [{"t": 0.63}]
	t.shortcuts = [{"entry_t": 0.24, "exit_t": 0.32, "risk": "Cooling channel hop; heat vents flank it."}]
	t.hazards = [{"type": "furnace_door", "t": 0.2, "period": 8.0}, {"type": "heat_vent", "t": 0.27, "period": 4.0}, {"type": "press_row", "t": 0.55, "period": 6.0}, {"type": "conveyor_flip", "t": 0.7, "period": 11.0}]
	t.surface_zones = [{"surface": "metal", "t0": 0.0, "t1": 0.4}, {"surface": "boost_surface", "t0": 0.46, "t1": 0.49}, {"surface": "magnetic_wall", "t0": 0.36, "t1": 0.43}]
	t.weathers = ["clear"]
	t.times = ["night"]
	t.reverse_ok = true
	t.prop_seed = 909
	return t

static func _cloudspire() -> TrackDef:
	var t := _base("cloudspire", "Cloudspire Causeway", "Floating research platforms, wind tunnels and a rail-grind between clouds.", "apex", "sky", 5)
	t.points = TrackDef.generated_loop(118.0, 0.18, 4, 111, 4.5)
	t.base_width = 11.0
	t.boost_pads = [{"t": 0.09}, {"t": 0.41}, {"t": 0.66}, {"t": 0.9}]
	t.rails = [{"t": 0.3, "len": 0.05}, {"t": 0.73, "len": 0.04}]
	t.ramps = [{"t": 0.2}, {"t": 0.58}]
	t.shortcuts = [{"entry_t": 0.48, "exit_t": 0.56, "risk": "Wind tunnel leap; long air control needed."}]
	t.hazards = [{"type": "cross_wind", "t": 0.25, "period": 6.0}, {"type": "moving_bridge", "t": 0.62, "period": 10.0}, {"type": "ion_gust", "t": 0.85, "period": 8.0}]
	t.surface_zones = [{"surface": "metal", "t0": 0.0, "t1": 1.0}]
	t.weathers = ["clear", "cloudy", "storm"]
	t.times = ["day", "sunset", "dawn"]
	t.prop_seed = 111
	return t

static func _aurora() -> TrackDef:
	var t := _base("aurora", "Aurora Observatory", "Polar-night observatory: telescope ring road, ice dome bank and snowfield gusts.", "apex", "aurora_polar", 5)
	t.points = TrackDef.generated_loop(132.0, 0.18, 4, 121, 4.0)
	t.base_width = 12.0
	t.banking = 0.4
	t.boost_pads = [{"t": 0.19}, {"t": 0.52}, {"t": 0.83}]
	t.tunnels = [{"t": 0.4, "len": 0.05}]
	t.shortcuts = [{"entry_t": 0.64, "exit_t": 0.72, "risk": "Alignment corridor rotates shut."}]
	t.hazards = [{"type": "telescope_sweep", "t": 0.42, "period": 16.0}, {"type": "dome_shutter", "t": 0.66, "period": 12.0}, {"type": "snow_gust", "t": 0.88, "period": 7.0}]
	t.surface_zones = [
		{"surface": "snow", "t0": 0.0, "t1": 0.22},
		{"surface": "ice", "t0": 0.5, "t1": 0.6},
		{"surface": "metal", "t0": 0.61, "t1": 0.78}
	]
	t.weathers = ["polar_night", "snow"]
	t.times = ["night"]
	t.prop_seed = 121
	return t

static func _eclipse_relay() -> TrackDef:
	var t := _base("eclipse_relay", "Eclipse Relay", "Orbital finale: rotating ring road, solar arrays and a low-gravity descent.", "apex", "orbital", 5)
	t.points = TrackDef.generated_loop(126.0, 0.18, 4, 131, 4.5)
	t.base_width = 11.5
	t.boost_pads = [{"t": 0.07}, {"t": 0.31}, {"t": 0.56}, {"t": 0.82}]
	t.wall_drives = [{"t": 0.18, "len": 0.05}, {"t": 0.68, "len": 0.04}]
	t.rails = [{"t": 0.44, "len": 0.04}]
	t.ramps = [{"t": 0.5}]
	t.shortcuts = [{"entry_t": 0.36, "exit_t": 0.43, "risk": "Solar array gap; low gravity exaggerates errors."}]
	t.hazards = [{"type": "ring_rotate", "t": 0.15, "period": 14.0}, {"type": "cargo_shutter", "t": 0.61, "period": 9.0}, {"type": "energy_pulse", "t": 0.9, "period": 6.0}]
	t.surface_zones = [{"surface": "metal", "t0": 0.0, "t1": 1.0}]
	t.weathers = ["orbital_exterior"]
	t.times = ["night"]
	t.prop_seed = 131
	return t

static func _gearbox_yard() -> TrackDef:
	var t := TrackDef.new()
	t.id = "gearbox_yard"
	t.display_name = "Gearbox Yard"
	t.description = "Scrapyard arena with multi-level ramps and one slow, loudly signposted crusher."
	t.is_arena = true
	t.arena_shape = "yard"
	t.theme = "harbour"
	t.closed = false
	t.base_width = 60.0
	t.prop_seed = 210
	t.gate_count = 8
	t.weathers = ["clear", "cloudy"]
	t.times = ["day", "sunset"]
	return t

static func _sky_garden() -> TrackDef:
	var t := TrackDef.new()
	t.id = "sky_garden"
	t.display_name = "Sky Garden"
	t.description = "Rooftop botanical test facility with circular lanes and regenerating hedges."
	t.is_arena = true
	t.arena_shape = "garden"
	t.theme = "neon_city"
	t.closed = false
	t.base_width = 55.0
	t.prop_seed = 220
	t.gate_count = 8
	t.weathers = ["clear", "rain"]
	t.times = ["day", "sunset"]
	return t

static func _reactor_ring() -> TrackDef:
	var t := TrackDef.new()
	t.id = "reactor_ring"
	t.display_name = "Reactor Ring"
	t.description = "Symmetrical energy-research ring built for readable competitive play."
	t.is_arena = true
	t.arena_shape = "reactor"
	t.theme = "orbital"
	t.closed = false
	t.base_width = 58.0
	t.prop_seed = 230
	t.gate_count = 8
	t.weathers = ["orbital_exterior"]
	t.times = ["night"]
	return t

static func tours() -> Array:
	return [
		{"id": "discovery", "name": "Discovery Tour", "tracks": ["meadowrise", "copperport", "sunstone", "neon_junction"], "medal_points": {"bronze": 30, "silver": 38, "gold": 44}},
		{"id": "adventure", "name": "Adventure Tour", "tracks": ["glacier", "verdant_vaults", "clockwork_carnival", "stormwall"], "medal_points": {"bronze": 30, "silver": 38, "gold": 44}},
		{"id": "apex", "name": "Apex Tour", "tracks": ["emberworks", "cloudspire", "aurora", "eclipse_relay"], "medal_points": {"bronze": 28, "silver": 36, "gold": 43}}
	]

static func licences() -> Array:
	return [
		{"id": "lic_throttle", "name": "Throttle Control", "instr": "Reach the final gate as fast as you can without hitting the barrier walls.", "type": "time_to_finish", "track": "meadowrise", "bronze": 26.0, "silver": 23.0, "gold": 20.5},
		{"id": "lic_cornering", "name": "Clean Corners", "instr": "Complete the lap staying on the road. Off-road time adds penalties.", "type": "lap_clean", "track": "meadowrise", "bronze": 80.0, "silver": 72.0, "gold": 65.0},
		{"id": "lic_spark", "name": "Spark Drift", "instr": "Hold drifts to earn Spark-tier boosts. Score 3 Sparks within two laps.", "type": "drift_count", "tier": 0, "target": 3, "track": "copperport", "bronze": 120.0, "silver": 100.0, "gold": 85.0},
		{"id": "lic_surge", "name": "Surge Drift", "instr": "Sustain longer drifts to reach Surge tier four times.", "type": "drift_count", "tier": 1, "target": 4, "track": "sunstone", "bronze": 140.0, "silver": 120.0, "gold": 105.0},
		{"id": "lic_start", "name": "Launch Timing", "instr": "Hit the start-boost window three times from a standing grid.", "type": "start_boost", "target": 3, "track": "meadowrise", "bronze": 60.0, "silver": 45.0, "gold": 35.0},
		{"id": "lic_trick", "name": "Air Craft", "instr": "Land 3 ramp tricks cleanly for landing boosts.", "type": "trick_count", "target": 3, "track": "copperport", "bronze": 110.0, "silver": 90.0, "gold": 75.0},
		{"id": "lic_shortcut", "name": "Shortcut Discipline", "instr": "Use the marked shortcut while passing every checkpoint in order.", "type": "shortcut_use", "target": 2, "track": "sunstone", "bronze": 100.0, "silver": 85.0, "gold": 72.0},
		{"id": "lic_defense", "name": "Item Defence", "instr": "Cross the sector while dodging incoming wisps. Shields help.", "type": "survive_hits", "max_hits": 2, "track": "neon_junction", "bronze": 90.0, "silver": 75.0, "gold": 62.0}
	]
