class_name Clearing
extends Node3D
## The forest clearing of the look test: ground, water, trees in the wind, and strolling Workers.

const TREE_SWAY := 1.6
## How close to the map's edge the view can go, in metres.
const VIEW_EDGE := Vector2(6.0, 9.0)

var map: GroundMap

var _camera := FieldCamera.new()
var _focus := Vector2.ZERO
var _wanderers: Array[Wanderer] = []
var _workers: SpriteBatch
var _ground: Ground


func _init(data: Dictionary) -> void:
	map = GroundMap.new(data)
	_ground = Ground.new(map)
	add_child(_ground)
	var items := Scenery.new(map).items
	_ground.set_shadows(GroundShadows.new(items))
	_add_scenery(items)
	_add_workers(data.workers)
	add_child(_camera)
	var start: Array = data.start
	look_at_place(Vector2(start[0], start[1]))


func fit(pixels: Vector2i) -> void:
	_camera.fit(pixels)


## Moves the view by a number of art pixels, as if the finger pulls the ground along.
func drag(pixels: Vector2) -> void:
	look_at_place(_focus - pixels * FieldCamera.metres_per_pixel())


func look_at_place(place: Vector2) -> void:
	_focus = place.clamp(VIEW_EDGE, Vector2(map.columns, map.rows) - VIEW_EDGE)
	# On whole art pixels, so the ground doesn't shimmer while it moves.
	var snapped_focus := _focus.snapped(FieldCamera.metres_per_pixel())
	_camera.look_at_point(Vector3(snapped_focus.x, 0.0, snapped_focus.y))


func _process(delta: float) -> void:
	for number: int in _wanderers.size():
		var wanderer := _wanderers[number]
		wanderer.step(delta)
		_workers.move(number, wanderer.foot)
		_workers.show_picture(number, _worker_name(number, wanderer.faces_right))
	_ground.set_feet(PackedVector2Array(_wanderers.map(
		func(wanderer: Wanderer) -> Vector2: return Vector2(wanderer.foot.x, wanderer.foot.z))))


func _add_scenery(items: Array[Dictionary]) -> void:
	for bends: bool in [true, false]:
		var pictures: Dictionary = {}
		var standing: Array[Dictionary] = []
		for item: Dictionary in items:
			if (item.picture in Scenery.BENDING) == bends:
				var picture_name := StringName(item.picture)
				if not pictures.has(picture_name):
					pictures[picture_name] = TreeLight.lit(item.picture)
				standing.append(item)
		if standing.is_empty():
			continue
		var batch := SpriteBatch.new(SpriteSheet.new(pictures), standing.size(), TREE_SWAY if bends else 0.0)
		for item: Dictionary in standing:
			batch.add(StringName(item.picture), item.foot)
		add_child(batch)


## Workers get one black pixel round them and always keep their own pixel size.
func _add_workers(workers: Array) -> void:
	var pictures: Dictionary = {}
	for number: int in workers.size():
		for right: bool in [false, true]:
			var picture := WorkerPicture.make(workers[number].color, int(workers[number].face),
				"right" if right else "left")
			pictures[_worker_name(number, right)] = Outline.around(picture, Color.BLACK)
	_workers = SpriteBatch.new(SpriteSheet.new(pictures), workers.size(), 0.0, true)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for number: int in workers.size():
		var at: Array = workers[number].at
		var wanderer := Wanderer.new(map, Vector2i(int(at[0]), int(at[1])), luck)
		_wanderers.append(wanderer)
		_workers.add(_worker_name(number, false), wanderer.foot)
	add_child(_workers)


func _worker_name(number: int, right: bool) -> StringName:
	return StringName("%d_%s" % [number, "right" if right else "left"])
