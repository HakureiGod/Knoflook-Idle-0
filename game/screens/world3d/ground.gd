class_name Ground
extends Node3D
## The ground of a place in 3D: land, banks down to the water, and the water itself.
## From Knoflook Nights.

const GROUND_SHADER := preload("res://assets/shaders/ground.gdshader")
const WATER_SHADER := preload("res://assets/shaders/water.gdshader")
const METRE := 1.0 / GroundPicture.TILE
const WATER_DEPTH := GroundPicture.BANK_HEIGHT * METRE
## How far plain grass goes on around the map, in metres.
const FIELD_AROUND := 60.0
## At this many squares from the shore the water is at its darkest.
const DEEPEST := 5.0

const MOST_WORKERS := 16

var _land_look := ShaderMaterial.new()

var _map: GroundMap
var _picture: GroundPicture
var _tool := SurfaceTool.new()

## Every look of it, for the light.
var looks: Array[ShaderMaterial] = [_land_look]
var _water_look: ShaderMaterial


## How far the water lies below the land, in metres.
var _low := WATER_DEPTH


## colors: other greens for this place, {from: to} as hex. other_from: from this column on it has other_colors.
func _init(map: GroundMap, colors := {}, other_colors := {}, other_from := 0, low := WATER_DEPTH) -> void:
	_map = map
	_low = low
	_picture = GroundPicture.new(map, colors, other_colors, other_from)
	_add_land()
	_add_water()


## The colours of shallow and deep water.
func set_water(shallow: Vector3, deep: Vector3) -> void:
	_water_look.set_shader_parameter("shallow", shallow)
	_water_look.set_shader_parameter("water", deep)


## The shadows of everything that stands still.
func set_shadows(shadows: GroundShadows) -> void:
	_land_look.set_shader_parameter("shadows", shadows.texture)
	_land_look.set_shader_parameter("shadow_area", shadows.area_for_shader())


## Where the Workers stand, in metres, for the shadows under them.
func set_feet(feet: PackedVector2Array) -> void:
	var all := feet.duplicate()
	all.resize(MOST_WORKERS)
	for look: ShaderMaterial in looks:
		look.set_shader_parameter("feet", all)
		look.set_shader_parameter("feet_count", mini(feet.size(), MOST_WORKERS))


func _add_land() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in _map.rows:
		for column: int in _map.columns:
			if _map.is_wet(column, row):
				_add_banks(column, row)
				continue
			_flat(Rect2(column, row, 1.0, 1.0), _picture.square(column, row))
	_add_field_around()
	_land_look.shader = GROUND_SHADER
	_land_look.set_shader_parameter("picture", ImageTexture.create_from_image(_picture.image))
	_show(_tool.commit(), _land_look, 0.0)


## The banks of one water square: the ones you can see, so not the one nearest to you.
func _add_banks(column: int, row: int) -> void:
	var left := float(column)
	var back := float(row)
	var bank := _picture.bank(column)
	bank.size.y *= _low / WATER_DEPTH
	if not _map.is_wet(column, row - 1):
		_wall(Vector2(left, back), Vector2(left + 1.0, back), _low, bank)
	if not _map.is_wet(column - 1, row):
		_wall(Vector2(left, back + 1.0), Vector2(left, back), _low, bank)
	if not _map.is_wet(column + 1, row):
		_wall(Vector2(left + 1.0, back), Vector2(left + 1.0, back + 1.0), _low, bank)


func _add_field_around() -> void:
	var grass := _picture.plain_grass(0)
	var other := _picture.plain_grass(_map.columns - 1)
	var turns := float(_picture.other_from if _picture.other_from > 0 else _map.columns)
	for z: float in [-FIELD_AROUND, float(_map.rows)]:
		_flat(Rect2(-FIELD_AROUND, z, FIELD_AROUND + turns, FIELD_AROUND), grass)
		_flat(Rect2(turns, z, _map.columns - turns + FIELD_AROUND, FIELD_AROUND), other)
	_flat(Rect2(-FIELD_AROUND, 0.0, FIELD_AROUND, _map.rows), grass)
	_flat(Rect2(_map.columns, 0.0, FIELD_AROUND, _map.rows), other)


func _add_water() -> void:
	var distance := _map.shore_distance()
	var depth := Image.create_empty(_map.columns, _map.rows, false, Image.FORMAT_RGB8)
	var wet := Rect2i()
	for row: int in _map.rows:
		for column: int in _map.columns:
			if not _map.is_wet(column, row):
				depth.set_pixel(column, row, Color(0.0, 0.0, 1.0))
				continue
			var deep := maxi(0, distance[row * _map.columns + column] - 1) / DEEPEST
			depth.set_pixel(column, row, Color(minf(1.0, deep), 1.0 if _map.ground_at(column, row) == GroundMap.SHALLOW else 0.0, 0.0))
			var here := Rect2i(column, row, 1, 1)
			wet = wet.merge(here) if wet.has_area() else here
	if not wet.has_area():
		return
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flat(Rect2(wet), Rect2())
	var look := ShaderMaterial.new()
	look.shader = WATER_SHADER
	look.set_shader_parameter("depth_map", ImageTexture.create_from_image(depth))
	looks.append(look)
	_water_look = look
	look.set_shader_parameter("map_size", Vector2(_map.columns, _map.rows))
	_show(_tool.commit(), look, -_low)


func _show(mesh: Mesh, look: ShaderMaterial, height: float) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = look
	shown.position.y = height
	add_child(shown)


func _flat(area: Rect2, part: Rect2) -> void:
	_quad([Vector3(area.position.x, 0.0, area.position.y), Vector3(area.end.x, 0.0, area.position.y),
		Vector3(area.end.x, 0.0, area.end.y), Vector3(area.position.x, 0.0, area.end.y)], part)


func _wall(from: Vector2, to: Vector2, depth: float, part: Rect2) -> void:
	_quad([Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y),
		Vector3(to.x, -depth, to.y), Vector3(from.x, -depth, from.y)], part)


## Four corners, clockwise from the top left of the picture's part.
func _quad(corners: Array[Vector3], part: Rect2) -> void:
	var points: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y),
		part.end, Vector2(part.position.x, part.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_uv(points[corner])
		_tool.add_vertex(corners[corner])
