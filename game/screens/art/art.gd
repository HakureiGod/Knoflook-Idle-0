class_name Art
extends RefCounted
## Every picture of the game, by name. The pictures sit on sheets in assets/art, and
## content/art.json says where each one is and who made it.

const CONTENT := "res://content/art.json"
const SHEET_FOLDER := "res://assets/art/"

## Who made a picture: drawn by Dennis, a recolour or small change of one of his, or
## one that waits for his own drawing.
const MADE_BY: Array[String] = ["yours", "changed", "placeholder"]

static var _sheets: Array = []
static var _pictures: Dictionary[String, AtlasTexture] = {}


## The sheets in order: {id, title, pictures: {name: {at: [x, y, width, height], from, old}}}.
static func sheets() -> Array:
	if _sheets.is_empty():
		var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT))
		_sheets = content.sheets
	return _sheets


## One picture, such as picture("ore_copper"). Null, with an error, when there is none.
static func picture(name: String) -> AtlasTexture:
	if _pictures.is_empty():
		_cut_sheets()
	if not _pictures.has(name):
		push_error("There is no picture called '%s' in %s" % [name, CONTENT])
		return null
	return _pictures[name]


## Where a picture is on its sheet, from its line in the content file.
static func region(entry: Dictionary) -> Rect2i:
	var at: Array = entry.at
	return Rect2i(int(at[0]), int(at[1]), int(at[2]), int(at[3]))


static func _cut_sheets() -> void:
	for sheet: Dictionary in sheets():
		var texture: Texture2D = load(SHEET_FOLDER + str(sheet.id) + ".png")
		var pictures: Dictionary = sheet.pictures
		for name: String in pictures:
			var cut := AtlasTexture.new()
			cut.atlas = texture
			cut.region = region(pictures[name])
			_pictures[name] = cut
