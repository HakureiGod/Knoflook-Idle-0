class_name Clearing
extends Node3D
## The forest clearing of the look test: ground, water, trees in the wind, and strolling Workers.

const TREE_SWAY := 1.6
## How close to the map's edge the view can go, in metres.
const VIEW_EDGE := Vector2(6.0, 9.0)

## From a Worker's feet up to their middle, in art pixels.
const WORKER_MIDDLE := Vector2(0.0, 10.0)

var map: GroundMap

var _camera := FieldCamera.new()
var _focus := Vector2.ZERO
var _wanderers: Array[Wanderer] = []
var _workers: SpriteBatch
var _materials: Array[ShaderMaterial] = []
## Each batch that has a lit version: {material, plain, lit}
var _lit_sheets: Array[Dictionary] = []


func _init(data: Dictionary) -> void:
	map = GroundMap.new(data)
	var ground := Ground.new(map)
	add_child(ground)
	_materials.append_array(ground.materials)
	var items := Scenery.new(map).items
	var shadows := GroundShadows.new(items)
	for material: ShaderMaterial in ground.materials:
		material.set_shader_parameter("shadows", shadows.texture)
		material.set_shader_parameter("shadow_area", shadows.area_for_shader())
	_add_scenery(items)
	_add_workers(data.workers)
	add_child(_camera)
	var start: Array = data.start
	look_at_place(Vector2(start[0], start[1]))


func fit(pixels: Vector2i) -> void:
	_camera.fit(pixels)


func set_look(look: Dictionary) -> void:
	for material: ShaderMaterial in _materials:
		Looks.put_on(material, look.get("forest", {}))
	var lit: bool = look.get("forest", {}).get("depth", 0) > 0
	for sheets: Dictionary in _lit_sheets:
		sheets.material.set_shader_parameter("sheet", sheets.lit if lit else sheets.plain)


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
	_light_workers()


## Tells the looks where the Workers are: their middle in art pixels and their feet in metres.
func _light_workers() -> void:
	var scroll := (_focus.snapped(FieldCamera.metres_per_pixel()) / FieldCamera.metres_per_pixel()).round()
	var middles := PackedVector2Array()
	var feet := PackedVector2Array()
	for wanderer: Wanderer in _wanderers:
		var foot := Vector3(wanderer.foot.x, 0.0, wanderer.foot.z)
		middles.append(_camera.unproject_position(foot).floor() - WORKER_MIDDLE + scroll)
		feet.append(Vector2(foot.x, foot.z))
	feet.resize(Looks.MOST_LIGHTS)
	for material: ShaderMaterial in _materials:
		Looks.set_lights(material, middles, scroll)
		material.set_shader_parameter("feet", feet)


func _add_scenery(items: Array[Dictionary]) -> void:
	for bends: bool in [true, false]:
		var pictures: Dictionary = {}
		var lit: Dictionary = {}
		var standing: Array[Dictionary] = []
		for item: Dictionary in items:
			if (item.picture in Scenery.BENDING) == bends:
				var picture_name := StringName(item.picture)
				if not pictures.has(picture_name):
					pictures[picture_name] = Art.picture(item.picture)
					lit[picture_name] = TreeLight.lit(item.picture)
				standing.append(item)
		if standing.is_empty():
			continue
		var sheet := SpriteSheet.new(pictures)
		var batch := SpriteBatch.new(sheet, standing.size(), TREE_SWAY if bends else 0.0)
		_lit_sheets.append({
			"material": batch.look, "plain": sheet.texture, "lit": SpriteSheet.new(lit).texture})
		_materials.append(batch.look)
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
	_materials.append(_workers.look)


func _worker_name(number: int, right: bool) -> StringName:
	return StringName("%d_%s" % [number, "right" if right else "left"])
