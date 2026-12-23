class_name TestWorker
extends AreaRules
## A Worker who digs up one copper ore every second, to test time away. Goes away after Milestone 0.

const SECONDS_PER_ORE := 1.0

var _busy_for := 0.0


func _init() -> void:
	id = "test_worker"
	title = "Test Worker"


func seconds_to_next() -> float:
	return maxf(0.0, SECONDS_PER_ORE - _busy_for)


func run(seconds: float) -> void:
	_busy_for += seconds
	if _busy_for >= SECONDS_PER_ORE - Clock.SAME_MOMENT:
		_busy_for = 0.0
		earn("copper_ore", 1)


func to_data() -> Dictionary:
	return {"busy_for": _busy_for}


func from_data(data: Dictionary) -> void:
	_busy_for = clampf(data.get("busy_for", 0.0), 0.0, SECONDS_PER_ORE)
