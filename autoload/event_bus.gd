extends Node

signal toast(text: String)
signal music_requested(track_name: String)
signal sfx_requested(sfx_name: String, position: Variant)
signal unlocked(content_id: String)
signal achievement_unlocked(achievement_id: String)
signal race_state_changed(new_state: int)
signal lap_completed(kart: Node, lap: int, lap_time: float)
signal race_finished(results: Array)
signal drift_tier_reached(kart: Node, tier: int)
signal countdown_tick(number: int)
signal wrong_way_changed(kart: Node, is_wrong: bool)
signal elimination(kart: Node, place: int)
signal item_granted(kart: Node, item_id: String, slot: int)
signal hit_registered(attacker: Node, victim: Node, item_id: String)

func emit_toast(text: String) -> void:
	toast.emit(text)

func play_sfx(sfx_name: String, position: Variant = null) -> void:
	sfx_requested.emit(sfx_name, position)
