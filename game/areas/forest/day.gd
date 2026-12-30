class_name ForestDay
extends RefCounted
## Day and night in the Forest. They go on while you are away, and slowly turn into each other.

signal turned(is_night: bool)

## How much of the change comes before the turn.
const BEFORE := 0.67

## Seconds since this morning.
var time := 0.0

var _content: Dictionary = AreaList.content("forest").day


func length() -> float:
	return float(_content.seconds)


func is_night() -> bool:
	return time >= float(_content.night_from)


## How far the day is, 0 to 1. night_share() is where the night starts.
func share() -> float:
	return time / length()


func night_share() -> float:
	return float(_content.night_from) / length()


func seconds_to_turn() -> float:
	return (length() if is_night() else float(_content.night_from)) - time


func run(seconds: float) -> void:
	var was := is_night()
	time += seconds
	if time > length() - Clock.SAME_MOMENT:
		time = fposmod(time, length())
		if time > length() - Clock.SAME_MOMENT:
			time = 0.0
	elif not was and time > float(_content.night_from) - Clock.SAME_MOMENT:
		time = maxf(time, float(_content.night_from))
	if is_night() != was:
		turned.emit(is_night())


## 0 is bright day, 1 is deep night.
func darkness() -> float:
	var wide := float(_content.dusk_for)
	var night: float = _content.night_from
	var dusk := smoothstep(night - wide * BEFORE, night + wide * (1.0 - BEFORE), time)
	var morning := time - length() if time > length() / 2.0 else time
	var dawn := smoothstep(-wide * BEFORE, wide * (1.0 - BEFORE), morning)
	return minf(dusk, 1.0 - dawn) if time > length() / 2.0 else 1.0 - dawn


## The colours of the light now, on the way from those of the day over red to those of the night.
func colors(day: Dictionary) -> Dictionary:
	var dark := darkness()
	var found := {}
	for part: String in ["shade", "sun", "haze"]:
		var middle := to_vector(_content.between[part])
		found[part] = day[part].lerp(middle, dark * 2.0) if dark < 0.5 else middle.lerp(to_vector(_content.night[part]), dark * 2.0 - 1.0)
	return found


static func to_vector(numbers: Array) -> Vector3:
	return Vector3(numbers[0], numbers[1], numbers[2])
