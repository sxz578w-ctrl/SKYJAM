extends Node

const SAMPLE_RATE: int = 22050
const CHANNEL_COUNT: int = 8
const SOUND_IDS: Array[String] = ["wind", "rain", "lightning", "combo", "rescue", "boss", "victory", "failure", "mission_start", "ui_click"]

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_channel: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_id in SOUND_IDS:
		_streams[sound_id] = _build_wave(sound_id)
	for index in range(CHANNEL_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "SFXChannel_%d" % index
		player.bus = "Master"
		player.volume_db = -11.0
		add_child(player)
		_players.append(player)

func play(sound_id: String, volume_db: float = -11.0) -> void:
	if not _streams.has(sound_id) or _players.is_empty():
		return
	var player := _players[_next_channel]
	_next_channel = posmod(_next_channel + 1, _players.size())
	player.stop()
	player.stream = _streams[sound_id] as AudioStreamWAV
	player.volume_db = clampf(volume_db, -36.0, 0.0)
	player.play()

func _build_wave(sound_id: String) -> AudioStreamWAV:
	var duration: float = 0.24
	match sound_id:
		"wind":
			duration = 0.62
		"rain":
			duration = 0.48
		"lightning":
			duration = 0.78
		"combo":
			duration = 0.82
		"rescue":
			duration = 0.58
		"boss":
			duration = 1.05
		"victory":
			duration = 1.10
		"failure":
			duration = 0.82
		"mission_start":
			duration = 0.56
		"ui_click":
			duration = 0.11

	var count: int = int(SAMPLE_RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sound_id.hash() & 0x7fffffff)
	var previous_noise: float = 0.0

	for index in range(count):
		var time_value: float = float(index) / float(SAMPLE_RATE)
		var normalized_time: float = time_value / duration
		var fade_out: float = pow(maxf(0.0, 1.0 - normalized_time), 1.55)
		var sample_value: float = 0.0

		match sound_id:
			"wind":
				var noise_value: float = rng.randf_range(-1.0, 1.0)
				previous_noise = lerpf(previous_noise, noise_value, 0.075)
				var sweep_frequency: float = lerpf(420.0, 155.0, normalized_time)
				sample_value = (sin(TAU * sweep_frequency * time_value) * 0.22 + previous_noise * 0.48) * fade_out
			"rain":
				var drop_cycle: float = fmod(time_value, 0.095)
				var drop_envelope: float = exp(-drop_cycle * 34.0)
				var drop_frequency: float = 780.0 + float(int(time_value * 100.0) % 5) * 125.0
				sample_value = sin(TAU * drop_frequency * drop_cycle) * drop_envelope * fade_out * 0.48
			"lightning":
				var noise_value: float = rng.randf_range(-1.0, 1.0)
				var crack: float = exp(-time_value * 8.0)
				var rumble: float = sin(TAU * lerpf(95.0, 42.0, normalized_time) * time_value) * exp(-time_value * 2.3)
				sample_value = (noise_value * crack * 0.72 + rumble * 0.36) * fade_out
			"combo":
				var note_index: int = mini(2, int(normalized_time * 3.0))
				var frequencies: Array[float] = [440.0, 554.37, 659.25]
				var local_phase: float = fmod(normalized_time * 3.0, 1.0)
				var envelope: float = minf(1.0, local_phase * 12.0) * fade_out
				sample_value = sin(TAU * frequencies[note_index] * time_value) * envelope * 0.38
			"rescue":
				var frequency: float = lerpf(320.0, 760.0, normalized_time)
				sample_value = sin(TAU * frequency * time_value) * fade_out * 0.42
			"boss":
				var low: float = sin(TAU * 54.0 * time_value) * 0.38
				var upper: float = sin(TAU * 108.0 * time_value) * 0.16
				var noise_value: float = rng.randf_range(-1.0, 1.0) * 0.18
				sample_value = (low + upper + noise_value) * fade_out
			"victory":
				var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
				var note_index: int = mini(3, int(normalized_time * 4.0))
				sample_value = sin(TAU * notes[note_index] * time_value) * fade_out * 0.34
			"failure":
				var frequency: float = lerpf(440.0, 150.0, normalized_time)
				sample_value = sin(TAU * frequency * time_value) * fade_out * 0.37
			"mission_start":
				var rise: float = lerpf(210.0, 520.0, normalized_time)
				sample_value = (sin(TAU * rise * time_value) * 0.32 + sin(TAU * rise * 0.5 * time_value) * 0.14) * fade_out
			"ui_click":
				var click_frequency: float = lerpf(1150.0, 620.0, normalized_time)
				sample_value = sin(TAU * click_frequency * time_value) * fade_out * 0.28

		var normalized_sample: float = clampf(sample_value, -0.94, 0.94)
		pcm.encode_s16(index * 2, int(normalized_sample * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.data = pcm
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream
