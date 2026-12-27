class_name ForestSled
extends Node3D
## Your sled: it follows you through the Forest, and the logs of the trees you chop land on it. They are in your bag at
## once; the sled only shows them, and is empty again when you come back into the Forest.

const BEHIND := 1.25  # metres
## Its rope is this much longer when you walk up or down, so it never hides you.
const LONGER := 1.7
const MOST := 6
const SIZE := Vector2i(36, 30)
## Where each log lies, from the left bottom corner of the sled, in art pixels: three, then two, then one.
const PLACES: Array[Vector2i] = [Vector2i(1, -10), Vector2i(8, -10), Vector2i(15, -10), Vector2i(5, -15), Vector2i(12, -15), Vector2i(8, -20)]

var at := Vector2.ZERO

var _light: Callable
var _batch: SpriteBatch
var _logs: Array[String] = []
var _faces_right := true


## light: gives a look the light of this place.
func _init(place: Vector2, light: Callable) -> void:
	_light = light
	at = place - Vector2(BEHIND, 0.0)
	_draw()


## It is on a rope, so it only moves when you are too far away.
func follow(place: Vector2) -> void:
	var away := (place - at) / Vector2(1.0, LONGER)
	if away.length() > BEHIND:
		if absf(away.x) > 0.3:
			_faces_right = away.x > 0.0
		at = place - away.normalized() * BEHIND * Vector2(1.0, LONGER)
	_batch.move(0, Vector3(at.x, 0.0, at.y))
	_batch.show_picture(0, &"right" if _faces_right else &"left")


## picture: of the log.
func load_log(picture: String) -> void:
	if _logs.size() < MOST:
		_logs.append(picture)
		_draw()


func count() -> int:
	return _logs.size()


func unload() -> void:
	_logs.clear()
	_draw()


func _draw() -> void:
	if _batch:
		_batch.queue_free()
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var sled := Art.picture("sled").get_image()
	sled.convert(Image.FORMAT_RGBA8)
	image.blend_rect(sled, Rect2i(Vector2i.ZERO, sled.get_size()), Vector2i(1, SIZE.y - sled.get_height()))
	for number: int in _logs.size():
		var piece := Art.picture(_logs[number]).get_image()
		piece.convert(Image.FORMAT_RGBA8)
		image.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(PLACES[number].x, SIZE.y + PLACES[number].y - piece.get_height()))
	var turned: Image = image.duplicate()
	turned.flip_x()
	_batch = SpriteBatch.new(SpriteSheet.new({&"right": ImageTexture.create_from_image(image), &"left": ImageTexture.create_from_image(turned)}), 1, 0.0, true)
	_batch.add(&"right" if _faces_right else &"left", Vector3(at.x, 0.0, at.y))
	add_child(_batch)
	_light.call(_batch.look())
