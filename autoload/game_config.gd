extends Node

const GAME_TITLE := "Turbo Trails"
const ORG_NAME := "Trailforge Studio"
const PACKAGE_ID := "studio.trailforge.turbotrails"
const VERSION := "1.0.0"
const NET_PROTOCOL_VERSION := 3
const DEFAULT_PORT := 7777
const SAVE_SCHEMA_VERSION := 2
const GHOST_FORMAT_VERSION := 1
const MAX_LOCAL_PLAYERS := 4
const MAX_RACERS := 12
const MAX_NET_PLAYERS := 8
const PHYSICS_LAYER_WORLD := 1
const PHYSICS_LAYER_KART := 2
const PHYSICS_LAYER_ITEM := 4
const PHYSICS_LAYER_HAZARD := 8

var dev_unlock_all := false
var headless := false

func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	var args := OS.get_cmdline_user_args()
	dev_unlock_all = "--unlock-all" in args or "--unlock-all" in OS.get_cmdline_args()
