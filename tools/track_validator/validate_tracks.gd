extends SceneTree

var failures: Array = []
var checked := 0

func _initialize() -> void:
	print("=== Turbo Trails Track Validator ===")
	validate_content_registry()
	validate_tracks()
	validate_arenas()
	if failures.is_empty():
		print("VALIDATION PASSED — %d checks OK" % checked)
		quit(0)
	else:
		print("VALIDATION FAILED — %d problems:" % failures.size())
		for f in failures:
			print("  - " + f)
		quit(1)

func fail(msg: String) -> void:
	failures.append(msg)
	print("    FAIL: " + msg)

func ok(msg: String) -> void:
	checked += 1
	print("  ok  " + msg)

func validate_content_registry() -> void:
	var registry: Node = load("res://autoload/content_registry.gd").new()
	registry._load_all()
	var seen := {}
	for t in registry.tracks:
		if seen.has(t.id):
			fail("Duplicate track id: " + str(t.id))
		seen[t.id] = true
	ok("track ids unique (%d tracks)" % registry.tracks.size())

func validate_tracks() -> void:
	var lib := load("res://data/defs/track_library.gd")
	var defs: Array = lib.build_all()
	for def in defs:
		validate_one(def)

func validate_one(def) -> void:
	var id := str(def.id)
	print(" [track] %s" % id)
	if str(def.display_name).strip_edges() == "":
		fail("%s: missing display name" % id)
	if def.points.size() < 12:
		fail("%s: curve has too few control points (%d)" % [id, def.points.size()])
	if not def.closed:
		fail("%s: race track must be a closed loop" % id)
	var builder: Object = load("res://tracks/shared/track_builder.gd").new()
	var clone: TrackDef = def.clone_for_runtime()
	var built: Dictionary = builder.build(clone)
	if built.is_empty() or built.get("root") == null:
		fail("%s: could not build geometry headlessly" % id)
		return
	var grid: Array = built["grid"]
	if grid.size() < GameConfig.MAX_RACERS:
		fail("%s: start grid has only %d positions (need 12)" % [id, grid.size()])
	var cps: Array = built["checkpoints"]
	if cps.size() < 8:
		fail("%s: too few checkpoints (%d)" % [id, cps.size()])
	var prev := -1
	var ordered := true
	for cp in cps:
		var cidx := int(cp["idx"])
		if cidx <= prev:
			ordered = false
			break
		prev = cidx
	if ordered:
		ok("%s: checkpoints strictly ordered" % id)
	else:
		fail("%s: checkpoints not ordered" % id)
	if built["gates"].size() < 4:
		fail("%s: too few item gates (%d)" % [id, built["gates"].size()])
	else:
		ok("%s: item gates present (%d)" % [id, built["gates"].size()])
	var recs: Array = built["recovery_points"]
	if recs.size() < 9:
		fail("%s: recovery points below minimum (%d < 9)" % [id, recs.size()])
	else:
		ok("%s: recovery points sufficient (%d)" % [id, recs.size()])
	if float(built["length"]) < 300.0:
		fail("%s: track implausibly short (%.0fm)" % [id, float(built["length"])])
	else:
		ok("%s: length %.0f m" % [id, float(built["length"])])
	for sc in def.shortcuts:
		if float(sc["entry_t"]) >= float(sc["exit_t"]):
			fail("%s: shortcut entry_t >= exit_t (checkpoint bypass risk)" % id)
	if def.reverse_ok and not def.mirror_ok:
		pass
	var surfaces_valid := true
	for zone in def.surface_zones:
		if not SurfaceDB.SURFACES.has(str(zone["surface"])):
			surfaces_valid = false
	if surfaces_valid:
		ok("%s: surface zones valid" % id)
	else:
		fail("%s: unknown surface id in zones" % id)
	built["root"].free()

func validate_arenas() -> void:
	var lib := load("res://data/defs/track_library.gd")
	for adef in lib.build_arenas():
		var builder: Object = load("res://tracks/shared/track_builder.gd").new()
		var clone: TrackDef = adef.clone_for_runtime()
		clone.points = TrackDef.generated_loop(maxf(clone.base_width * 0.62, 34.0), 0.06, 2, int(clone.prop_seed), 0.0, 32)
		clone.base_width = adef.base_width
		var built: Dictionary = builder.build(clone)
		if built.is_empty():
			fail("arena %s failed to build" % adef.id)
		else:
			ok("arena %s builds" % adef.id)
			built["root"].free()
	var park: TrackDef = lib.build_drive_park()
	if park.portals.size() >= 3 and park.is_free_hub:
		ok("drive_park hub valid with %d portals" % park.portals.size())
	else:
		fail("drive_park hub misconfigured")
