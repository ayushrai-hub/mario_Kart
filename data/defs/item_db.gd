class_name ItemDB
extends RefCounted

const ITEMS := {
	"flash_fuel": {"name": "Flash Fuel", "desc": "Immediate forward boost. Strongest on a straight.", "kind": "self", "threat": false, "cooldown": 0.0},
	"pulse_guard": {"name": "Pulse Guard", "desc": "Blocks one hit or hazard while active.", "kind": "self", "threat": false, "cooldown": 0.0},
	"vector_mine": {"name": "Vector Mine", "desc": "Drops a telegraphed directional trap behind you.", "kind": "trap", "threat": true, "cooldown": 1.0},
	"ricochet_disc": {"name": "Ricochet Disc", "desc": "Forward disc that bounces off walls a few times.", "kind": "projectile", "threat": true, "cooldown": 0.8},
	"seeker_wisp": {"name": "Seeker Wisp", "desc": "Gently follows the racer ahead. Avoidable.", "kind": "projectile", "threat": true, "cooldown": 0.8},
	"gravity_well": {"name": "Gravity Well", "desc": "Slow field that affects everyone. Including you.", "kind": "field", "threat": true, "cooldown": 1.0},
	"grapple_spark": {"name": "Grapple Spark", "desc": "Tows you toward a target ahead. Broken by terrain.", "kind": "targeted", "threat": false, "cooldown": 0.5},
	"phase_shift": {"name": "Phase Shift", "desc": "Ignore kart bumps and minor hazards briefly.", "kind": "self", "threat": false, "cooldown": 0.0},
	"drift_battery": {"name": "Drift Battery", "desc": "Charges drift energy instantly.", "kind": "self", "threat": false, "cooldown": 0.0},
	"wind_burst": {"name": "Wind Burst", "desc": "Radial push around you. Great defense.", "kind": "field", "threat": true, "cooldown": 0.5},
	"anchor_field": {"name": "Anchor Field", "desc": "Heavier and grippier; shrugs off knockback.", "kind": "self", "threat": false, "cooldown": 0.0},
	"overdrive_core": {"name": "Overdrive Core", "desc": "Catch-up power: speed, grip and one-hit cover.", "kind": "self", "threat": false, "cooldown": 0.0}
}

const DISTRIBUTION := {
	"leader": [["flash_fuel", 0.30], ["pulse_guard", 0.25], ["wind_burst", 0.15], ["anchor_field", 0.12], ["ricochet_disc", 0.08], ["gravity_well", 0.05], ["drift_battery", 0.05]],
	"front": [["flash_fuel", 0.22], ["pulse_guard", 0.15], ["vector_mine", 0.13], ["ricochet_disc", 0.12], ["seeker_wisp", 0.12], ["drift_battery", 0.08], ["wind_burst", 0.08], ["grapple_spark", 0.04], ["phase_shift", 0.02], ["anchor_field", 0.02], ["gravity_well", 0.02]],
	"mid": [["flash_fuel", 0.14], ["pulse_guard", 0.08], ["vector_mine", 0.12], ["ricochet_disc", 0.12], ["seeker_wisp", 0.16], ["drift_battery", 0.06], ["wind_burst", 0.07], ["grapple_spark", 0.07], ["phase_shift", 0.05], ["gravity_well", 0.05], ["anchor_field", 0.02], ["overdrive_core", 0.06]],
	"back": [["flash_fuel", 0.08], ["pulse_guard", 0.05], ["vector_mine", 0.06], ["ricochet_disc", 0.08], ["seeker_wisp", 0.14], ["drift_battery", 0.03], ["wind_burst", 0.05], ["grapple_spark", 0.07], ["phase_shift", 0.07], ["gravity_well", 0.09], ["anchor_field", 0.03], ["overdrive_core", 0.25]]
}

const TIERS := ["spark", "surge", "overcharge"]

static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, ITEMS["flash_fuel"])

static func bucket_for_position(position: int, racer_count: int) -> String:
	if position <= 1:
		return "leader"
	var frac := float(position - 1) / maxf(float(racer_count - 1), 1.0)
	if frac <= 0.34:
		return "front"
	if frac <= 0.7:
		return "mid"
	return "back"

static func roll_item(position: int, racer_count: int, rng: RandomNumberGenerator, last_item: String = "") -> String:
	var bucket: Array = DISTRIBUTION[bucket_for_position(position, racer_count)]
	var weights: Array = []
	var total := 0.0
	for entry in bucket:
		var w: float = entry[1]
		if entry[0] == last_item:
			w *= 0.35
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in bucket.size():
		roll -= weights[i]
		if roll <= 0.0:
			return bucket[i][0]
	return bucket[0][0]

static func distribution_valid() -> bool:
	for bucket in DISTRIBUTION.keys():
		var sum := 0.0
		for entry in DISTRIBUTION[bucket]:
			sum += float(entry[1])
			if not ITEMS.has(entry[0]):
				return false
		if absf(sum - 1.0) > 0.001:
			return false
	return true

static func frequency_multiplier(freq: int) -> float:
	match freq:
		GameState.ItemFrequency.NONE:
			return 0.0
		GameState.ItemFrequency.LOW:
			return 0.6
		GameState.ItemFrequency.NORMAL:
			return 1.0
		_:
			return 1.45
