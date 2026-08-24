class_name TrackDef
extends RefCounted

var id: String
var display_name: String
var description: String
var difficulty: int = 1
var tour: String = ""
var theme: String = "meadow"
var closed := true
var points := PackedVector3Array()
var base_width := 13.0
var width_var := 2.5
var banking := 0.25
var default_laps := 3
var checkpoint_count := 16
var target_laps := {"0": 68.0, "1": 62.0, "2": 57.0}
var shortcuts: Array = []
var hazards: Array = []
var surface_zones: Array = []
var boost_pads: Array = []
var rails: Array = []
var wall_drives: Array = []
var ramps: Array = []
var tunnels: Array = []
var bridges: Array = []
var water_zones: Array = []
var gate_count := 9
var weathers: Array = ["clear"]
var times: Array = ["day"]
var reverse_ok := true
var mirror_ok := true
var unlock_condition := {}
var prop_seed := 1
var minimap_size := Vector2i(256, 256)
var is_arena := false
var arena_shape := ""
var is_free_hub := false
var portals: Array = []

func clone_for_runtime() -> TrackDef:
	var copy := TrackDef.new()
	copy.id = id
	copy.display_name = display_name
	copy.description = description
	copy.difficulty = difficulty
	copy.tour = tour
	copy.theme = theme
	copy.closed = closed
	copy.points = points.duplicate()
	copy.base_width = base_width
	copy.width_var = width_var
	copy.banking = banking
	copy.default_laps = default_laps
	copy.checkpoint_count = checkpoint_count
	copy.target_laps = target_laps.duplicate()
	copy.shortcuts = shortcuts.duplicate(true)
	copy.hazards = hazards.duplicate(true)
	copy.surface_zones = surface_zones.duplicate(true)
	copy.boost_pads = boost_pads.duplicate(true)
	copy.rails = rails.duplicate(true)
	copy.wall_drives = wall_drives.duplicate(true)
	copy.ramps = ramps.duplicate(true)
	copy.tunnels = tunnels.duplicate(true)
	copy.bridges = bridges.duplicate(true)
	copy.water_zones = water_zones.duplicate(true)
	copy.gate_count = gate_count
	copy.weathers = weathers.duplicate()
	copy.times = times.duplicate()
	copy.reverse_ok = reverse_ok
	copy.mirror_ok = mirror_ok
	copy.unlock_condition = unlock_condition.duplicate()
	copy.prop_seed = prop_seed
	copy.minimap_size = minimap_size
	copy.is_arena = is_arena
	copy.arena_shape = arena_shape
	copy.is_free_hub = is_free_hub
	copy.portals = portals.duplicate(true)
	return copy

func curve() -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.75
	for p in points:
		c.add_point(p)
	if closed and points.size() > 2:
		var first: Vector3 = c.get_point_position(0)
		var last: Vector3 = c.get_point_position(c.point_count - 1)
		c.set_point_out(c.point_count - 1, (first - last) * 0.4)
		c.set_point_in(0, -(last - first) * 0.4)
	return c

func sample_surface_at(t_norm: float) -> String:
	for zone in surface_zones:
		if t_norm >= float(zone["t0"]) and t_norm < float(zone["t1"]):
			return str(zone["surface"])
	return "road"

static func generated_loop(radius: float, variation: float, lobes: int, seed_value: int, elev_amp: float, count: int = 28) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase := rng.randf() * TAU
	var pts := PackedVector3Array()
	for i in count:
		var theta := TAU * float(i) / float(count)
		var r := radius * (1.0 + variation * sin(float(lobes) * theta + phase) + variation * 0.4 * sin(float(lobes + 2) * theta * 1.7 + phase * 2.3))
		var y := elev_amp * sin(2.0 * theta + phase) + 0.6 * elev_amp * sin(5.0 * theta)
		pts.append(Vector3(cos(theta) * r, maxf(y, -elev_amp * 0.5), sin(theta) * r))
	return pts
