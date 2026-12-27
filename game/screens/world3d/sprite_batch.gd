class_name SpriteBatch
extends MultiMeshInstance3D
## Many standing pictures from one sheet, drawn in one go.

const SPRITE_SHADER := preload("res://assets/shaders/sprite.gdshader")

var _sheet: SpriteSheet


## room: the most pictures this batch can ever show at once.
## sway: how many art pixels the tops move in the wind. own_size: never scaled by distance, for Workers.
func _init(sheet: SpriteSheet, room: int, sway := 0.0, own_size := false) -> void:
	_sheet = sheet
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = SPRITE_SHADER
	look.set_shader_parameter("sheet", sheet.texture)
	look.set_shader_parameter("sway", sway)
	look.set_shader_parameter("own_size", own_size)
	quad.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = room
	multimesh.visible_instance_count = 0
	# The shader places the pictures, so Godot can't work out by itself where they are.
	custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Adds a picture and returns its number, for move() and show_picture().
func add(picture: StringName, foot: Vector3) -> int:
	var number := multimesh.visible_instance_count
	assert(number < multimesh.instance_count, "This batch is full")
	multimesh.visible_instance_count = number + 1
	move(number, foot)
	show_picture(number, picture)
	return number


func look() -> ShaderMaterial:
	return (multimesh.mesh as QuadMesh).material


func move(number: int, foot: Vector3) -> void:
	multimesh.set_instance_transform(number, Transform3D(Basis.IDENTITY, foot))


func show_picture(number: int, picture: StringName) -> void:
	multimesh.set_instance_custom_data(number, _sheet.shader_place(picture))

