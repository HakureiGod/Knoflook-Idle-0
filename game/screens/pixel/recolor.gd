class_name Recolor
extends RefCounted
## Gives a picture other colours when the game starts, so its own file stays as it is.


static func made(picture: Texture2D, colors: Dictionary[Color, Color]) -> Texture2D:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0 and colors.has(color):
				image.set_pixel(x, y, colors[color])
	return ImageTexture.create_from_image(image)
