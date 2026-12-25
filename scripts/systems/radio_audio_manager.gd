extends Node
## Plays tactile business SFX and seamless looping CC0 biome ambience soundscapes.

var _sfx_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _current_biome: String = ""
var is_muted: bool = false

func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -5.0
	add_child(_sfx_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)

	EconomyLedger.cash_changed.connect(_on_cash_changed)
	set_biome_ambience("downtown")

func set_muted(muted: bool) -> void:
	is_muted = muted
	_sfx_player.volume_db = -80.0 if muted else -5.0
	_ambience_player.volume_db = -80.0 if muted else -14.0

func play_sfx(sfx_name: String) -> void:
	if is_muted:
		return
	var path: String = "res://assets/audio/generated/sfx/%s.wav" % sfx_name
	if ResourceLoader.exists(path):
		_sfx_player.stream = load(path)
		_sfx_player.play()

func set_biome_ambience(biome_id: String) -> void:
	if biome_id == _current_biome:
		return
	_current_biome = biome_id
	var path: String = "res://assets/audio/generated/biomes/%s_ambience.wav" % biome_id
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_ambience_player.stream = st
		_ambience_player.play()

func _on_cash_changed(_new_c: int, delta_c: int, _reason: String) -> void:
	if delta_c > 0:
		play_sfx("cash_register")
