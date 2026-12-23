class_name MushroomCellarView
extends AreaView
## The cellar from above: a dark floor with light around the Worker, and mushrooms coming up.

const COLUMNS := 3
const SPOT := Vector2i(56, 56)
const TILE := 32
const FLOOR_SHADER := preload("res://assets/shaders/mine_back.gdshader")
const FLOOR_SHADE := Color(0.72, 0.72, 0.72)
const SOIL := Color("2a1712")
## A Worker walks this share of their time, and picks in the rest.
const WALKING := 0.7
const HOPS := 4.0
const HOP_HEIGHT := 2.0
## The Worker stands beside the mushroom.
const BESIDE := Vector2(-16.0, 2.0)
const MOST_LIGHTS := 16

var _floor := Node2D.new()
var _things := Node2D.new()
var _mushroom := Art.picture("mushroom")
var _worker_left := Outline.around(WorkerPicture.make("green", 14, "left"), Color.BLACK)
var _worker_right := Outline.around(WorkerPicture.make("green", 14, "right"), Color.BLACK)
var _pops: Array[Dictionary] = []  # mushrooms you just picked, flying up
var _size := Vector2i.ZERO
var _count := ItemLine.new("mushroom")


func _init() -> void:
	super()
	_floor.material = ShaderMaterial.new()
	_floor.material.shader = FLOOR_SHADER
	view.add_world(_floor)
	view.add_world(_things)
	_floor.draw.connect(_draw_floor)
	_things.draw.connect(_draw_things)
	var strip := PanelContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.add_child(_count)
	add_child(strip)


func _fit_world(world_size: Vector2i) -> void:
	_size = world_size
	_count.fit(pixel)
	_floor.queue_redraw()


func _tap(at: Vector2i) -> void:
	for spot: int in rules.growing.size():
		if Rect2i(_middle(spot) - SPOT / 2, SPOT).has_point(at) and rules.pick(spot):
			_pops.append({"at": _middle(spot), "age": 0.0})
			return


func _process(delta: float) -> void:
	super(delta)
	_count.show_number(NumberText.short(rules.bag.amount("mushroom")))
	for pop: Dictionary in _pops:
		pop.age += delta
	_pops = _pops.filter(func(pop: Dictionary) -> bool: return pop.age < 0.5)
	var lights: PackedVector2Array = [_worker_place() - Vector2(0.0, 10.0)]
	lights.resize(MOST_LIGHTS)
	_floor.material.set_shader_parameter("lights", lights)
	_floor.material.set_shader_parameter("light_count", 1)
	_things.queue_redraw()


func _middle(spot: int) -> Vector2i:
	var rows := ceili(float(rules.growing.size()) / COLUMNS)
	var from := (_size - Vector2i(COLUMNS, rows) * SPOT) / 2
	return from + Vector2i(spot % COLUMNS, spot / COLUMNS) * SPOT + SPOT / 2


## The Worker's feet.
func _worker_place() -> Vector2:
	var from := Vector2(_middle(rules.worker_at)) + BESIDE
	if rules.worker_goal == MushroomCellarRules.NOTHING:
		return from
	return from.lerp(Vector2(_middle(rules.worker_goal)) + BESIDE, _walked())


func _walked() -> float:
	return clampf((1.0 - rules.worker_left / rules.worker_seconds()) / WALKING, 0.0, 1.0)


func _draw_floor() -> void:
	for y: int in ceili(float(_size.y) / TILE):
		for x: int in ceili(float(_size.x) / TILE):
			var kind := absi(hash(Vector2i(x, y))) % 3 + 1
			_floor.draw_texture(Art.picture("background_%d" % kind), Vector2(x, y) * TILE, FLOOR_SHADE)


func _draw_things() -> void:
	var worker := _worker_place()
	var worker_drawn := false
	for spot: int in rules.growing.size():
		var middle := _middle(spot)
		if not worker_drawn and spot % COLUMNS == 0 and worker.y < middle.y:
			_draw_worker(worker)
			worker_drawn = true
		_things.draw_rect(Rect2(middle.x - 8, middle.y - 1, 16, 3), SOIL)
		_things.draw_rect(Rect2(middle.x - 6, middle.y - 2, 12, 5), SOIL)
		_draw_mushroom(spot, middle)
	if not worker_drawn:
		_draw_worker(worker)
	for pop: Dictionary in _pops:
		_things.draw_texture(_mushroom, Vector2(pop.at) - Vector2(7, 14 + roundi(pop.age * 40.0)))


## It comes up out of the ground: first only the top shows.
func _draw_mushroom(spot: int, middle: Vector2i) -> void:
	var whole := _mushroom.get_size()
	var share: float = 1.0 - rules.growing[spot] / rules.grow_seconds()
	var shown := floorf(whole.y * share)
	if shown >= 1.0:
		var place := Rect2(middle.x - floorf(whole.x / 2.0), middle.y + 1 - shown, whole.x, shown)
		_things.draw_texture_rect_region(_mushroom, place, Rect2(0.0, 0.0, whole.x, shown))


func _draw_worker(foot: Vector2) -> void:
	var walking: bool = rules.worker_goal != MushroomCellarRules.NOTHING and _walked() < 1.0
	var goal_x: int = _middle(rules.worker_goal).x if walking else 0
	var goes_left := walking and goal_x < _middle(rules.worker_at).x
	var picture := _worker_left if goes_left else _worker_right
	var hop := absf(sin(rules.worker_left * PI * HOPS)) * HOP_HEIGHT if rules.worker_goal >= 0 else 0.0
	_things.draw_texture(picture, (foot - Vector2(picture.get_width() / 2.0, picture.get_height() + hop)).round())
