class_name ForestFire
extends Node3D
## The campfire on your camp, with a pot over it. Here you cook what you picked.

const ID := "campfire"
const FLAMES := 3
const EACH := 0.16  # seconds for one picture of the fire

var _batch: SpriteBatch
var _time := 0.0


## light: gives a look the light of this place.
func _init(light: Callable) -> void:
	var pictures := {}
	for number: int in range(1, FLAMES + 1):
		pictures[picture_name(number)] = Art.picture(picture_name(number))
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_batch.add(picture_name(1), Vector3(place().x, 0.0, place().y))
	add_child(_batch)
	light.call(_batch.look())


static func picture_name(number: int) -> StringName:
	return StringName("%s_%d" % [ID, number])


static func place() -> Vector2:
	var at: Array = AreaList.content("forest").campfire.place
	return Vector2(at[0], at[1])


## Nobody walks here.
static func area() -> Rect2:
	var size: Array = AreaList.content("forest").campfire.size
	return Rect2(place() - Vector2(float(size[0]) / 2.0, float(size[1])), Vector2(size[0], size[1]))


## Where you stand to cook.
static func door() -> Vector2:
	return place() + Vector2(0.0, 0.9)


static func high() -> int:
	return Art.picture(picture_name(1)).get_height()


## On the screen, from its foot.
static func box() -> Rect2:
	var size := Art.picture(picture_name(1)).get_size()
	return Rect2(-size.x / 2.0, -size.y, size.x, size.y)


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_batch.show_picture(0, picture_name(floori(_time / EACH) % FLAMES + 1))
