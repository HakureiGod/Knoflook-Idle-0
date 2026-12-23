class_name TreeLight
extends RefCounted
## Gives trees and bushes a light and a dark side, in two flat greens over the drawing.

const LIGHT := Color("4fae78")
const DARK := Color("25705a")
## How much of the picture's height the leaves take, from the top.
const LEAVES: Dictionary[String, float] = {"oak_tree": 0.68, "bush": 1.0}
## The light comes from the left: the middle of the lit part, as a share of the leaves.
const LIT_MIDDLE := 0.42
const LIT_SIZE := 0.42
const DARK_FROM := 1.0


## The picture with light on it, or the plain picture for things that aren't leaves.
static func lit(picture: String) -> Texture2D:
	var plain := Art.picture(picture)
	if not LEAVES.has(picture):
		return plain
	var image := plain.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var leaves := Vector2(image.get_width(), image.get_height() * LEAVES[picture])
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color := image.get_pixel(x, y)
			if not _is_leaf(color):
				continue
			var away := (Vector2(x, y) - leaves * LIT_MIDDLE) / (leaves * LIT_MIDDLE)
			var ragged := (x * 3 + y * 5) % 4 * 0.05
			var distance := away.length_squared() + ragged
			if distance > DARK_FROM:
				image.set_pixel(x, y, DARK)
			elif distance < LIT_SIZE:
				image.set_pixel(x, y, LIGHT)
	return ImageTexture.create_from_image(image)


## The flat green of the leaves, not the dark lines or the trunk.
static func _is_leaf(color: Color) -> bool:
	return color.a > 0.5 and color.g > color.r * 1.5 and color.g > 0.4
