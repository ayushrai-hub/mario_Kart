class_name ChassisDB
extends RefCounted

const CHASSIS := {
	"zipline": {"name": "Zipline", "class_type": "light", "desc": "Featherweight courier frame that changes direction like a thought.", "stats": {"top_speed": 5, "accel": 8, "steer": 9, "drift_stability": 5, "grip": 6, "weight": 2, "boost_eff": 7, "offroad": 4}},
	"sparrow_gt": {"name": "Sparrow GT", "class_type": "light", "desc": "Club-racing favourite with playful balance and quick rotation.", "stats": {"top_speed": 6, "accel": 7, "steer": 8, "drift_stability": 7, "grip": 5, "weight": 3, "boost_eff": 7, "offroad": 3}},
	"pulse_pod": {"name": "Pulse Pod", "class_type": "light", "desc": "Energy-efficient bubble pod; launches out of corners.", "stats": {"top_speed": 4, "accel": 9, "steer": 8, "drift_stability": 6, "grip": 7, "weight": 2, "boost_eff": 8, "offroad": 2}},
	"alley_bug": {"name": "Alley Bug", "class_type": "light", "desc": "Scrappy city sprinter that shrugs off curbs and walls.", "stats": {"top_speed": 5, "accel": 8, "steer": 7, "drift_stability": 5, "grip": 7, "weight": 3, "boost_eff": 6, "offroad": 5}},
	"meridian": {"name": "Meridian", "class_type": "balanced", "desc": "The benchmark all-rounder. Honest, capable, everywhere.", "stats": {"top_speed": 6, "accel": 6, "steer": 7, "drift_stability": 7, "grip": 7, "weight": 5, "boost_eff": 5, "offroad": 3}},
	"copperback": {"name": "Copperback", "class_type": "balanced", "desc": "Warm-running touring chassis with dependable traction.", "stats": {"top_speed": 7, "accel": 6, "steer": 6, "drift_stability": 6, "grip": 7, "weight": 6, "boost_eff": 5, "offroad": 3}},
	"driftwing": {"name": "Driftwing", "class_type": "balanced", "desc": "Tuned slide specialist; holds angles other karts dream about.", "stats": {"top_speed": 6, "accel": 6, "steer": 6, "drift_stability": 9, "grip": 5, "weight": 4, "boost_eff": 7, "offroad": 3}},
	"trailforge": {"name": "Trailforge", "class_type": "balanced", "desc": "Expedition-grade middleweight built for mixed surfaces.", "stats": {"top_speed": 7, "accel": 5, "steer": 6, "drift_stability": 6, "grip": 8, "weight": 6, "boost_eff": 4, "offroad": 4}},
	"bastion": {"name": "Bastion", "class_type": "heavy", "desc": "Armoured comfort tourer. Corners arrive eventually, decisively.", "stats": {"top_speed": 8, "accel": 4, "steer": 5, "drift_stability": 6, "grip": 8, "weight": 8, "boost_eff": 4, "offroad": 3}},
	"ironclad": {"name": "Ironclad", "class_type": "heavy", "desc": "Industrial hauler turned podium hunter through sheer mass.", "stats": {"top_speed": 8, "accel": 5, "steer": 4, "drift_stability": 5, "grip": 8, "weight": 9, "boost_eff": 3, "offroad": 2}},
	"thunder_mule": {"name": "Thunder Mule", "class_type": "heavy", "desc": "Stubborn, loud, surprisingly quick in a straight line.", "stats": {"top_speed": 8, "accel": 6, "steer": 4, "drift_stability": 5, "grip": 7, "weight": 8, "boost_eff": 4, "offroad": 4}},
	"atlas_six": {"name": "Atlas Six", "class_type": "heavy", "desc": "Flagship six-wheel flagship platform. The horizon arrives faster.", "stats": {"top_speed": 9, "accel": 5, "steer": 4, "drift_stability": 5, "grip": 7, "weight": 9, "boost_eff": 3, "offroad": 4}}
}

const ENGINES := {
	"e_civic_flow": {"name": "Civic Flow", "desc": "Reliable stock module.", "mods": {"accel": 0.0, "boost_eff": 0.0, "top_speed": 0.0, "grip": 0.0, "steer": 0.0}},
	"e_torque_barrel": {"name": "Torque Barrel", "desc": "Low-end punch for short straights.", "mods": {"accel": 1.2, "boost_eff": -0.4, "top_speed": -0.2, "grip": 0.2, "steer": 0.0}},
	"e_whisper_jet": {"name": "Whisper Jet", "desc": "Silent spool, crisp response.", "mods": {"accel": 0.4, "boost_eff": 0.2, "top_speed": -0.4, "grip": 0.0, "steer": 0.8}},
	"e_pulse_core": {"name": "Pulse Core", "desc": "Boost-hungry capacitor drive.", "mods": {"accel": -0.6, "boost_eff": 1.4, "top_speed": 0.0, "grip": 0.0, "steer": 0.0}},
	"e_vulcan_stack": {"name": "Vulcan Stack", "desc": "Top-end monster that runs warm.", "mods": {"accel": -0.4, "boost_eff": 0.0, "top_speed": 1.4, "grip": -0.6, "steer": -0.2}},
	"e_aurora_drive": {"name": "Aurora Drive", "desc": "Experimental field rotor; gentle gains across the board.", "mods": {"accel": 0.5, "boost_eff": 0.5, "top_speed": 0.5, "grip": 0.3, "steer": 0.3}}
}

