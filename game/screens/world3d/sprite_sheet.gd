class_name SpriteSheet
extends RefCounted
## Puts separate pictures together on one sheet when the game starts, so they can all be drawn in one go
## while each stays its own file to edit.

const WIDTH := 256
const GAP := 1

var texture: ImageTexture

var _places: Dictionary = {}


## pictures: name (StringName) to Texture2D.
func _init(pictures: Dictionary) -> void:
	var names := pictures.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool:
		return pictures[a].get_height() > pictures[b].get_height())
	var x := 0
	var y := 0
	var shelf := 0
	for key: StringName in names:
		var size := Vector2i((pictures[key] as Texture2D).get_size())
		if x + size.x > WIDTH:
			x = 0
			y += shelf + GAP
			shelf = 0
		_places[key] = Rect2i(Vector2i(x, y), size)
		x += size.x + GAP
		shelf = maxi(shelf, size.y)
	var image := Image.create_empty(WIDTH, maxi(1, y + shelf), false, Image.FORMAT_RGBA8)
	for key: StringName in names:
		var picture := (pictures[key] as Texture2D).get_image()
		picture.convert(Image.FORMAT_RGBA8)
		image.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), _places[key].position)
	texture = ImageTexture.create_from_image(image)


func has(picture: StringName) -> bool:
	return _places.has(picture)


func place(picture: StringName) -> Rect2i:
	return _places[picture]


## Where a picture is, in the form the sprite shader reads.
func shader_place(picture: StringName) -> Color:
	var at: Rect2i = _places[picture]
	return Color(at.position.x, at.position.y, at.size.x, at.size.y)
