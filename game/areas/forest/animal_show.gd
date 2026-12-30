class_name ForestAnimalShow
extends Node3D
## The animal that eats near you and the golden deer: their pictures, and the signs over them that tell you when to stand
## still.

const EATS_EACH := 0.32  # seconds for one picture
const RUNS_EACH := 0.11
const HOP := 0.35  # metres
const FAR := 30.0  # metres: further away you don't see it at the edge of the screen
const NOTICED := Color("ffd23f")
const SCARED := Color("e43b44")
const HEART := Color("ff6b81")
const GOLD := Color("fff6c8")
const EYE: Array[String] = ["..#####..", ".#ooooo#.", "#oo##ooo#", "#oo##ooo#", ".#ooooo#.", "..#####.."]
const LOVE: Array[String] = [".##.##.", "#oo#oo#", "#ooooo#", ".#ooo#.", "..#o#..", "...#..."]
const HIDDEN := Vector3(-500.0, 0.0, -500.0)

var _rules: ForestRules
var _batch: SpriteBatch
var _time := 0.0


## light: gives a look the light of this place.
func _init(rules: ForestRules, light: Callable) -> void:
	_rules = rules
	var pictures := {}
	for kind: String in AreaList.content("forest").animals.kinds.keys() + ["golden_deer"]:
		for pose: String in ["eat_1", "eat_2", "look", "run_1", "run_2"]:
			var picture := Art.picture("%s_%s" % [kind, pose])
			var image := picture.get_image()
			image.flip_x()
			pictures[_name(kind, pose, false)] = picture
			pictures[_name(kind, pose, true)] = ImageTexture.create_from_image(image)
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), 2)
	for number: int in 2:
		_batch.add(_name("deer", "look", false), HIDDEN)
	add_child(_batch)
	light.call(_batch.look())


static func _name(kind: String, pose: String, right: bool) -> StringName:
	return StringName("%s_%s_%s" % [kind, pose, "right" if right else "left"])


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 600.0)
	_show(0, _rules.animals.now)
	_show(1, _rules.golden.now)


func _show(number: int, animal: Dictionary) -> void:
	if animal.is_empty():
		_batch.move(number, HIDDEN)
		return
	var runs: bool = animal.is_running if animal.has("is_running") else animal.state in [ForestAnimals.State.COMES, ForestAnimals.State.LEAVES]
	var pose := "look"
	var up := 0.0
	if runs:
		pose = "run_%d" % (floori(_time / RUNS_EACH) % 2 + 1)
		up = HOP if pose == "run_2" else 0.0
	elif animal.has("state"):
		if animal.state == ForestAnimals.State.EATS:
			pose = "eat_%d" % (floori(_time / EATS_EACH) % 2 + 1)
		elif animal.state == ForestAnimals.State.HAPPY:
			up = absf(sin(animal.age * 7.0)) * 0.25
	_batch.move(number, Vector3(animal.at.x, up, animal.at.y))
	_batch.show_picture(number, _name(animal.kind, pose, animal.faces_right))


## If your finger is on it.
func is_at(finger: Vector2, world: ForestWorld) -> bool:
	for animal: Dictionary in [_rules.animals.now, _rules.golden.now]:
		if not animal.is_empty():
			var size := Art.picture("%s_look" % animal.kind).get_size()
			if Rect2(world.on_screen(animal.at) - Vector2(size.x / 2.0, size.y), size).grow(6.0).has_point(finger):
				return true
	return false


func draw(on: CanvasItem, world: ForestWorld) -> void:
	var animal := _rules.animals.now
	if not animal.is_empty():
		_draw_sign(on, world, animal)
	var golden := _rules.golden.now
	if not golden.is_empty():
		var foot := world.on_screen(golden.at)
		for number: int in 4:
			var beat := _time / 0.4 + number / 4.0
			var turn := floori(beat) * 2.4 + number * 1.7
			ForestPlantShow.star(on, foot + Vector2(cos(turn) * 17.0, -16.0 + sin(turn) * 15.0), fposmod(beat, 1.0), GOLD, 4)
		ForestPlantShow.show_far(on, world, golden.at, 16.0, fposmod(_time * 0.9, 1.0), GOLD)


func _draw_sign(on: CanvasItem, world: ForestWorld, animal: Dictionary) -> void:
	var foot := world.on_screen(animal.at)
	var screen := Rect2(Vector2.ZERO, on.get_viewport_rect().size)
	var is_leaving: bool = animal.state == ForestAnimals.State.LEAVES
	if not screen.has_point(foot - Vector2(0.0, 6.0)):
		if not is_leaving and animal.at.distance_to(world.middle()) < FAR:  # its face at the edge, so you know where it is
			var face := Art.picture("friend_%s" % animal.kind)
			var at := ForestPlantShow.to_edge(screen, world.toward(animal.at), 14.0)
			on.draw_texture(face, (at - face.get_size() / 2.0).round())
		return
	var top := foot - Vector2(0.0, Art.picture("%s_look" % animal.kind).get_height() + 10.0)
	match animal.state:
		ForestAnimals.State.HAPPY:
			_draw_rows(on, top - Vector2(0.0, 6.0 * minf(1.0, animal.age / 0.4)), LOVE, HEART)
		ForestAnimals.State.RISES:
			on.draw_rect(Rect2((top - Vector2(2, 4)).round(), Vector2(4, 10)), Color.BLACK)
			on.draw_rect(Rect2((top - Vector2(1, 3)).round(), Vector2(2, 5)), NOTICED)
			on.draw_rect(Rect2((top + Vector2(-1, 3)).round(), Vector2(2, 2)), NOTICED)
		ForestAnimals.State.LOOKS:
			_draw_rows(on, top, EYE, Color.WHITE if animal.alarm <= 0.0 else NOTICED.lerp(SCARED, animal.alarm) if fmod(_time, 0.2) < 0.13 else SCARED)


## middle: of the small picture. "#" is black, "o" the colour.
func _draw_rows(on: CanvasItem, middle: Vector2, rows: Array[String], color: Color) -> void:
	var from := (middle - Vector2(rows[0].length(), rows.size()) / 2.0).round()
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != ".":
				on.draw_rect(Rect2(from + Vector2(x, y), Vector2.ONE), color if rows[y][x] == "o" else Color.BLACK)
