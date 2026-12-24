extends Node
## Plays tactile business SFX (cash register, scanner beep, pallet drop, UI click).

var _sfx_player: AudioStreamPlayer

func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)
	EconomyLedger.cash_changed.connect(_on_cash_changed)

func play_sfx(sfx_name: String) -> void:
	var path: String = "res://assets/audio/generated/sfx/%s.wav" % sfx_name
	if ResourceLoader.exists(path):
		_sfx_player.stream = load(path)
		_sfx_player.play()

func _on_cash_changed(_new_c: int, delta_c: int, _reason: String) -> void:
	if delta_c > 0:
		play_sfx("cash_register")
