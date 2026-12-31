class_name ForestCrewShow
extends Node3D
## Your Workers in the Forest, each with their own colour, face and axe.

const HOPS := 3.0  # per second
const HOP := 0.12  # metres
const SIGN_HIGH := 27.0  # art pixels

var _rules: ForestRules
var _light: Callable
## For each: {batch, walked_for}.
var _people: Dictionary[Worker, Dictionary] = {}


## light: gives a look the light of this place.
func _init(rules: ForestRules, light: Callable) -> void:
	_rules = rules
	_light = light
	rules.crew.dressed.connect(_on_dressed)


func pass_time(delta: float) -> void:
	var there := _rules.helpers.crew()
	for who: Worker in _people.keys():
		if who not in there:
			_forget(who)
	_rules.helpers.pass_time(delta)
	for who: Worker in there:
		if not _people.has(who):
			_add(who)
		var shown := _rules.helpers.shown(who)
		var person := _people[who]
		person.walked_for = person.walked_for + delta if shown.is_walking else 0.0
		var hop := absf(sin(person.walked_for * PI * HOPS)) * HOP
		person.batch.move(0, Vector3(shown.at.x, hop - _rules.depth_at(shown.at), shown.at.y))
		person.batch.show_picture(0, ForestPictures.pose_name(_pose(shown), shown.faces_right))


func feet() -> PackedVector2Array:
	var all: PackedVector2Array = []
	for who: Worker in _people:
		all.append(_rules.helpers.shown(who).at)
	return all


## A small sign over everyone who can't go on, or is slow.
func draw_signs(on: CanvasItem, world: ForestWorld) -> void:
	for who: Worker in _people:
		var trouble := _rules.helpers.trouble(who)
		if trouble == "":
			continue
		var is_full := trouble == ForestHelpers.LIMIT
		var picture: Texture2D = Art.picture("oak_log") if is_full else AxePicture.make(who.metal_of("axe"))
		var size := picture.get_size() + Vector2(6, 6)
		var at := (world.on_screen(_rules.helpers.shown(who).at) - Vector2(size.x / 2.0, SIGN_HIGH + size.y)).round()
		on.draw_rect(Rect2(at + Vector2(1, 0), size - Vector2(2, 0)), Color.BLACK)
		on.draw_rect(Rect2(at + Vector2(0, 1), size - Vector2(0, 2)), Color.BLACK)
		on.draw_rect(Rect2(at + Vector2.ONE, size - Vector2(2, 2)), Color("f4efe2"))
		on.draw_rect(Rect2(at + Vector2(size.x / 2.0 - 2.0, size.y).floor(), Vector2(4, 2)), Color.BLACK)
		on.draw_texture(picture, at + Vector2(3, 3))
		if not is_full:  # there is something wrong with the axe
			on.draw_rect(Rect2(at + Vector2(size.x - 6.0, 2.0), Vector2(3, 6)), Color("e43b44"))
			on.draw_rect(Rect2(at + Vector2(size.x - 6.0, 10.0), Vector2(3, 3)), Color("e43b44"))


func _pose(shown: Dictionary) -> String:
	if shown.struck_for < ForestYou.STRIKES_FOR:
		return "down_1" if shown.struck_for < 0.04 else "down_2"
	if shown.tree == ForestHelpers.NONE or shown.is_walking:
		return "rest"
	return "rest" if shown.share < 0.35 else "up_1" if shown.share < 0.5 else "up_2" if shown.share < 0.6 else "up_3" if shown.share < 0.7 else "top"


func _add(who: Worker) -> void:
	var batch := SpriteBatch.new(SpriteSheet.new(ForestPictures.worker(who)), 1, 0.0, true)
	batch.add(ForestPictures.pose_name("rest", true), Vector3.ZERO)
	add_child(batch)
	_light.call(batch.look())
	_people[who] = {"batch": batch, "walked_for": 0.0}


func _forget(who: Worker) -> void:
	_people[who].batch.queue_free()
	_people.erase(who)


## They come back in their new clothes.
func _on_dressed(who: Worker) -> void:
	if _people.has(who):
		_forget(who)
