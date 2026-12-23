class_name Content
extends RefCounted
## Reads the content files: all numbers and names of the game. Each file is read once.

const FOLDER := "res://content/"

static var _read: Dictionary[String, Dictionary] = {}


static func file(name: String) -> Dictionary:
	if not _read.has(name):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + name + ".json"))
		assert(data is Dictionary, "content/%s.json is missing or not valid" % name)
		_read[name] = data if data is Dictionary else {}
	return _read[name]


static func item(id: String) -> Dictionary:
	return file("items").get(id, {})


static func item_name(id: String) -> String:
	return item(id).get("name", id)
