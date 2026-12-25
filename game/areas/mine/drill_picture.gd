class_name DrillPicture
extends RefCounted
## Your Drill, that turns. The metal of its bit goes in the place of the grey one, in Dennis' own drawing.

const FRAMES := 5
## The three colours of the grey bit, from light to dark.
const GREY: Array[Color] = [Color8(96, 96, 136), Color8(51, 57, 65), Color8(25, 27, 31)]
const METALS: Dictionary[String, Array] = {
	"copper": [Color8(200, 116, 58), Color8(122, 59, 23), Color8(67, 32, 12)],
	"bronze": [Color8(191, 136, 72), Color8(110, 74, 34), Color8(62, 40, 18)],
	"iron": [Color8(154, 163, 173), Color8(77, 84, 92), Color8(42, 46, 50)],
}

static var _made: Dictionary[String, Array] = {}


## metal: of its bit, or "" for the old one. Returns all frames, to show one after the other.
static func frames(metal: String) -> Array:
	if not _made.has(metal):
		var all := []
		for number: int in FRAMES:
			all.append(_colored(Art.picture("drill_%d" % (number + 1)), metal))
		_made[metal] = all
	return _made[metal]


static func bit(metal: String) -> Texture2D:
	if metal in ["copper", "iron"]:
		return Art.picture("bit_" + metal)
	var name := "bit_" + metal
	if not _made.has(name):
		var whole: Texture2D = frames(metal)[0]
		var image := whole.get_image().get_region(Rect2i(2, 12, 11, 12))
		_made[name] = [ImageTexture.create_from_image(image)]
	return _made[name][0]


static func _colored(picture: Texture2D, metal: String) -> Texture2D:
	if metal == "":
		return picture
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			for shade: int in GREY.size():
				if image.get_pixel(x, y).is_equal_approx(GREY[shade]):
					image.set_pixel(x, y, METALS[metal][shade])
					break
	return ImageTexture.create_from_image(image)
