class_name ForestBridgeShow
extends Node3D
## The bridge over the stream: a few old planks, and more of them while it is built.

const GROUND_SHADER := preload("res://assets/shaders/ground.gdshader")
const PLANK := 0.5  # metres
const HIGH := 0.05
const OVER := 0.5  # metres it lies on the land on both sides
## These are still there when it is broken.
const OLD: Array[int] = [0, 1, 3, 7]
const BROKEN := Color.WHITE
const READY := Color("ffd23f")

signal laid(at: Vector2)

var _bridge: ForestBridge
var _planks: Array[MeshInstance3D] = []


## light: gives a look the light of this place.
func _init(bridge: ForestBridge, light: Callable) -> void:
	_bridge = bridge
	var area := ForestBridge.area().grow_individual(OVER, 0.0, OVER, 0.0)
	var middle := area.get_center().y
	for number: int in roundi(area.size.x / PLANK):
		var picture := Art.picture("bridge_plank_%d" % (1 + number * 7 % 3 % 2))
		var size := picture.get_size() / 16.0
		var flat := PlaneMesh.new()
		flat.size = size
		var look := ShaderMaterial.new()
		look.shader = GROUND_SHADER
		look.set_shader_parameter("picture", ImageTexture.create_from_image(picture.get_image()))
		look.set_shader_parameter("shadows", _nothing())
		look.set_shader_parameter("shadow_area", Vector4(0.0, 0.0, 1.0, 1.0))
		look.set_shader_parameter("moved", Vector2(area.position.x + (number + 0.5) * PLANK, middle))
		light.call(look)
		var plank := MeshInstance3D.new()
		plank.mesh = flat
		plank.material_override = look
		plank.position = Vector3(area.position.x + (number + 0.5) * PLANK, HIGH, middle)
		add_child(plank)
		_planks.append(plank)
	var posts := SpriteBatch.new(SpriteSheet.new({&"post": Art.picture("bridge_post")}), 4)
	for side: float in [area.position.x + 0.2, area.end.x - 0.2]:
		posts.add(&"post", Vector3(side, 0.0, middle - 1.05))
		posts.add(&"post", Vector3(side, 0.0, middle + 1.15))
	add_child(posts)
	light.call(posts.look())
	_show_planks()


static func _nothing() -> Texture2D:
	return ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_R8))


func pass_time(_delta: float) -> void:
	_show_planks()


## The old ones stay, and the holes between them close from left to right.
func _show_planks() -> void:
	var holes := _planks.size() - OLD.size()
	var closed := floori(_bridge.share() * holes + 0.001)
	for number: int in _planks.size():
		var is_there := number in OLD
		if not is_there:
			is_there = closed > 0
			closed -= 1
		if is_there and not _planks[number].visible:
			laid.emit(Vector2(_planks[number].position.x, _planks[number].position.z))
		_planks[number].visible = is_there


func draw(on: CanvasItem, world: ForestWorld, effects: ForestEffects) -> void:
	if not _bridge.is_whole and not _bridge.is_building():
		effects.draw_text(on, world.on_screen(ForestBridge.place()) - Vector2(0.0, 26.0), "Broken bridge", READY if _bridge.can_repair() else BROKEN)
