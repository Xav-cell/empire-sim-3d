extends Node
## Atomic JSON save/load hooked to Android APPLICATION_PAUSED so progress never corrupts.

const SAVE_PATH: String = "user://empiresim_save.json"
const TMP_PATH: String = "user://empiresim_save.tmp"
const BAK_PATH: String = "user://empiresim_save.bak"

func _ready() -> void:
	load_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func save_game() -> bool:
	var payload: Dictionary = {
		"version": 1,
		"saved_unix": Time.get_unix_time_from_system(),
		"economy": EconomyLedger.serialize(),
		"time_weather": TimeWeatherManager.serialize()
	}
	var json_text: String = JSON.stringify(payload, "	")
	var f: FileAccess = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_text)
	f.flush()
	f.close()

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(
			ProjectSettings.globalize_path(SAVE_PATH),
			ProjectSettings.globalize_path(BAK_PATH)
		)
	var err: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(TMP_PATH),
		ProjectSettings.globalize_path(SAVE_PATH)
	)
	return err == OK

func load_game() -> bool:
	var path_to_read: String = SAVE_PATH if FileAccess.file_exists(SAVE_PATH) else BAK_PATH
	if not FileAccess.file_exists(path_to_read):
		return false
	var raw: String = FileAccess.get_file_as_string(path_to_read)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if data.has("economy"):
		EconomyLedger.deserialize(data["economy"])
	if data.has("time_weather"):
		TimeWeatherManager.deserialize(data["time_weather"])
	return true
