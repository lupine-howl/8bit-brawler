extends Node
## Tiny procedural beeps (no sample files). Safe no-op if audio unavailable.

const SAMPLE_RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)


func jump() -> void:
	_blip(520.0, 0.06, 0.35)


func shoot() -> void:
	_blip(880.0, 0.04, 0.25)


func hit() -> void:
	_blip(180.0, 0.07, 0.4)


func kill() -> void:
	_sweep(220.0, 90.0, 0.18, 0.45)


func pickup() -> void:
	_blip(660.0, 0.05, 0.3)
	_blip(990.0, 0.06, 0.25, 0.04)


func round_end() -> void:
	_sweep(400.0, 600.0, 0.2, 0.35)


func victory() -> void:
	_blip(523.0, 0.08, 0.35)
	_blip(659.0, 0.08, 0.35, 0.09)
	_blip(784.0, 0.14, 0.4, 0.18)


func _blip(freq: float, duration: float, amp: float, delay: float = 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			_play_tone(freq, duration, amp)
		)
	else:
		_play_tone(freq, duration, amp)


func _sweep(freq_a: float, freq_b: float, duration: float, amp: float) -> void:
	var stream := _make_sweep(freq_a, freq_b, duration, amp)
	_play_stream(stream)


func _play_tone(freq: float, duration: float, amp: float) -> void:
	_play_stream(_make_tone(freq, duration, amp))


func _play_stream(stream: AudioStreamWAV) -> void:
	if stream == null or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.play()


func _make_tone(freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var n := maxi(int(SAMPLE_RATE * duration), 1)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := 1.0 - (float(i) / float(n))
		env = env * env
		var sample := int(clampf(sin(TAU * freq * t) * amp * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	return _wav_from_bytes(data)


func _make_sweep(freq_a: float, freq_b: float, duration: float, amp: float) -> AudioStreamWAV:
	var n := maxi(int(SAMPLE_RATE * duration), 1)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var u := float(i) / float(n)
		var freq := lerpf(freq_a, freq_b, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := 1.0 - u
		var sample := int(clampf(sin(phase) * amp * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	return _wav_from_bytes(data)


func _wav_from_bytes(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream
