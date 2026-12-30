class_name MineDeepGate
extends MineGate
## The second gate, at 250 m, to the Crystal Caves. It needs something you forge and Workers with enough experience. That
## wakes its boss. Once that is beaten it needs two more things. They come from the Forest, and until then its room fills
## up again and again.

const GEAR := "gear"
const WORKERS := "workers"
const DEEP_NEEDS: Array[String] = [GEAR, WORKERS]
const BEAMS := "beams"
const WOODCUTTING := "woodcutting"
const LAST_NEEDS: Array[String] = [BEAMS, WOODCUTTING]
const DEEP_TROPHY := "mirror_golem"

## Your save was from deeper down, so you came back up to it.
var was_deeper := false
## You fought its boss before. From then on it only wakes up when you ask for it.
var has_fought := false

## Seconds it needs to take what you brought, and to light up. The new dirt waits for that.
var _takes := 0.0


func _init(rules: MineRules) -> void:
	super(rules)
	_content = AreaList.content("mine").deep_gate


func content() -> Dictionary:
	return _content


func needs() -> Array[String]:
	return LAST_NEEDS if is_beaten() else DEEP_NEEDS


func has(need: String) -> bool:
	if need == GEAR:
		return _rules.gear != null and _rules.gear.has(_content.gear)
	if need == WOODCUTTING:
		return _rules.skills.level(WOODCUTTING) >= int(_content.woodcutting)
	if need == BEAMS:
		return false  # it takes them when the Crystal Caves are there
	return workers_ready() >= int(_content.workers)


## How many of your Workers have the level it asks for. Any job counts.
func workers_ready() -> int:
	if _rules.crew == null:
		return 0
	return _rules.crew.workers.filter(func(worker: Worker) -> bool: return worker.level() >= int(_content.level)).size()


func is_ready() -> bool:
	return needs().all(has)


func is_filled(need: String) -> bool:
	return need in _filled


func trophy() -> String:
	return DEEP_TROPHY


## You have the Mirror shield: a parry gives you a crystal back, in every fight.
func gives_shield() -> bool:
	return is_beaten()


## Also when its boss is beaten, because the Crystal Caves are not there yet.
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


## It takes what you have. With everything in it, its boss wakes up the first time.
func knock() -> bool:
	if is_here():
		var filled := _fill()
		_takes = filled.size() * fill_seconds()
		if not filled.is_empty() and is_ready():
			_takes += float(_content.lights_seconds)
		knocked.emit(filled)
		if is_boss_next():
			_leave_waiting_room()
			_rules.wall_boss.start(_takes)
			return true
	return false


func is_boss_next() -> bool:
	return is_here() and is_ready() and not has_fought and not is_beaten()


## Once it is beaten, you find it in your book.
func offers_fight() -> bool:
	return is_here() and not is_beaten() and has_fought and is_ready() and can_fight()


## Its dirt is gone at once, and the boss comes out of the wall.
func fight() -> void:
	_leave_waiting_room()
	_ground.go_to_room(room())
	for cell: Vector2i in _ground.dirt_left():
		_ground.take_hits(cell, _ground.hits_left(cell))
	_rules.arrive(Vector2i(MineRules.START.x, _ground.floor_row() - 1))
	_fill()
	_rules.wall_boss.start()
	moved.emit(false)


## The fight is over. New dirt falls into the room, and you can dig there or fight again.
func go_on(_is_won: bool) -> void:
	has_fought = true
	refill()


func win(seconds: float) -> void:
	has_fought = true
	super(seconds)


func _give_part() -> String:
	return ""


func _news() -> int:
	if is_beaten():
		return 4
	return 1 + needs().filter(has).size() if is_known() else 0


func to_data() -> Dictionary:
	return {"refills": _refills, "filled": _filled.duplicate(), "seen": _seen, "fought": has_fought, "chest": _chest}


func from_data(data: Dictionary) -> void:
	_refills = int(data.get("refills", 0))
	_filled.assign(data.get("filled", []))
	_seen = int(data.get("seen", 0))
	has_fought = data.get("fought", false)
	_chest = data.get("chest", {}).duplicate()
	open_chest()


## For the test menu: in its room, with two blocks left. is_empty: with empty sockets.
func test_here(is_empty: bool) -> void:
	has_fought = false
	_rules.book.forget_trophy(DEEP_TROPHY)
	if is_empty:
		_filled.clear()
	_leave_waiting_room()
	_ground.go_to_room(room())
	for cell: Vector2i in _ground.dirt_left().slice(0, -2):
		_ground.take_hits(cell, _ground.hits_left(cell))
	_rules.arrive(Vector2i(MineRules.START.x, _ground.floor_row() - 1))
