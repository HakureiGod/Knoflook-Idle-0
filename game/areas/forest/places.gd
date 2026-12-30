class_name ForestPlaces
extends Node3D
## The ruins, the shrine, and the chest the golden deer brought you to, standing in the Forest.

const SHRINE := "shrine"
const CHEST := "deer_chest"
const SHRINE_PICTURES := 5
const SHRINE_EACH := 0.18  # seconds
const CHEST_PICTURE := "big_chest_closed"
const STAR := Color("fff6c8")
const NOWHERE := Vector3(-500.0, 0.0, -500.0)

var _rules: ForestRules
var _batch: SpriteBatch
var _time := 0.0
var _numbers: Dictionary[String, int] = {}


## light: gives a look the light of this place.
func _init(rules: ForestRules, light: Callable) -> void:
	_rules = rules
	var pictures := {}
	for picture: String in ["ruin", "shrine_broken", CHEST_PICTURE]:
		pictures[StringName(picture)] = Art.picture(picture)
	for number: int in range(1, SHRINE_PICTURES + 1):
		pictures[StringName("shrine_%d" % number)] = Art.picture("shrine_%d" % number)
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), ids().size() + 1)
	for id: String in ids():
		_numbers[id] = _batch.add(StringName(picture(id)), Vector3(place(id).x, 0.0, place(id).y))
	_numbers[CHEST] = _batch.add(StringName(CHEST_PICTURE), NOWHERE)
	add_child(_batch)
	light.call(_batch.look())


## The ruins and the shrine.
static func ids() -> Array:
	return AreaList.content("forest").places.keys()


static func is_ruin(id: String) -> bool:
	return id in ids() and id != SHRINE


static func place(id: String) -> Vector2:
	var at: Array = AreaList.content("forest").places[id].at
	return Vector2(at[0], at[1])


## Nobody walks here.
static func area(id: String) -> Rect2:
	var size: Array = AreaList.content("forest").places[id].size
	return Rect2(place(id) - Vector2(float(size[0]) / 2.0, float(size[1])), Vector2(size[0], size[1]))


func picture(id: String) -> String:
	if id == CHEST:
		return CHEST_PICTURE
	if id != SHRINE:
		return "ruin"
	return "shrine_%d" % (floori(_time / SHRINE_EACH) % SHRINE_PICTURES + 1) if _rules.shrine.is_whole else "shrine_broken"


## Where it is, also the chest.
func foot(id: String) -> Vector2:
	return _rules.golden.chest.at if id == CHEST else place(id)


## The ones that are there now.
func all() -> Array:
	return ids() + ([] if _rules.golden.chest.is_empty() else [CHEST])


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 90.0)
	_batch.show_picture(_numbers[SHRINE], StringName(picture(SHRINE)))
	var chest := _rules.golden.chest
	_batch.move(_numbers[CHEST], NOWHERE if chest.is_empty() else Vector3(chest.at.x, 0.0, chest.at.y))


## A star where something waits for you, and what the shrine asks.
func draw(on: CanvasItem, world: ForestWorld, effects: ForestEffects) -> void:
	for id: String in ids():
		var middle := world.on_screen(place(id))
		if is_ruin(id) and _rules.ruins.has_find(id):
			ForestPlantShow.star(on, middle + Vector2(-4.0, -6.0), fposmod(_time * 0.7, 1.4), STAR, 4)
		elif id == SHRINE and not _rules.shrine.is_whole:
			effects.draw_text(on, middle - Vector2(0.0, 19.0), "Broken shrine", Color("ffd23f") if _rules.shrine.can_repair() else Color.WHITE)
		elif id == SHRINE and _rules.shrine.blessing == "":
			effects.draw_text(on, middle - Vector2(0.0, 28.0), "Choose a blessing", Color("9ff3ff"))
	if not _rules.golden.chest.is_empty():
		ForestPlantShow.show_far(on, world, _rules.golden.chest.at, 12.0, fposmod(_time * 0.9, 1.0), STAR)
