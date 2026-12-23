class_name Outline
extends RefCounted
## Draws a line of one pixel round a picture when the game starts, so the picture's own file stays clean.


static func around(picture: Texture2D, color: Color) -> ImageTexture:
	var from := picture.get_image()
	from.convert(Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, from.get_size())
	var image := Image.create_empty(whole.size.x + 2, whole.size.y + 2, false, Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var beside := Vector2i(x - 1, y - 1) + side
				if whole.has_point(beside) and from.get_pixelv(beside).a > 0.5:
					image.set_pixel(x, y, color)
					break
	image.blend_rect(from, whole, Vector2i.ONE)
	return ImageTexture.create_from_image(image)
