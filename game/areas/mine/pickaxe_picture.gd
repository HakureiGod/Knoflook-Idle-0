class_name MinePickaxePicture
extends RefCounted
## Puts the picture of your pickaxe together from its parts. The old head and handle are Dennis' own
## drawing; the other parts are placeholders in the same colours, made in code.

const COLORS: Dictionary[String, Color] = {
	"a": Color("000000"), "b": Color("8b9bb4"), "c": Color("3a4466"), "d": Color("5a6988"),
	"e": Color("c0cbdc"), "w": Color("733e39"), "v": Color("b86f50"), "y": Color("ead4aa"), "z": Color("c28569"),
	"k": Color("4d5063"), "r": Color("ff5a3c"),
}
const GEM_COLORS: Dictionary[String, Color] = {"amethyst": Color("b55cf0"), "topaz": Color("ffd83d")}
## Your metals after the first one, in the place of these letters of COLORS.
const METALS: Array[Dictionary] = [
	{},
	{"b": Color("d87644"), "c": Color("7a3b17"), "d": Color("be4a2f"), "e": Color("ffc66e")},
	{"b": Color("bf8848"), "c": Color("5f3f1a"), "d": Color("9a682d"), "e": Color("ead4aa")},
	{"b": Color("aebccd"), "c": Color("4a586e"), "d": Color("7f90a8"), "e": Color("ffffff")},
]
## A better handle, in the place of these letters.
const WOODS: Dictionary[String, Dictionary] = {
	"": {},
	"oak": {"w": Color("b86f50"), "v": Color("ead4aa"), "y": Color("e4a672"), "z": Color("b86f50"), "k": Color("b86f50")},
	"blue_oak": {"w": Color("7a5c86"), "v": Color("c9a3bd"), "y": Color("c9a3bd"), "z": Color("7a5c86"), "k": Color("7a5c86")},
}
const WIDTH := 16
## The handle starts at this column.
const HANDLE_AT := 6
## How much of the gem's colour the metal takes on.
const GLOW := 0.35
const METAL := "bde"

const HEADS: Dictionary[String, Array] = {
	"": [
		"....aaaaaaaa....",
		"..aabbaccabbaa..",
		".abbbbaccabbbba.",
		"abbaaaaccaaaabba",
		"aaa...acca...aaa",
	],
	"hammer": [
		".aaaaa....aaaaa.",
		"aeebbaaaaaabbeea",
		"abbbbaaccaabbbba",
		"abbbbaaccaabbbba",
		"abddbaaccaabddba",
		"addddaaaaaadddda",
		".aaaaaaccaaaaaa.",
	],
	"chisel": [
		"......aaaa......",
		".aaaaaaccaaaaa..",
		"aeebbbaccabbbba.",
		".aabbbaccabbbdba",
		"...aaaaccaaaabda",
		"......acca..abda",
		"............aba.",
		"............aa..",
	],
}
## The first row of a handle comes right under the row of the head with this number.
const NECKS: Dictionary[String, int] = {"": 4, "hammer": 6, "chisel": 5}
const HANDLES: Dictionary[String, Array] = {
	"": [".dd.", ".cc.", ".cc.", ".cc.", ".cc.", ".dd.", "acca", "acca", "acca", "aaaa"],
	"long": [
		"awwa", "awwa", "avwa", "awwa", "awwa", "awva", "awwa", "awwa", "avwa", "awwa", "adda", "acca", "acca",
		"acca", "adda", "aaaa",
	],
	"light": ["ayya", "ayya", "azza", "ayya", "ayya", "azza", "ayya", "aaaa"],
	"heavy": ["addddda", "abbbbba", "adkkkda", "adkkkda", "abbbbba", "adkkkda", "adkkkda", "abbbbba", "adrkrda", "adkkkda", "abbbbba", "aaaaaaa"],
}


static func make(head: String, handle: String, gem: String, metal := 0, wood := "") -> ImageTexture:
	var neck: int = NECKS.get(head, NECKS[""])
	var handle_rows: Array = HANDLES.get(handle, HANDLES[""])
	var image := Image.create_empty(WIDTH, neck + 1 + handle_rows.size(), false, Image.FORMAT_RGBA8)
	_draw(image, handle_rows, Vector2i(HANDLE_AT - (handle_rows[0].length() - 4) / 2, neck + 1), Color.TRANSPARENT, 0, wood)
	_draw(image, HEADS.get(head, HEADS[""]), Vector2i.ZERO, gem_color(gem), metal)
	if gem != "":
		for y: int in 4:
			for x: int in 4:
				var is_corner := (x == 0 or x == 3) and (y == 0 or y == 3)
				var is_edge := x == 0 or x == 3 or y == 0 or y == 3
				if not is_corner:
					var shade := Color.WHITE if x == 1 and y == 1 else gem_color(gem)
					image.set_pixel(HANDLE_AT + x, neck - 4 + y, Color.BLACK if is_edge else shade)
	return ImageTexture.create_from_image(image)


## The picture of one part, for the window.
static func of_part(slot: String, id: String, metal := 0, wood := "") -> Texture2D:
	if slot == MinePickaxe.GEM:
		return Art.picture(id) if id != "" else _nothing()
	var rows: Array = HEADS[id] if slot == MinePickaxe.HEAD else HANDLES[id]
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	_draw(image, rows, Vector2i.ZERO, Color.TRANSPARENT, metal if slot == MinePickaxe.HEAD else 0, wood)
	return ImageTexture.create_from_image(image)


static func gem_color(gem: String) -> Color:
	return GEM_COLORS.get(gem, Color.TRANSPARENT)


static func _nothing() -> Texture2D:
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 3, 6, 2), COLORS["d"])
	return ImageTexture.create_from_image(image)


static func _draw(image: Image, rows: Array, at: Vector2i, glow: Color, metal := 0, wood := "") -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if not COLORS.has(row[x]):
				continue
			var color: Color = WOODS[wood].get(row[x], METALS[metal].get(row[x], COLORS[row[x]]))
			if glow.a > 0.0 and row[x] in METAL:
				color = color.lerp(glow, GLOW)
			image.set_pixel(at.x + x, at.y + y, color)
