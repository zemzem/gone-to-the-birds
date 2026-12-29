extends Node
## Save/Load autoload skeleton for user://save.json (version 1).
## Full serialization and deterministic world reconstruction implemented in P6.


func has_save() -> bool:
	return FileAccess.file_exists(Config.SAVE_PATH)


func save_game() -> bool:
	return false


func load_game() -> bool:
	return false
