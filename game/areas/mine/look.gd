class_name MineLook
## How the rock looks at each depth. The Caverns are Dennis' own blocks, in cold blue-grey.

const COLD: Dictionary[Color, Color] = {
	Color("754842"): Color("546175"),
	Color("71413b"): Color("4e5b6f"),
	Color("5d342f"): Color("3e4a5c"),
	Color("512c28"): Color("333c4d"),
	Color("422433"): Color("2a3042"),
	Color("532a34"): Color("363e52"),
	Color("5c363e"): Color("414c60"),
	Color("5d2e3b"): Color("435065"),
	Color("4c3043"): Color("333c4f"),
	Color("2c1a2e"): Color("1f2331"),
	Color("4c2036"): Color("2f3649"),
}
## Pictures of rock. Others stay as they are.
const ROCK: Array[String] = ["blocks_", "background_", "dig_"]

static var _made: Dictionary[String, Texture2D] = {}
static var _first := 0


## The first row of The Caverns.
static func first_cold_row() -> int:
	if _first == 0:
		var content := AreaList.content("mine")
		var rows := int(content.room_rows) + 1
		_first = (int(content.boss.row) / rows + 1) * rows
	return _first


static func is_cold(row: int) -> bool:
	return row >= first_cold_row()


## The picture with this name, for rock in this row.
static func at(name: String, row: int) -> Texture2D:
	if not is_cold(row) or not ROCK.any(func(start: String) -> bool: return name.begins_with(start)):
		return Art.picture(name)
	if not _made.has(name):
		_made[name] = recolored(Art.picture(name), COLD)
	return _made[name]


static func recolored(picture: Texture2D, colors: Dictionary[Color, Color]) -> Texture2D:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0 and colors.has(color):
				image.set_pixel(x, y, colors[color])
	return ImageTexture.create_from_image(image)
