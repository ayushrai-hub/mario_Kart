class_name MathX
extends RefCounted

const TAU_F := TAU

static func clampf_v(v: float, lo: float, hi: float) -> float:
	return clampf(v, lo, hi)

static func inverse_lerp_checked(a: float, b: float, v: float) -> float:
	if absf(b - a) < 0.0001:
		return 0.0
	return clampf((v - a) / (b - a), 0.0, 1.0)

static func smooth_damp(current: float, target: float, rate: float, dt: float) -> float:
	return lerpf(current, target, 1.0 - exp(-rate * dt))

static func damp_quat(current: Quaternion, target: Quaternion, rate: float, dt: float) -> Quaternion:
	var t: float = 1.0 - exp(-rate * dt)
	return current.slerp(target, t).normalized()

static func flatten_dir(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

static func signed_angle_flat(from: Vector3, to: Vector3) -> float:
	var f := flatten_dir(from).normalized()
	var t := flatten_dir(to).normalized()
	if f.length_squared() < 0.001 or t.length_squared() < 0.001:
		return 0.0
	return atan2(f.cross(t).dot(Vector3.UP), f.dot(t))

static func remap(v: float, in_a: float, in_b: float, out_a: float, out_b: float) -> float:
	return out_a + (out_b - out_a) * inverse_lerp_checked(in_a, in_b, v)

static func wrap_index(i: int, n: int) -> int:
	return ((i % n) + n) % n

static func lerp_angle_shortest(a: float, b: float, t: float) -> float:
	return a + short_angle_dist(a, b) * t

static func short_angle_dist(a: float, b: float) -> float:
	var d := fmod(b - a, TAU)
	if d > PI:
		d -= TAU
	elif d < -PI:
		d += TAU
	return d

static func parallel_transport_frames(points: PackedVector3Array, up_hint: Vector3 = Vector3.UP) -> Array[Basis]:
	var frames: Array[Basis] = []
	var n := points.size()
	if n == 0:
		return frames
	var forward := (points[1] - points[0]).normalized() if n > 1 else Vector3.FORWARD
	var up := up_hint.normalized()
	var right := up.cross(forward).normalized()
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	up = forward.cross(right).normalized()
	frames.append(Basis(right, up, forward))
	for i in range(1, n):
		var next_forward := (points[wrap_index(i + 1, n)] - points[wrap_index(i - 1, n)]).normalized() if n > 2 else forward
		if next_forward.length_squared() < 0.001:
			next_forward = forward
		var axis := forward.cross(next_forward)
		if axis.length_squared() > 0.000001:
			axis = axis.normalized()
			var angle := clampf(forward.angle_to(next_forward), -PI, PI)
			forward = forward.rotated(axis, angle).normalized()
		else:
			forward = next_forward
		right = up.cross(forward).normalized()
		while right.length_squared() < 0.5:
			forward = (forward + up * 0.05).normalized()
			right = up.cross(forward).normalized()
		right = right.normalized()
		up = forward.cross(right).normalized()
		frames.append(Basis(right, up, forward))
	return frames

static func format_time(seconds: float, show_millis: bool = true) -> String:
	if seconds <= 0.0 or is_nan(seconds):
		return "--:--.--" if show_millis else "--:--"
	var total_ms := int(round(seconds * 1000.0))
	var m := total_ms / 60000
	var s := (total_ms / 1000) % 60
	var ms := total_ms % 1000
	if show_millis:
		return "%d:%02d.%03d" % [m, s, ms]
	return "%d:%02d" % [m, s]

static func sanitize_name(raw: String, max_len: int = 16) -> String:
	var out := ""
	for ch in raw:
		if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127:
			out += ch
	out = out.strip_edges()
	if out.is_empty():
		out = "Player"
	return out.substr(0, max_len)
