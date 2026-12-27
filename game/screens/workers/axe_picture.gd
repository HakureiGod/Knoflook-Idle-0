class_name AxePicture
extends RefCounted
## The axe in every metal: Dennis' own drawing, with other colours for the blade.

## The light and the dark grey of the blade, and what they become.
const BLADE: Array[String] = ["9aa3ad", "4d545c"]
const METALS: Dictionary[String, Array] = {
	"copper": ["ffc66e", "d87644"],
	"bronze": ["ead4aa", "9a682d"],
	"iron": ["ffffff", "8fa0b8"],
}

static var _made: Dictionary[String, Texture2D] = {}


## metal: "" for your own old one.
static func make(metal: String) -> Texture2D:
	if metal == "":
		return Art.picture("axe")
	if not _made.has(metal):
		var colors: Dictionary[Color, Color] = {}
		for number: int in BLADE.size():
			colors[Color(BLADE[number])] = Color(METALS[metal][number])
		_made[metal] = Recolor.made(Art.picture("axe"), colors)
	return _made[metal]
