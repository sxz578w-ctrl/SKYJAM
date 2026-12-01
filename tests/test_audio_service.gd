extends SceneTree

const AUDIO_SCRIPT: Script = preload("res://scripts/audio_service.gd")

func _initialize() -> void:
	call_deferred("_run_audio_tests")

func _run_audio_tests() -> void:
	var service: Node = AUDIO_SCRIPT.new()
	root.add_child(service)
	await process_frame

	var streams: Dictionary = service.get("_streams")
	var required_sounds: Array[String] = [
		"wind", "rain", "lightning", "combo", "rescue",
		"boss", "victory", "failure", "mission_start", "ui_click"
	]
	assert(streams.size() == required_sounds.size(), "All ten procedural sound effects must be registered.")
	for sound_id in required_sounds:
		assert(streams.has(sound_id), "Missing generated sound: " + sound_id)
		var stream := streams[sound_id] as AudioStreamWAV
		assert(stream != null, "Sound must be a WAV stream: " + sound_id)
		assert(stream.data.size() > 1000, "Sound data must contain generated PCM: " + sound_id)
		assert(stream.mix_rate == 22050, "All effects must use the expected sample rate.")
		assert(stream.format == AudioStreamWAV.FORMAT_16_BITS, "All effects must use signed 16-bit PCM.")

	service.call("play", "combo")
	var players: Array = service.get("_players")
	assert(players.size() == 8, "Audio pool must contain eight voice channels.")
	assert(players[0].stream != null, "Playback must assign a generated stream to an audio channel.")

	print("SKYJAM audio: ten offline procedural sound effects and eight playback channels passed.")
	service.queue_free()
	quit(0)
