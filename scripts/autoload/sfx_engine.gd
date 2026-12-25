extends Node
## Procedural 16-bit PCM WAV tactile SFX (zero external asset failures).

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		_pool.append(p)
	_streams["pop"] = _make_tone(520.0, 860.0, 0.08, 0.45)
	_streams["beep"] = _make_tone(2150.0, 2150.0, 0.075, 0.40)
	_streams["kaching"] = _make_chord([1046.5, 1318.5, 1568.0], 0.28, 0.35)
	_streams["pickup"] = _make_tone(260.0, 420.0, 0.10, 0.40)
	_streams["trash"] = _make_tone(220.0, 110.0, 0.14, 0.42)
	_streams["door"] = _make_chord([659.25, 880.0], 0.24, 0.30)
	_streams["honk"] = _make_chord([349.2, 440.0], 0.32, 0.38)
	_streams["levelup"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.36, 0.34)
	_streams["click"] = _make_tone(700.0, 500.0, 0.04, 0.25)

func play(sfx_name: String) -> void:
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[sfx_name]
	p.play()

func _make_wav(samples: PackedByteArray, rate: int = 22050) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = samples
	return w

func _make_tone(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(rate)
		var env := sin(PI * minf(1.0, t * 8.0)) * (1.0 - t)
		var val := int(clampf(sin(phase) * amp * env, -1.0, 1.0) * 32000.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	return _make_wav(data, rate)

func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(n)
		var env := (1.0 - t) * (1.0 - t)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * (float(i) / float(rate)))
		s /= maxf(1.0, float(freqs.size()))
		var val := int(clampf(s * amp * env, -1.0, 1.0) * 32000.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	return _make_wav(data, rate)

func _make_arpeggio(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(n)
		var idx := mini(freqs.size() - 1, int(t * float(freqs.size())))
		var freq := float(freqs[idx])
		var env := 1.0 - t * 0.65
		var s := sin(TAU * freq * (float(i) / float(rate)))
		var val := int(clampf(s * amp * env, -1.0, 1.0) * 32000.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	return _make_wav(data, rate)
