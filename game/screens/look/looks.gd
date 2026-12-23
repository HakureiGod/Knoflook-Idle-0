class_name Looks
extends RefCounted
## The looks Dennis can choose from, read from content/looks.json. Each look names only what it changes;
## the rest stays as in the old game. The settings are explained in assets/shaders/look.gdshaderinc.

const FILE := "res://content/looks.json"
const MOST_LIGHTS := 16

## What a look can change, with the old look's values.
const PLAIN: Dictionary[String, Variant] = {
	"depth": 0, "recolor": 0, "colorful": 1,
	"dark_color": "000000", "middle_color": "808080", "light_color": "ffffff",
	"dark_tint": [1, 1, 1], "light_tint": [1, 1, 1], "glow": [0, 0, 0], "worker_tint": [1, 1, 1],
	"lantern_reach": 0, "night_tint": [1, 1, 1], "lantern_tint": [1, 1, 1],
	"beam_width": 0, "beam_every": 150, "beam_tint": [1, 1, 1], "shaft_light": 0,
}

## The look shown now. It stays the same when you go to another page. Starts at the last one, the mix.
static var chosen := -1

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func current() -> Dictionary:
	return all()[posmod(chosen, all().size())]


static func next() -> void:
	chosen = posmod(chosen + 1, all().size())


static func put_on(material: ShaderMaterial, settings: Dictionary) -> void:
	for setting: String in PLAIN:
		material.set_shader_parameter(setting, _for_shader(settings.get(setting, PLAIN[setting])))


## middles: where the Workers are, in art pixels of the world.
static func set_lights(material: ShaderMaterial, middles: PackedVector2Array, scroll: Vector2) -> void:
	var lights := middles.duplicate()
	lights.resize(MOST_LIGHTS)
	material.set_shader_parameter("lights", lights)
	material.set_shader_parameter("light_count", mini(middles.size(), MOST_LIGHTS))
	material.set_shader_parameter("scroll", scroll)


static func _for_shader(value: Variant) -> Variant:
	if value is String:
		var color := Color(value as String)
		return Vector3(color.r, color.g, color.b)
	if value is Array:
		return Vector3(value[0], value[1], value[2])
	return float(value)
