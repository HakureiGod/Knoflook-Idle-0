class_name Clock
extends RefCounted
## One clock for playing and for time away. It always goes to the first thing that happens in any area, so
## planks sawn in hour one can become swords in hour two.

## Things this close together happen at the same moment, in seconds.
const SAME_MOMENT := 0.000001


static func advance(areas: Array[AreaRules], seconds: float) -> void:
	var left := seconds
	var closed := areas.filter(func(area: AreaRules) -> bool: return not area.is_open())
	var open := areas.filter(func(area: AreaRules) -> bool: return area.is_open())
	while left > 0.0:
		for area: AreaRules in open:
			area.begin()
		var step := left
		for area: AreaRules in open:
			step = minf(step, area.seconds_to_next())
		step = clampf(step, SAME_MOMENT, left)
		for area: AreaRules in open:
			area.run(step)
		left -= step
		# Something that just happened can open the next area.
		for area: AreaRules in closed.duplicate():
			if area.is_open():
				closed.erase(area)
				open.append(area)
