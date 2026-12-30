class_name ForestPlantShow
extends Node3D
## The plants and mushrooms on the ground. They pop up when they grow, and a rare one sparkles from far away.

const ROOM := 24
const POP_FOR := 0.35
const BOX := Rect2(-10.0, -16.0, 20.0, 20.0)
const SPARKLE := Color("fff6c8")
const MOON := Color("e0d6ff")
const SPARKLES_EACH := 0.42  # seconds
const FAR := 34.0  # metres: further away you don't see it at the edge of the screen
const EDGE := 7.0  # art pixels

var _rules: ForestRules
var _batch: SpriteBatch
var _time := 0.0
## {plant: seconds since it grew} for the ones that grew while you look.
var _new: Array[Dictionary] = []


## light: gives a look the light of this place.
func _init(rules: ForestRules, light: Callable) -> void:
	_rules = rules
	var pictures := {}
	for kind: String in AreaList.content("forest").plants.kinds:
		pictures[StringName(kind)] = Art.picture(Content.item(kind).picture)
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), ROOM)
	add_child(_batch)
	light.call(_batch.look())
	rules.plants.grew.connect(func(plant: Dictionary) -> void: _new.append({"at": plant.at, "age": 0.0}))


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 600.0)
	for one: Dictionary in _new:
		one.age += delta
	_new = _new.filter(func(one: Dictionary) -> bool: return one.age < POP_FOR)
	var all := _rules.plants.all
	_batch.multimesh.visible_instance_count = mini(all.size(), ROOM)
	for number: int in _batch.multimesh.visible_instance_count:
		var at: Vector2 = all[number].at
		var up := 0.0
		for one: Dictionary in _new:
			if one.at == at:
				up = sin(one.age / POP_FOR * PI) * 0.35
		_batch.move(number, Vector3(at.x, up, at.y))
		_batch.show_picture(number, StringName(all[number].kind))


## The plant under your finger, or {}.
func at_finger(finger: Vector2, world: ForestWorld) -> Dictionary:
	var best := {}
	var nearest := INF
	for plant: Dictionary in _rules.plants.all:
		var foot := world.on_screen(plant.at)
		var far := finger.distance_to(foot - Vector2(0.0, 7.0))
		if far < nearest and Rect2(BOX.position + foot, BOX.size).has_point(finger):
			best = plant
			nearest = far
	return best


## Stars around a rare one, and at the edge of the screen when it stands outside of it.
func draw(on: CanvasItem, world: ForestWorld) -> void:
	var screen := Rect2(Vector2.ZERO, on.get_viewport_rect().size)
	for plant: Dictionary in _rules.plants.all:
		if not ForestPlants.is_rare(plant.kind):
			continue
		var foot := world.on_screen(plant.at) - Vector2(0.0, 8.0)
		var color := MOON if plant.kind == "moonflower" else SPARKLE
		if screen.has_point(foot):
			for number: int in 3:
				var beat := _time / SPARKLES_EACH + number / 3.0
				var turn := floori(beat) * 2.4 + number * 2.1
				star(on, foot + Vector2(cos(turn) * 12.0, sin(turn) * 11.0), fposmod(beat, 1.0), color, 4)
		elif _rules.plants.is_reached(plant.at):
			show_far(on, world, plant.at, 8.0, fposmod(_time * 0.9, 1.0), color)


## A star at the edge of the screen for something outside of it. high: its middle, in art pixels above the ground.
static func show_far(on: CanvasItem, world: ForestWorld, place: Vector2, high: float, share: float, color: Color) -> void:
	var screen := Rect2(Vector2.ZERO, on.get_viewport_rect().size)
	var at := world.on_screen(place) - Vector2(0.0, high)
	if not screen.has_point(at) and place.distance_to(world.middle()) < FAR:
		star(on, to_edge(screen, world.toward(place), EDGE), share, color, 5)


## The place at the edge of the screen on the way to this one.
static func to_edge(screen: Rect2, at: Vector2, edge: float) -> Vector2:
	var middle := screen.size / 2.0
	var way := at - middle
	return middle + way * minf((middle.x - edge) / maxf(0.01, absf(way.x)), (middle.y - edge) / maxf(0.01, absf(way.y)))


## A star of four points that grows and gets small again.
static func star(on: CanvasItem, at: Vector2, share: float, color: Color, most: int) -> void:
	var size := roundf(maxf(0.0, sin(share * PI)) * most)
	at = at.round()
	on.draw_rect(Rect2(at - Vector2(size, 0.0), Vector2(size * 2.0 + 1.0, 1.0)), color)
	on.draw_rect(Rect2(at - Vector2(0.0, size), Vector2(1.0, size * 2.0 + 1.0)), color)
	if size > 2.0:
		on.draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3)), Color.WHITE)
