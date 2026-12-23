class_name AreaList
extends RefCounted
## All areas of the game. areas/areas.json lists their folders, one line each. A folder holds everything
## of its area: content.json, rules.gd, view.gd, window.gd and tests/. See docs/conventions.md.

const FOLDER := "res://areas/"

static var _ids: Array = []
static var _contents: Dictionary[String, Dictionary] = {}


static func ids() -> Array:
	if _ids.is_empty():
		_ids = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "areas.json"))
	return _ids


## Everything in the area's content.json: title, picture, its own numbers, and its items and unlocks.
static func content(id: String) -> Dictionary:
	if not _contents.has(id):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file(id, "content.json")))
		assert(data is Dictionary, "%s has no valid content.json" % id)
		_contents[id] = data if data is Dictionary else {}
	return _contents[id]


## The mine has its own tab. All other areas are cards on the Surface.
static func has_own_tab(id: String) -> bool:
	return content(id).get("own_tab", false)


static func file(id: String, part: String) -> String:
	return "%s%s/%s" % [FOLDER, id, part]


static func make_rules(id: String) -> AreaRules:
	var rules: AreaRules = load(file(id, "rules.gd")).new()
	rules.id = id
	rules.title = content(id).title
	return rules
