extends Node

enum SpeedClass { ROOKIE, SPORT, HYPER }
enum ItemFrequency { NONE, LOW, NORMAL, CHAOTIC }
enum AIDifficulty { RELAXED, STANDARD, EXPERT, APEX }
enum Mode { QUICK_RACE, CIRCUIT_TOUR, TIME_ATTACK, CHECKPOINT_CLASH, CORE_RUSH, CROWN_CIRCUIT, PULSE_TAG, DRIVE_PARK, LICENCE }

const SPEED_CLASS_NAMES := ["Rookie", "Sport", "Hyper"]
const SPEED_CLASS_TOP_SPEED := [30.0, 34.5, 40.0]
const AI_DIFFICULTY_NAMES := ["Relaxed", "Standard", "Expert", "Apex"]
const ITEM_FREQ_NAMES := ["None", "Low", "Normal", "Chaotic"]

var pending_race: Dictionary = {}
var pending_params_holder: Dictionary = {}
var last_mode: int = Mode.QUICK_RACE
var local_players: Array = []
var tour_active_id: String = ""
var tour_state: Dictionary = {}
var net_race_seed: int = 1
var return_to_lobby_after_race := false

func _ready() -> void:
	local_players = [{"device": -1, "profile_slot": 0, "racer": "", "chassis": ""}]

func default_race_params() -> Dictionary:
	return {
		"mode": Mode.QUICK_RACE,
		"track": "",
		"laps": 3,
		"speed_class": SpeedClass.SPORT,
		"ai_count": 7,
		"ai_difficulty": AIDifficulty.STANDARD,
		"item_freq": ItemFrequency.NORMAL,
		"teams": false,
		"weather": "clear",
		"time_of_day": "day",
		"hazards": true,
		"kart_collisions": true,
		"rubber_band": 0.4,
		"mirrored": false,
		"reversed": false,
		"local_players": 1,
		"net_players": [],
		"seed": randi(),
	}

func speed_top_speed(class_idx: int, base: float) -> float:
	var target: float = SPEED_CLASS_TOP_SPEED[clampi(class_idx, 0, 2)]
	return target * (base / 34.0)

func is_battle(mode: int) -> bool:
	return mode in [Mode.CORE_RUSH, Mode.CROWN_CIRCUIT, Mode.PULSE_TAG]
