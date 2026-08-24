class_name Recorder
extends Node

var dir := "/tmp/tt_recording"
var frame_every := 4
var capturing := false
var frame_idx := 0
var saved_count := 0
var audio_capture: AudioEffectCapture
var master_idx := 0
var saved_audio := false
var audio_samples := PackedFloat32Array()

func setup(p_dir: String) -> void:
	dir = p_dir
	DirAccess.make_dir_recursive_absolute(dir + "/frames")

func start() -> void:
	master_idx = AudioServer.get_bus_index("Master")
	audio_capture = AudioEffectCapture.new()
	AudioServer.add_bus_effect(master_idx, audio_capture)
	capturing = true

func stop() -> void:
	if not capturing:
		return
	capturing = false
	_save_audio()

func _process(_delta: float) -> void:
	if capturing and audio_capture != null:
		while audio_capture.get_frames_available() > 0:
			var fr := audio_capture.get_buffer(audio_capture.get_frames_available())
			for f in fr:
				audio_samples.append(f.x)
				audio_samples.append(f.y)
	if not capturing:
		return
	frame_idx += 1
	if frame_idx % frame_every != 0:
		return
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		saved_count += 1
		img.save_png("%s/frames/%06d.png" % [dir, saved_count])

func _save_audio() -> void:
	if audio_capture == null or audio_samples.is_empty():
		return
	var samples := audio_samples
	var bytes := PackedByteArray()
	var data_len := samples.size() * 2
	bytes.resize(44 + data_len)
	var riff := "RIFF".to_ascii_buffer()
	var wave_b := "WAVE".to_ascii_buffer()
	var fmt_b := "fmt ".to_ascii_buffer()
	var data_b := "data".to_ascii_buffer()
	for i in 4:
		bytes[i] = riff[i]
		bytes[8 + i] = wave_b[i]
		bytes[12 + i] = fmt_b[i]
		bytes[36 + i] = data_b[i]
	bytes.encode_s32(4, 36 + data_len)
	bytes.encode_s32(16, 16)
	bytes.encode_s16(20, 1)
	bytes.encode_s16(22, 2)
	bytes.encode_s32(24, Synth.SAMPLE_RATE)
	bytes.encode_s32(28, Synth.SAMPLE_RATE * 4)
	bytes.encode_s16(32, 4)
	bytes.encode_s16(34, 16)
	bytes.encode_s32(40, data_len)
	for i in samples.size():
		bytes.encode_s16(44 + i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var f := FileAccess.open(dir + "/audio.wav", FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	saved_audio = true
	AudioServer.remove_bus_effect(master_idx, 0)