const TYRES := {
	"t_allroad": {"name": "Allroad Compound", "desc": "Balanced tread for any tarmac.", "mods": {"grip": 0.0, "drift": 0.0}, "surface_relief": ""},
	"t_slickfire": {"name": "Slickfire", "desc": "Fast dry-line rubber with nervous edges.", "mods": {"grip": -0.6, "drift": 0.5, "top_speed": 0.6}, "surface_relief": ""},
	"t_gripclaw": {"name": "Gripclaw", "desc": "Sticky shoulders, calmer slides.", "mods": {"grip": 1.0, "drift": -0.6}, "surface_relief": ""},
	"t_icepick": {"name": "Icepick Studs", "desc": "Bites frozen lakes without complaint.", "mods": {"grip": 0.2, "drift": 0.0}, "surface_relief": "ice"},
	"t_sandskimmer": {"name": "Sandskimmer", "desc": "Floats across dust, sand and gravel.", "mods": {"grip": 0.1, "drift": 0.2}, "surface_relief": "sand"},
	"t_maglock": {"name": "Maglock Slicks", "desc": "Field-coupled contact for metal roads.", "mods": {"grip": 0.4, "drift": -0.2}, "surface_relief": "metal"}
}

const SPOILERS := {
	"none": {"name": "Clean Rear", "desc": "Nothing but paint back here.", "mods": {}},
	"s_ducktail": {"name": "Ducktail Ledge", "desc": "Subtle rear lip; steadier slides.", "mods": {"drift": 0.5, "top_speed": -0.2}},
	"s_highfin": {"name": "High Fin", "desc": "Tall stabilising fin for fast sweepers.", "mods": {"drift": 0.8, "accel": -0.3}},
	"s_splitter_wing": {"name": "Splitter Wing", "desc": "Two-plane wing; strong downforce feel.", "mods": {"grip": 0.7, "top_speed": -0.4}},
	"s_energy_fin": {"name": "Energy Fin", "desc": "Glowing lattice that trims boost flow.", "mods": {"boost_eff": 0.6, "grip": -0.3}},
	"s_driftblade": {"name": "Driftblade", "desc": "Angled blade tuned for controlled oversteer.", "mods": {"drift": 1.1, "grip": -0.5}},
	"s_cargo_ring": {"name": "Cargo Ring", "desc": "Utility hoop from working yards.", "mods": {"grip": 0.3, "accel": 0.2}},
	"s_thunder_tail": {"name": "Thunder Tail", "desc": "Resonating spine; loud in every sense.", "mods": {"top_speed": 0.5, "drift": -0.4}}
}

const FRONTS := {
	"f_none": {"name": "Standard Nose", "desc": "Factory fairing.", "mods": {}},
	"f_bullbar": {"name": "Yard Bullbar", "desc": "Pushes rivals around a little more.", "mods": {"weight": 0.5, "accel": -0.2}},
	"f_aero_blade": {"name": "Aero Blade", "desc": "Splitter that sharpens turn-in.", "mods": {"steer": 0.5, "top_speed": -0.2}},
	"f_plow": {"name": "Snow Plow", "desc": "Shrugs off soft ground penalties.", "mods": {"offroad": 0.8, "top_speed": -0.3}},
	"f_scanner_pod": {"name": "Scanner Pod", "desc": "Range-finder dome with attitude.", "mods": {"steer": 0.3, "boost_eff": 0.3}},
	"f_boost_fins": {"name": "Boost Fins", "desc": "Front canards that feed the exhaust.", "mods": {"boost_eff": 0.5, "grip": -0.2}}
}

static func get_chassis(id: String) -> Dictionary:
	return CHASSIS.get(id, CHASSIS["meridian"])

static func combined_stats(chassis_id: String, engine_id: String, tyre_id: String, spoiler_id: String, front_id: String) -> Dictionary:
	var base: Dictionary = get_chassis(chassis_id)["stats"].duplicate()
	var apply := func(mods: Dictionary):
		for k in mods.keys():
			base[k] = float(base.get(k, 0)) + float(mods[k])
	apply.call(ENGINES.get(engine_id, ENGINES["e_civic_flow"])["mods"])
	var tyre: Dictionary = TYRES.get(tyre_id, TYRES["t_allroad"])
	apply.call(tyre["mods"])
	apply.call(SPOILERS.get(spoiler_id, {})["mods"] if SPOILERS.has(spoiler_id) else {})
	apply.call(FRONTS.get(front_id, FRONTS["f_none"])["mods"])
	for k in base.keys():
		base[k] = clampf(float(base[k]), 1.0, 11.0)
	return base

static func budget_ok() -> bool:
	for id in CHASSIS.keys():
		var total := 0
		for v in CHASSIS[id]["stats"].values():
			total += int(v)
		if absi(total - 46) > 2:
			return false
	return true
