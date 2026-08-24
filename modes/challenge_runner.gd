class_name ChallengeRunner
extends Node

var race: RaceScene
var challenge: Dictionary
var started := false
var elapsed := 0.0
var progress_count := 0
var hits_taken := 0
var offroad_time := 0.0
var done := false

func setup(p_race: RaceScene, p_challenge: Dictionary) -> void:
	race = p_race
	challenge = p_challenge
	race.race_manager.total_laps = 99
	EventBus.drift_tier_reached.connect(_on_drift_tier)
	for kart in race.karts:
		if kart.is_local_player:
			kart.landed.connect(_on_landing)
			kart.hit_taken.connect(func(_id): hits_taken += 1)

func _process(delta: float) -> void:
	if done:
		return
	if not started and race.race_manager.race_state == RaceManager.RaceState.RACING:
		started = true
	if started:
		elapsed += delta
	var local: KartController = _local_kart()
	if local == null:
		return
	match str(challenge["type"]):
		"drift_count":
			pass
		"start_boost":
			pass
		"trick_count":
			pass
		"shortcut_use":
			pass
		"lap_clean":
			if local.current_surface not in ["road", "hi_grip", "metal"]:
				offroad_time += delta
		"survive_hits":
			if hits_taken > int(challenge.get("max_hits", 2)):
				_finish(false)
		"time_to_finish":
			pass
	var target := int(challenge.get("target", 0))
	var type := str(challenge["type"])
	if target > 0 and type in ["drift_count", "trick_count", "start_boost", "shortcut_use"] and progress_count >= target:
		_finish(true)
	if type == "time_to_finish" or type == "survive_hits" or type == "lap_clean":
		var prog: Dictionary = race.race_manager.progress_of(local)
		if int(prog["cp_next"]) == 1 and int(prog["lap"]) >= 1 and elapsed > 10.0:
			_finish(true)
	if elapsed > float(challenge.get("bronze", 120.0)) * 2.0 + 30.0:
		_finish(progress_count >= int(challenge.get("target", 0)))

func _on_drift_tier(tier_from_event: Node, tier: int) -> void:
	if str(challenge["type"]) != "drift_count":
		return
	var local := _local_kart()
	if tier_from_event != local:
		return
	if int(challenge.get("tier", 0)) <= tier:
		progress_count += 1

func _on_landing(clean: bool) -> void:
	if str(challenge["type"]) != "trick_count":
		return
	if clean:
		progress_count += 1

func notify_start_boost() -> void:
	if str(challenge["type"]) == "start_boost":
		progress_count += 1

func notify_shortcut_used() -> void:
	if str(challenge["type"]) == "shortcut_use":
		progress_count += 1

func _local_kart() -> KartController:
	for kart in race.karts:
		if kart.is_local_player:
			return kart
	return null

func _finish(success: bool) -> void:
	if done:
		return
	done = true
	var medal := 0
	if success:
		medal = 1
		if elapsed <= float(challenge["silver"]):
			medal = 2
		if elapsed <= float(challenge["gold"]):
			medal = 3
	var licences: Dictionary = SaveManager.active_profile.get("licences", {})
	var key := str(challenge["id"])
	var prev := int(licences.get(key, 0))
	licences[key] = maxi(prev, medal)
	SaveManager.active_profile["licences"] = licences
	if medal == 3:
		ProgressionManager.add_stat("licence_gold")
	SaveManager.save_profile()
	var medal_names := ["Failed", "Bronze", "Silver", "Gold"]
	EventBus.emit_toast("Licence %s: %s (%s)" % [challenge["name"], medal_names[medal], MathX.format_time(elapsed)])
	get_tree().create_timer(2.5).timeout.connect(func(): MainRouter.exit_race_to("licences"))
