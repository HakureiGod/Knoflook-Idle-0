class_name MineDeepGate
extends MineGate
## The second gate, at 250 m, to the Crystal Caves. It needs something you forge and Workers with enough experience. Its boss
## comes in the next part. Then two more needs come from the Forest, and until then its room fills up again and again.

const GEAR := "gear"
const WORKERS := "workers"
const DEEP_NEEDS: Array[String] = [GEAR, WORKERS]
const DEEP_TROPHY := "mirror_golem"

## Your save was from deeper down, so you came back up to it.
var was_deeper := false

## Seconds it needs to take what you brought, and to light up. The new dirt waits for that.
var _takes := 0.0


func _init(rules: MineRules) -> void:
	super(rules)
	_content = AreaList.content("mine").deep_gate


func content() -> Dictionary:
	return _content


func needs() -> Array[String]:
	return DEEP_NEEDS


func has(need: String) -> bool:
	if need == GEAR:
		return _rules.gear != null and _rules.gear.has(_content.gear)
	return workers_ready() >= int(_content.workers)


## How many of your Workers have the level it asks for. Any job counts.
func workers_ready() -> int:
	if _rules.crew == null:
		return 0
	return _rules.crew.workers.filter(func(worker: Worker) -> bool: return worker.level() >= int(_content.level)).size()


func is_ready() -> bool:
	return needs().all(has)


func is_beaten() -> bool:
	return _rules.book.has_trophy(DEEP_TROPHY)


## Also when its boss is beaten, because the Forest is not there yet.
func is_closed() -> bool:
	return true


func fills_up() -> bool:
	return is_here()


func is_known() -> bool:
	return _rules.gate.is_beaten()


func is_near_handle() -> bool:
	return false


func is_opening() -> bool:
	return false


func opens_after() -> float:
	return float(AreaList.content("mine").collapse_seconds) + _takes


## Its boss is not there yet, so it only takes what you have.
func knock() -> bool:
	if is_here():
		var filled := _fill()
		_takes = filled.size() * fill_seconds()
		if not filled.is_empty() and is_ready():
			_takes += float(_content.lights_seconds)
		knocked.emit(filled)
	return false


func is_boss_next() -> bool:
	return false


func offers_fight() -> bool:
	return false


func _news() -> int:
	return 1 + needs().filter(has).size() if is_known() else 0


func to_data() -> Dictionary:
	return {"refills": _refills, "waits": _ground.is_refilled and is_here(), "filled": _filled.duplicate(), "seen": _seen}


func from_data(data: Dictionary) -> void:
	_refills = int(data.get("refills", 0))
	_filled.assign(data.get("filled", []))
	_seen = int(data.get("seen", 0))
	if data.get("waits", false):
		_make_waiting_room()


## For the test menu: in its room, with two blocks left. is_empty: with empty sockets.
func test_here(is_empty: bool) -> void:
	if is_empty:
		_filled.clear()
	_leave_waiting_room()
	_ground.go_to_room(room())
	for cell: Vector2i in _ground.dirt_left().slice(0, -2):
		_ground.take_hits(cell, _ground.hits_left(cell))
	_rules.arrive(Vector2i(MineRules.START.x, _ground.floor_row() - 1))
