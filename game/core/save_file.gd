class_name SaveFile
extends RefCounted
## Writes the game to one file, and keeps the one before it as a backup. A new save is first written next
## to the old one, so a phone that dies halfway never breaks your progress.

const BACKUP := ".backup"
const FRESH := ".new"
const BROKEN := ".broken"

var _path: String


func _init(path: String = "user://save.json") -> void:
	_path = path


func write(data: Dictionary) -> bool:
	var file := FileAccess.open(_path + FRESH, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(data))
	file.close()
	if not written or _read(_path + FRESH).is_empty():
		return false
	# A broken save never replaces a good backup.
	if not _read(_path).is_empty():
		DirAccess.rename_absolute(_path, _path + BACKUP)
	return DirAccess.rename_absolute(_path + FRESH, _path) == OK


## The saved game, or the backup if that one is broken. {} for a new player.
func read() -> Dictionary:
	var data := _read(_path)
	if not data.is_empty():
		return data
	if FileAccess.file_exists(_path):
		DirAccess.rename_absolute(_path, _path + BROKEN)  # kept, to find out what went wrong
	return _read(_path + BACKUP)


func erase() -> void:
	for ending: String in ["", BACKUP, FRESH]:
		if FileAccess.file_exists(_path + ending):
			DirAccess.remove_absolute(_path + ending)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data if json.data.has("version") else {}
