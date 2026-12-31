class_name GroundShadows
extends RefCounted
## One picture of the ground with the shadows of everything that stands on it, 16 pixels per metre.

const PIXELS_PER_METRE := 16.0
## Half the width of each thing's shadow, in art pixels.
const WIDTHS: Dictionary[String, int] = {
	"oak_tree": 18, "willow_tree": 18, "oak_tree_young": 9, "oak_tree_stump": 9, "bush": 8, "forest_rock": 8, "forest_rock_cracked": 8, "oak_stump": 7, "small_rock": 4,
}
const FLATNESS := 0.5
const TO_THE_RIGHT := 0.35
const ROOM := 2.0

var texture: ImageTexture
var area := Rect2()

var _still: Image


## items: {picture, foot} of everything that stands on the ground.
func _init(items: Array[Dictionary]) -> void:
	if not items.is_empty():
		area = Rect2(_on_ground(items[0].foot), Vector2.ZERO)
	for item: Dictionary in items:
		area = area.expand(_on_ground(item.foot))
	area = area.grow(ROOM)
	var pixels := Vector2i((area.size * PIXELS_PER_METRE).ceil())
	area.size = Vector2(pixels) / PIXELS_PER_METRE
	_still = Image.create_empty(pixels.x, pixels.y, false, Image.FORMAT_R8)
	_add(_still, items)
	texture = ImageTexture.create_from_image(_still)


## Shows these as well, in place of the ones from the last time. The rest stays as it is, so this is quick.
func show_also(items: Array[Dictionary]) -> void:
	var image: Image = _still.duplicate()
	_add(image, items)
	texture.update(image)


func _add(image: Image, items: Array[Dictionary]) -> void:
	for item: Dictionary in items:
		if WIDTHS.has(item.picture):
			var middle := Vector2i((_on_ground(item.foot) - area.position) * PIXELS_PER_METRE)
			_add_shadow(image, middle, WIDTHS[item.picture])


func area_for_shader() -> Vector4:
	return Vector4(area.position.x, area.position.y, area.size.x, area.size.y)


func _add_shadow(image: Image, middle: Vector2i, half_width: int) -> void:
	var half_height := roundi(half_width * FLATNESS)
	for y: int in range(-half_height, half_height + 1):
		var half_row := roundi(half_width * sqrt(1.0 - pow(float(y) / (half_height + 0.5), 2.0)))
		var left := middle.x + roundi(half_width * TO_THE_RIGHT) - half_row
		image.fill_rect(Rect2i(left, middle.y + y, half_row * 2 + 1, 1), Color.RED)


func _on_ground(foot: Vector3) -> Vector2:
	return Vector2(foot.x, foot.z)
