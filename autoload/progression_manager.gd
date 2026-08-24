extends Node

signal progression_dirty()

const LEVEL_XP_BASE := 150

const UNLOCK_CATALOG := {
	"chassis_zipline": {"kind": "chassis", "cost": 0},
	"chassis_meridian": {"kind": "chassis", "cost": 0},
	"chassis_bastion": {"kind": "chassis", "cost": 0},
	"chassis_sparrow_gt": {"kind": "chassis", "cost": 220},
	"chassis_pulse_pod": {"kind": "chassis", "cost": 220},
	"chassis_alley_bug": {"kind": "chassis", "cost": 260},
	"chassis_copperback": {"kind": "chassis", "cost": 300},
	"chassis_driftwing": {"kind": "chassis", "cost": 340},
	"chassis_trailforge": {"kind": "chassis", "cost": 380},
	"chassis_ironclad": {"kind": "chassis", "cost": 420},
	"chassis_thunder_mule": {"kind": "chassis", "cost": 460},
	"chassis_atlas_six": {"kind": "chassis", "cost": 500, "condition": {"type": "tour_gold", "tour": "apex"}},
	"e_civic_flow": {"kind": "engine", "cost": 0},
	"e_torque_barrel": {"kind": "engine", "cost": 140},
	"e_whisper_jet": {"kind": "engine", "cost": 180},
	"e_pulse_core": {"kind": "engine", "cost": 220},
	"e_vulcan_stack": {"kind": "engine", "cost": 260},
	"e_aurora_drive": {"kind": "engine", "cost": 320, "condition": {"type": "licence_gold_count", "count": 4}},
	"t_allroad": {"kind": "tyre", "cost": 0},
	"t_slickfire": {"kind": "tyre", "cost": 120},
	"t_gripclaw": {"kind": "tyre", "cost": 160},
	"t_icepick": {"kind": "tyre", "cost": 200},
	"t_sandskimmer": {"kind": "tyre", "cost": 200},
	"t_maglock": {"kind": "tyre", "cost": 240, "condition": {"type": "stat", "stat": "total_overcharges", "value": 10}},
	"s_ducktail": {"kind": "spoiler", "cost": 90},
	"s_highfin": {"kind": "spoiler", "cost": 120},
	"s_splitter_wing": {"kind": "spoiler", "cost": 150},
	"s_energy_fin": {"kind": "spoiler", "cost": 180},
	"s_driftblade": {"kind": "spoiler", "cost": 210, "condition": {"type": "stat", "stat": "total_surges", "value": 25}},
	"s_cargo_ring": {"kind": "spoiler", "cost": 240},
	"s_thunder_tail": {"kind": "spoiler", "cost": 280},
	"f_none": {"kind": "front", "cost": 0},
	"f_bullbar": {"kind": "front", "cost": 100},
	"f_aero_blade": {"kind": "front", "cost": 130},
	"f_plow": {"kind": "front", "cost": 160},
	"f_scanner_pod": {"kind": "front", "cost": 190},
	"f_boost_fins": {"kind": "front", "cost": 220},
	"decal_stripes": {"kind": "decal", "cost": 0},
	"paint_sunburst": {"kind": "paint", "cost": 0},
	"horn_happy": {"kind": "horn", "cost": 0},
	"trail_sparks": {"kind": "trail", "cost": 0}
}

const ACHIEVEMENTS := [
	{"id": "first_win", "name": "First Checkered Sunrise", "desc": "Win your first race.", "stat": "races_won", "value": 1},
	{"id": "veteran", "name": "Trail Veteran", "desc": "Finish 25 races.", "stat": "races_played", "value": 25},
	{"id": "spark_collector", "name": "Spark Collector", "desc": "Release 100 Spark boosts.", "stat": "total_sparks", "value": 100},
	{"id": "surge_lord", "name": "Surge Lord", "desc": "Release 50 Surge boosts.", "stat": "total_surges", "value": 50},
	{"id": "overcharged", "name": "Overcharged", "desc": "Release 10 Overcharge boosts.", "stat": "total_overcharges", "value": 10},
	{"id": "stuntman", "name": "Air Time Artist", "desc": "Land 30 ramp tricks.", "stat": "tricks_landed", "value": 30},
	{"id": "clean_lander", "name": "Feather Touch", "desc": "Achieve 25 clean landings.", "stat": "clean_landings", "value": 25},
	{"id": "field_tester", "name": "Field Tester", "desc": "Use 50 items.", "stat": "items_used", "value": 50},
	{"id": "marathoner", "name": "Long Haul", "desc": "Drive 50 km in total.", "stat": "distance_km", "value": 50.0},
	{"id": "brawler", "name": "Arena Regular", "desc": "Win 5 battles.", "stat": "battle_wins", "value": 5},
	{"id": "licence_gold_x4", "name": "Golden Pupil", "desc": "Earn 4 licence golds.", "stat": "licence_gold", "value": 4},
	{"id": "grand_champion", "name": "Grand Tourer", "desc": "Earn gold in all three tours.", "stat": "_all_tours_gold", "value": 1}
]

func _ready() -> void:
	EventBus.race_finished.connect(_on_race_finished)

func level_for_xp(xp: int) -> int:
	return int(floor(sqrt(float(xp) / float(LEVEL_XP_BASE)))) + 1

func xp_for_next_level(xp: int) -> int:
	var lvl := level_for_xp(xp)
	var next_threshold := float(lvl * lvl * LEVEL_XP_BASE)
	return maxf(next_threshold - float(xp), 0.0)

