extends Node

var racers: Dictionary = {}
var chassis: Dictionary = {}
var engines: Dictionary = {}
var tyres: Dictionary = {}
var spoilers: Dictionary = {}
var fronts: Dictionary = {}
var decals: Array = []
var paints: Array = []
var horns: Array = []
var trails: Array = []
var accessories: Array = []
var items: Dictionary = {}
var surfaces: Dictionary = {}
var weather_presets: Dictionary = {}
var time_presets: Dictionary = {}
var tracks: Array = []
var arenas: Array = []
var tours: Array = []
var licences: Array = []

func _ready() -> void:
	_load_all()

func _load_all() -> void:
	racers = RacerDB.all()
	chassis = ChassisDB.CHASSIS
	engines = ChassisDB.ENGINES
	tyres = ChassisDB.TYRES
	spoilers = ChassisDB.SPOILERS
	fronts = ChassisDB.FRONTS
	decals = CosmeticDB.DECALS
	paints = CosmeticDB.PAINTS
	horns = CosmeticDB.HORNS
	trails = CosmeticDB.TRAILS
	accessories = CosmeticDB.HEAD_ACCESSORIES
	items = ItemDB.ITEMS
	surfaces = SurfaceDB.SURFACES
	weather_presets = SurfaceDB.WEATHER
	time_presets = SurfaceDB.TIMES
	tracks = TrackLibrary.build_all()
	arenas = TrackLibrary.build_arenas()
	tours = TrackLibrary.tours()
	licences = TrackLibrary.licences()

func get_racer(id: String) -> Dictionary:
	return RacerDB.get_racer(id)

func get_chassis(id: String) -> Dictionary:
	return ChassisDB.get_chassis(id)

func get_item(id: String) -> Dictionary:
	return ItemDB.get_item(id)

func get_surface(id: String) -> Dictionary:
	return SurfaceDB.get_surface(id)

func get_track_def(id: String) -> TrackDef:
	return TrackLibrary.find(id)

func track_by_id(id: String) -> TrackDef:
	for t in tracks:
		if t.id == id:
			return t
	for a in arenas:
		if a.id == id:
			return a
	if id == "drive_park":
		return TrackLibrary.build_drive_park()
	return null

func all_race_tracks() -> Array:
	return tracks

func content_counts() -> Dictionary:
	return {
		"racers": racers.size(), "chassis": chassis.size(), "engines": engines.size(),
		"tyres": tyres.size(), "spoilers": spoilers.size() + fronts.size(), "decals": decals.size(),
		"paints": paints.size(), "horns": horns.size(), "trails": trails.size(),
		"items": items.size(), "surfaces": surfaces.size(), "tracks": tracks.size(),
		"arenas": arenas.size(), "licences": licences.size(), "tours": tours.size(),
		"weather": weather_presets.size(), "accessories": accessories.size()
	}
