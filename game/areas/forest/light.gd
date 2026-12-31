class_name ForestLight
extends RefCounted
## The light of the Forest: the colours of the day or the night, the sun that comes through the leaves, and in the dark
## everything that shines: your lantern, the Workers, the fire, the houses and the glowcaps.

const MOST_SUNS := 6
const MOST_LAMPS := 10  # the same as in place_light.gdshaderinc
const FLICKERS_EACH := 0.11  # seconds
const FLICKER := 0.05
const SEEN := 17.0  # metres from the middle of what you see
const DARK_FROM := 0.05

var _rules: ForestRules
var _look: Dictionary = AreaList.content("forest").look
var _lamps: Dictionary = AreaList.content("forest").lamps
var _moods: ForestMoods
## Weak, as some of them go away again.
var _looks: Array[WeakRef] = []
var _flickers_in := 0.0
var _flicker := PackedFloat32Array()


func _init(rules: ForestRules) -> void:
	_rules = rules
	_moods = ForestMoods.new(_look)
	_flicker.resize(MOST_LAMPS)
	_flicker.fill(1.0)


## This look gets the light of the forest from now on.
func add(look: ShaderMaterial) -> void:
	_looks.append(weakref(look))


## The sunny places nearest to what you see. There is only room for a few.
func _suns(middle: Vector2) -> PackedVector4Array:
	var near: Array = _look.lights.duplicate()
	near.sort_custom(func(one: Array, other: Array) -> bool:
		return Vector2(one[0], one[1]).distance_to(middle) - one[3] < Vector2(other[0], other[1]).distance_to(middle) - other[3])
	var suns := PackedVector4Array()
	for light: Array in near.slice(0, MOST_SUNS):
		suns.append(Vector4(light[0], light[1], light[2], light[3]))
	return suns


## you: where you are. middle: where you look at.
func pass_time(delta: float, you: Vector2, middle: Vector2) -> void:
	_flickers_in -= delta
	if _flickers_in <= 0.0:
		_flickers_in = FLICKERS_EACH
		for number: int in _flicker.size():
			_flicker[number] = randf_range(1.0 - FLICKER, 1.0 + FLICKER)
	var colors := _rules.day.colors(_moods.at(middle))
	var dark := _rules.day.darkness()
	var places := PackedVector4Array()
	var shines := PackedVector3Array()
	if dark > DARK_FROM:
		for lamp: Dictionary in _burning(you, middle):
			places.append(Vector4(lamp.at.x, lamp.at.y, float(_lamps[lamp.kind].size) * _flicker[places.size()], 0.0))
			shines.append(ForestDay.to_vector(_lamps[lamp.kind].color) * dark)
	var suns := _suns(middle)
	var count := places.size()
	places.resize(MOST_LAMPS)
	shines.resize(MOST_LAMPS)
	for weak: WeakRef in _looks.duplicate():
		var look: ShaderMaterial = weak.get_ref()
		if look == null:
			_looks.erase(weak)
			continue
		look.set_shader_parameter("shade", colors.shade)
		look.set_shader_parameter("sun", colors.sun)
		look.set_shader_parameter("haze_color", colors.haze)
		look.set_shader_parameter("light_count", suns.size())
		look.set_shader_parameter("lights", suns)
		look.set_shader_parameter("lamp_count", count)
		look.set_shader_parameter("lamps", places)
		look.set_shader_parameter("lamp_colors", shines)


## Everything that shines near what you see, the nearest first: {kind, at}.
func _burning(you: Vector2, middle: Vector2) -> Array[Dictionary]:
	var found: Array[Dictionary] = [{"kind": "you", "at": you}, {"kind": "campfire", "at": ForestFire.place()}]
	for who: Worker in _rules.helpers.crew():
		found.append({"kind": "worker", "at": _rules.helpers.shown(who).at})
	for id: String in Base.ids():
		if _rules.base.level(id) > 0:
			found.append({"kind": "building", "at": ForestCamp.place(id) + Vector2(0.0, 0.4)})
	if _rules.shrine.is_whole:
		found.append({"kind": "shrine", "at": ForestPlaces.place(ForestPlaces.SHRINE)})
	for golden: Dictionary in [_rules.golden.now, _rules.golden.chest]:
		if not golden.is_empty():
			found.append({"kind": golden.get("kind", ForestPlaces.CHEST), "at": golden.at})
	if _rules.merchant.away_share() < 1.0:
		found.append({"kind": "merchant", "at": ForestMerchant.place() - Vector2(ForestMerchantShow.FAR * _rules.merchant.away_share(), 0.0)})
	for plant: Dictionary in _rules.plants.all:
		if _lamps.has(plant.kind):
			found.append({"kind": plant.kind, "at": plant.at})
	for tree: Dictionary in _rules.trees:
		if _lamps.has(tree.kind) and tree.stage == ForestRules.Stage.BIG:
			found.append({"kind": tree.kind, "at": tree.foot})
	found = found.filter(func(lamp: Dictionary) -> bool: return lamp.at.distance_to(middle) < SEEN)
	found.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one.at.distance_to(middle) < other.at.distance_to(middle))
	return found.slice(0, MOST_LAMPS)