func is_unlocked(content_id: String) -> bool:
	if GameConfig.dev_unlock_all:
		return true
	var prof := SaveManager.active_profile
	if content_id in prof.get("unlocks", []):
		return _condition_met(content_id)
	var entry: Dictionary = UNLOCK_CATALOG.get(content_id, {})
	if entry.is_empty():
		return true
	if entry.get("cost", 0) == 0 and not entry.has("condition"):
		return true
	return false

func _condition_met(content_id: String) -> bool:
	var entry: Dictionary = UNLOCK_CATALOG.get(content_id, {})
	var cond: Dictionary = entry.get("condition", {})
	match cond.get("type", ""):
		"":
			return true
		"tour_gold":
			return _tour_medal(str(cond["tour"])) == 3
		"licence_gold_count":
			var gold := 0
			for k in SaveManager.active_profile.get("licences", {}).values():
				if int(k) == 3:
					gold += 1
			return gold >= int(cond["count"])
		"stat":
			return float(SaveManager.active_profile.get("stats", {}).get(cond["stat"], 0)) >= float(cond["value"])
		_:
			return false

func unlock_requirement_text(content_id: String) -> String:
	var entry: Dictionary = UNLOCK_CATALOG.get(content_id, {})
	if entry.is_empty():
		return ""
	var cond: Dictionary = entry.get("condition", {})
	var parts: Array[String] = []
	match cond.get("type", ""):
		"tour_gold":
			parts.append("Earn gold in the %s Tour" % str(cond["tour"]).capitalize())
		"licence_gold_count":
			parts.append("Earn %d licence gold medals" % int(cond["count"]))
		"stat":
			parts.append("Reach %s %s" % [str(int(cond["value"])), str(cond["stat"]).trim_prefix("total_").replace("_", " ")])
	if int(entry.get("cost", 0)) > 0:
		parts.append("%d cosmetic tokens" % int(entry["cost"]))
	if parts.is_empty():
		return "Available"
	return "Requires " + " and ".join(parts)

func purchase(content_id: String) -> bool:
	if is_unlocked(content_id) and _condition_met(content_id):
		if content_id not in SaveManager.active_profile["unlocks"]:
			SaveManager.active_profile["unlocks"].append(content_id)
			SaveManager.save_profile()
			progression_dirty.emit()
		return true
	if not _condition_met(content_id):
		return false
	var cost := int(UNLOCK_CATALOG.get(content_id, {}).get("cost", 0))
	if int(SaveManager.active_profile.get("tokens", 0)) < cost:
		return false
	SaveManager.active_profile["tokens"] = int(SaveManager.active_profile["tokens"]) - cost
	SaveManager.active_profile["unlocks"].append(content_id)
	SaveManager.save_profile()
	EventBus.emit_toast("Unlocked: %s" % content_id)
	EventBus.unlocked.emit(content_id)
	progression_dirty.emit()
	return true

func grant_xp(amount: int) -> void:
	SaveManager.active_profile["xp"] = int(SaveManager.active_profile.get("xp", 0)) + amount
	SaveManager.save_profile()
	progression_dirty.emit()

func grant_tokens(amount: int) -> void:
	SaveManager.active_profile["tokens"] = int(SaveManager.active_profile.get("tokens", 0)) + amount
	SaveManager.save_profile()

func add_stat(stat: String, amount: float = 1.0) -> void:
	var stats: Dictionary = SaveManager.active_profile.get("stats", {})
	stats[stat] = float(stats.get(stat, 0.0)) + amount
	SaveManager.active_profile["stats"] = stats
	_check_achievements()

func _on_race_finished(results: Array) -> void:
	add_stat("races_played")
	if not results.is_empty() and results[0].get("is_local_player", false):
		add_stat("races_won")

func _check_achievements() -> void:
	var stats: Dictionary = SaveManager.active_profile.get("stats", {})
	var achieved: Dictionary = SaveManager.active_profile.get("achievements", {})
	for ach in ACHIEVEMENTS:
		var id: String = ach["id"]
		if achieved.has(id):
			continue
		if _stat_value(ach["stat"], stats) >= float(ach["value"]):
			achieved[id] = Time.get_unix_time_from_system()
			SaveManager.active_profile["achievements"] = achieved
			SaveManager.save_profile()
			EventBus.emit_toast("Achievement: %s" % ach["name"])
			EventBus.achievement_unlocked.emit(id)

func _stat_value(stat: String, stats: Dictionary) -> float:
	match stat:
		"_all_tours_gold":
			for t in ["discovery", "adventure", "apex"]:
				if _tour_medal(t) != 3:
					return 0.0
			return 1.0
		_:
			return float(stats.get(stat, 0.0))

func _tour_medal(tour_id: String) -> int:
	var tours: Dictionary = SaveManager.active_profile.get("tours", {})
	var state: Dictionary = tours.get(tour_id, {})
	return int(state.get("medal", 0))

func list_achievements() -> Array:
	return ACHIEVEMENTS

func compute_rewards(place: int, racer_count: int, mode: int, perfect: bool) -> Dictionary:
	var base_xp := maxi(60 - place * 4, 15)
	base_xp += maxi((racer_count - place) * 2, 0)
	var tokens := maxi(12 - place, 3)
	if mode == GameState.Mode.TIME_ATTACK:
		base_xp = 40 if perfect else 20
		tokens = 10 if perfect else 5
	return {"xp": base_xp, "tokens": tokens}
