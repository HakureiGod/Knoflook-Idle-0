class_name Clock
extends RefCounted
## One clock for playing and for time away. It always goes to the first thing that happens in any area, so
## planks sawn in hour one can become swords in hour two.

## Things this close together happen at the same moment, in seconds.
const SAME_MOMENT := 0.000001


static func advance(areas: Array[AreaRules], seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		for area: AreaRules in areas:
			area.begin()
		var step := left
		for area: AreaRules in areas:
			step = minf(step, area.seconds_to_next())
		step = clampf(step, SAME_MOMENT, left)
		for area: AreaRules in areas:
			area.run(step)
		left -= step
