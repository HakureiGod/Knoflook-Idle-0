class_name ForestMoods
extends RefCounted
## Every part of the Forest has its own colours of light. On the way from one to the other they slowly change.

const COLORS: Array[String] = ["shade", "sun", "haze"]

var _base := {}
## {from, until: where it comes in, along: "x" or "y", and its colours}
var _others: Array[Dictionary] = []


func _init(look: Dictionary) -> void:
	_base = _colors_of(look)
	for other: Dictionary in look.get("moods", []):
		var mood := _colors_of(other)
		mood.merge({"x": other.x, "y": other.y})
		_others.append(mood)


func _colors_of(look: Dictionary) -> Dictionary:
	var found := {}
	for part: String in COLORS:
		found[part] = ForestDay.to_vector(look[part])
	return found


## The colours of the day at this place, in metres.
func at(place: Vector2) -> Dictionary:
	var found := _base.duplicate()
	for mood: Dictionary in _others:
		var share := smoothstep(float(mood.x[0]), float(mood.x[1]), place.x) * smoothstep(float(mood.y[0]), float(mood.y[1]), place.y)
		for part: String in COLORS:
			found[part] = found[part].lerp(mood[part], share)
	return found
