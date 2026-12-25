class_name ArcadeSFXEngine
extends Node
## Zero-bloat procedural 16-bit PCM WAV arcade sound synthesizer (60 FPS mobile-safe).
## Synthesizes Cash Register Ka-Ching, Shoplifter Siren, Combo/Swish Chime, Crate KO Thud,
## Van Dual-Tone Horn, and Nitro Turbo Whoosh in <12ms at startup.

var _streams: Dictionary = {}
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = -6.0
	add_child(_player)
	_streams["kaching"] = _synth_dual_bell(1480.0, 2220.0, 0.24)
	_streams["combo"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.26)
	_streams["siren"] = _synth_sweep(520.0, 1180.0, 0.34)
	_streams["ko"] = _synth_sweep(190.0, 52.0, 0.20)
	_streams["honk"] = _synth_dual_bell(340.0, 425.0, 0.26)
	_streams["nitro"] = _synth_sweep(260.0, 920.0, 0.28)


func play_sfx(key: String) -> void:
	if _player == null or not _streams.has(key):
		return
	_player.stream = _streams[key] as AudioStreamWAV
	_player.play()


func _make_wav(samples: PackedByteArray, rate: int = 22050) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = samples
	return w


func _synth_dual_bell(f1: float, f2: float, dur: float, rate: int = 22050) -> AudioStreamWAV:
	var n: int = int(dur * float(rate))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var env: float = exp(-t * 9.5)
		var v: float = (sin(TAU * f1 * t) * 0.55 + sin(TAU * f2 * t) * 0.45) * env
		var s: int = clampi(int(v * 26000.0), -32767, 32767)
		buf.encode_s16(i * 2, s)
	return _make_wav(buf, rate)


func _synth_arpeggio(freqs: Array, dur: float, rate: int = 22050) -> AudioStreamWAV:
	var n: int = int(dur * float(rate))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var step: int = maxi(1, n / maxi(1, freqs.size()))
	for i in range(n):
		var idx: int = mini(freqs.size() - 1, i / step)
		var f: float = float(freqs[idx])
		var t: float = float(i) / float(rate)
		var env: float = clampf(1.0 - (t / dur), 0.0, 1.0)
		var v: float = sin(TAU * f * t) * env * 0.7
		buf.encode_s16(i * 2, clampi(int(v * 26000.0), -32767, 32767))
	return _make_wav(buf, rate)


func _synth_sweep(f_start: float, f_end: float, dur: float, rate: int = 22050) -> AudioStreamWAV:
	var n: int = int(dur * float(rate))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var phase: float = 0.0
	for i in range(n):
		var frac: float = float(i) / float(maxi(1, n))
		var f: float = lerpf(f_start, f_end, frac)
		phase += TAU * f / float(rate)
		var env: float = sin(PI * frac)
		var v: float = sin(phase) * env * 0.72
		buf.encode_s16(i * 2, clampi(int(v * 26000.0), -32767, 32767))
	return _make_wav(buf, rate)
