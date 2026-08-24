class_name Synth
extends RefCounted

const SAMPLE_RATE := 44100

static func make_wav(samples: PackedFloat32Array, stereo: bool, looped: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = stereo
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	if stereo:
		var frames := samples.size() / 2
		for i in frames * 2:
			var v: int = int(clampf(samples[i], -1.0, 1.0) * 32000.0)
			bytes.encode_s16(i * 2, v)
	else:
		for i in samples.size():
			var v: int = int(clampf(samples[i], -1.0, 1.0) * 32000.0)
			bytes.encode_s16(i * 2, v)
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size() / (2 if stereo else 1)
	return wav

static func osc(type: int, phase: float) -> float:
	match type:
		0:
			return sin(phase * TAU)
		1:
			return fmod(phase, 1.0) * 2.0 - 1.0
		2:
			return 2.0 * absf(2.0 * fmod(phase, 1.0) - 1.0) - 1.0
		3:
			return signf(sin(phase * TAU))
		_:
			return 0.0

static func env_ad(t: float, attack: float, dur: float) -> float:
	if t < attack:
		return t / maxf(attack, 0.0001)
	var rel := dur - t
	return clampf(rel / maxf(dur - attack, 0.0001), 0.0, 1.0)

static func note_freq(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)

static func render_tone(buf: PackedFloat32Array, start_sample: int, midi: float, dur: float, vol: float, type: int = 0, glide_to: float = 0.0) -> void:
	var total := int(dur * SAMPLE_RATE)
	var freq := note_freq(midi)
	var end_freq := note_freq(glide_to) if glide_to > 0.0 else freq
	var phase := 0.0
	for i in total:
		var idx := start_sample + i
		if idx >= buf.size():
			break
		var t := float(i) / SAMPLE_RATE
		var f := lerpf(freq, end_freq, float(i) / maxf(total - 1, 1))
		phase += f / SAMPLE_RATE
		buf[idx] += osc(type, phase) * env_ad(t, 0.008, dur) * vol

static func render_noise(buf: PackedFloat32Array, start_sample: int, dur: float, vol: float, lp: float = 0.5, hp: float = 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234567
	var total := int(dur * SAMPLE_RATE)
	var prev := 0.0
	var hp_prev := 0.0
	for i in total:
		var idx := start_sample + i
		if idx >= buf.size():
			break
		var white := rng.randf_range(-1.0, 1.0)
		prev = prev + lp * (white - prev)
		var out := white - hp_prev if hp > 0.0 else prev
		hp_prev = white
		buf[idx] += out * env_ad(float(i) / SAMPLE_RATE, 0.002, dur) * vol

static func render_sweep(buf: PackedFloat32Array, start_sample: int, from_midi: float, to_midi: float, dur: float, vol: float, type: int = 0) -> void:
	render_tone(buf, start_sample, from_midi, dur, vol, type, to_midi)

const SFX_DEFS := {
	"ui_move": [["tone", 72.0, 0.05, 0.25, 2]],
	"ui_confirm": [["tone_seq", 72.0, 79.0, 0.14, 0.3, 0]],
	"ui_error": [["sweep", 60.0, 52.0, 0.18, 0.3, 2]],
	"countdown_beep": [["tone", 76.0, 0.18, 0.4, 0]],
	"countdown_go": [["tone_seq", 83.0, 88.0, 0.4, 0.45, 0]],
	"final_lap": [["tone_seq", 76.0, 81.0, 0.3, 0.35, 0], ["tone_seq", 81.0, 88.0, 0.3, 0.35, 0]],
	"finish_fanfare": [["tone_seq", 72.0, 84.0, 0.22, 0.4, 0], ["tone_seq", 76.0, 88.0, 0.22, 0.4, 0], ["tone_seq", 79.0, 91.0, 0.5, 0.45, 0]],
	"hop": [["noise", 0.08, 0.18, 0.7, 0.15]],
	"land": [["noise", 0.09, 0.28, 0.55, 0.05]],
	"boost_spark": [["sweep", 67.0, 79.0, 0.25, 0.4, 1]],
	"boost_surge": [["sweep", 64.0, 83.0, 0.35, 0.45, 1]],
	"boost_overcharge": [["sweep", 62.0, 90.0, 0.5, 0.5, 1]],
	"collision": [["noise", 0.14, 0.5, 0.35, 0.02], ["sweep", 48.0, 36.0, 0.16, 0.4, 2]],
	"item_pickup": [["tone_seq", 79.0, 86.0, 0.1, 0.32, 0]],
	"item_flash_fuel": [["sweep", 65.0, 89.0, 0.4, 0.42, 1]],
	"item_pulse_guard": [["tone", 64.0, 0.3, 0.35, 0]],
	"item_vector_mine": [["noise", 0.12, 0.4, 0.4, 0.1]],
	"item_ricochet": [["sweep", 84.0, 74.0, 0.18, 0.35, 0]],
	"item_seeker_wisp": [["sweep", 71.0, 78.0, 0.3, 0.3, 2]],
	"item_gravity_well": [["sweep", 55.0, 40.0, 0.5, 0.4, 2]],
	"item_grapple": [["sweep", 58.0, 82.0, 0.25, 0.38, 1]],
	"item_phase_shift": [["sweep", 80.0, 60.0, 0.35, 0.3, 2]],
	"item_drift_battery": [["tone_seq", 72.0, 84.0, 0.2, 0.35, 2]],
	"item_wind_burst": [["noise", 0.3, 0.35, 0.85, 0.3]],
	"item_anchor_field": [["tone", 43.0, 0.4, 0.45, 1]],
	"item_overdrive_core": [["sweep", 60.0, 93.0, 0.6, 0.5, 1]],
	"hit_taken": [["noise", 0.2, 0.55, 0.3, 0.03], ["sweep", 52.0, 40.0, 0.2, 0.4, 2]],
	"eliminated": [["sweep", 70.0, 45.0, 0.5, 0.4, 2]],
	"checkpoint": [["tone", 81.0, 0.07, 0.22, 0]],
	"wrong_way": [["tone", 62.0, 0.22, 0.35, 2]],
	"recovery": [["sweep", 50.0, 66.0, 0.3, 0.3, 2]],
	"trick": [["sweep", 76.0, 88.0, 0.3, 0.35, 0]],
	"horn_happy": [["tone_seq", 74.0, 74.0, 0.12, 0.35, 0]],
	"horn_classic": [["tone", 69.0, 0.3, 0.35, 1]],
	"horn_bike": [["tone", 81.0, 0.25, 0.3, 0]],
	"horn_ship": [["tone", 49.0, 0.5, 0.4, 1]],
	"horn_chirp": [["sweep", 88.0, 95.0, 0.12, 0.3, 0]],
	"horn_klaxon": [["tone", 56.0, 0.35, 0.4, 3]],
	"horn_melody": [["tone_seq", 72.0, 79.0, 0.12, 0.3, 0]],
	"horn_deep": [["tone", 41.0, 0.5, 0.45, 0]]
}

static func build_sfx(sfx_name: String, mono: bool) -> AudioStreamWAV:
	var def: Array = SFX_DEFS.get(sfx_name, [["tone", 69.0, 0.1, 0.3]])
	var length := 0.0
	for step in def:
		if step[0] == "noise":
			length = maxf(length, float(step[1]) + 0.05)
		elif step[0] == "tone":
			length = maxf(length, float(step[2]) + 0.05)
		elif step[0] in ["sweep", "tone_seq"]:
			length = maxf(length, float(step[3]) + 0.05)
	var n_samples := int((length + 0.1) * SAMPLE_RATE)
	var channels := 1 if mono else 2
	var buf := PackedFloat32Array()
	buf.resize(n_samples * channels)
	for step in def:
		match step[0]:
			"tone":
				write_tone(buf, channels, 0.0, float(step[1]), float(step[2]), float(step[3]), int(step[4]))
			"sweep":
				write_sweep(buf, channels, 0.0, float(step[1]), float(step[2]), float(step[3]), float(step[4]), int(step[5]))
			"tone_seq":
				write_sweep(buf, channels, 0.0, float(step[1]), float(step[2]), float(step[3]), float(step[4]), int(step[5]))
				write_sweep(buf, channels, float(step[3]), float(step[1]), float(step[2]), float(step[3]), float(step[4]), int(step[5]))
			"noise":
				write_noise(buf, channels, 0.0, float(step[1]), float(step[2]), float(step[3]))
	return make_wav(buf, not mono, false)

static func write_tone(buf: PackedFloat32Array, ch: int, delay: float, midi: float, dur: float, vol: float, type: int) -> void:
	var start := int(delay * SAMPLE_RATE)
	var phase := 0.0
	var total := int(dur * SAMPLE_RATE)
	for i in total:
		var idx := (start + i) * ch
		if idx + ch - 1 >= buf.size():
			break
		var s := osc(type, phase) * env_ad(float(i) / SAMPLE_RATE, 0.006, dur) * vol
		phase += note_freq(midi) / SAMPLE_RATE
		for c in ch:
			buf[idx + c] += s

static func write_sweep(buf: PackedFloat32Array, ch: int, delay: float, from_midi: float, to_midi: float, dur: float, vol: float, type: int) -> void:
	var start := int(delay * SAMPLE_RATE)
	var phase := 0.0
	var total := int(dur * SAMPLE_RATE)
	for i in total:
		var idx := (start + i) * ch
		if idx + ch - 1 >= buf.size():
			break
		var t := float(i) / maxf(total - 1, 1)
		var f := lerpf(note_freq(from_midi), note_freq(to_midi), t * t)
		phase += f / SAMPLE_RATE
		var s := osc(type, phase) * env_ad(float(i) / SAMPLE_RATE, 0.008, dur) * vol
		for c in ch:
			buf[idx + c] += s

static func write_noise(buf: PackedFloat32Array, ch: int, delay: float, dur: float, vol: float, lp: float) -> void:
	var start := int(delay * SAMPLE_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(start))
	var total := int(dur * SAMPLE_RATE)
	var prev := 0.0
	for i in total:
		var idx := (start + i) * ch
		if idx + ch - 1 >= buf.size():
			break
		prev = prev + lp * (rng.randf_range(-1.0, 1.0) - prev)
		var s := prev * env_ad(float(i) / SAMPLE_RATE, 0.003, dur) * vol
		for c in ch:
			buf[idx + c] += s

const MUSIC_THEMES := {
	"menu": {"bpm": 104.0, "root": 57, "scale": [0, 3, 5, 7, 10], "bars": 8},
	"garage": {"bpm": 96.0, "root": 55, "scale": [0, 2, 4, 7, 9], "bars": 8},
	"tour_discovery": {"bpm": 128.0, "root": 60, "scale": [0, 2, 4, 7, 9], "bars": 8},
	"tour_adventure": {"bpm": 136.0, "root": 57, "scale": [0, 2, 3, 7, 8], "bars": 8},
	"tour_apex": {"bpm": 148.0, "root": 58, "scale": [0, 3, 5, 6, 10], "bars": 8},
	"battle": {"bpm": 152.0, "root": 53, "scale": [0, 3, 5, 6, 10], "bars": 8},
	"results": {"bpm": 92.0, "root": 62, "scale": [0, 4, 7, 11, 14], "bars": 8},
	"drivepark": {"bpm": 112.0, "root": 59, "scale": [0, 2, 5, 7, 9], "bars": 8}
}

static func build_music(theme: String, mono: bool) -> AudioStreamWAV:
	var cfg: Dictionary = MUSIC_THEMES.get(theme, MUSIC_THEMES["menu"])
	var bpm: float = cfg["bpm"]
	var root: int = cfg["root"]
	var scale: Array = cfg["scale"]
	var bars: int = cfg["bars"]
	var steps_per_bar := 8
	var step_dur := 60.0 / bpm / 2.0
	var n_steps := bars * steps_per_bar
	var total := int(n_steps * step_dur * SAMPLE_RATE)
	var channels := 1 if mono else 2
	var buf := PackedFloat32Array()
	buf.resize(total * channels)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)
	for bar in bars:
		var chord_root: int = root + [0, 5, 3, 7][bar % 4]
		for step in steps_per_bar:
			var at := float((bar * steps_per_bar + step)) * step_dur
			if step % 4 == 0:
				write_tone(buf, channels, at, chord_root - 24, step_dur * 1.8, 0.30, 1)
			if step % 2 == 0:
				write_noise(buf, channels, at, 0.06, 0.16 if step % 4 == 0 else 0.09, 0.25)
			if step % steps_per_bar >= 4:
				write_noise(buf, channels, at, 0.04, 0.10, 0.75)
			var arp_note: int = chord_root + 12 + scale[(bar * steps_per_bar + step) % scale.size()]
			write_tone(buf, channels, at, arp_note, step_dur * 0.9, 0.13, 0)
			if step % 4 == 0 and bar % 2 == 1:
				write_tone(buf, channels, at, chord_root + 12, step_dur * 3.0, 0.10, 2)
	return make_wav(buf, not mono, true)
