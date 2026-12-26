class_name MineThings
extends RefCounted
## What you forged for the mine: dynamite and a magnet, that you use up, and the bright lantern.

const DYNAMITE := "dynamite"
const MAGNET := "ore_magnet"
const LANTERN := "bright_lantern"
const NO_ROOM := -1
## With less of the room left than this share, the magnet waits for the next one.
const MAGNET_FROM := 0.6

var _rules: MineRules
## The room where every ore counts double, or the one you were in when you turned the magnet on for the next.
var _magnet_room := NO_ROOM
var _waits_in := NO_ROOM


func _init(rules: MineRules) -> void:
	_rules = rules
	# The same room again would be ore without an end.
	for gate: MineGate in [rules.gate, rules.deep_gate]:
		gate.refilled.connect(_on_refilled)


func count(id: String) -> int:
	return _rules.bag.amount(id) if _rules.bag else 0


func has_lantern() -> bool:
	return _rules.gear != null and _rules.gear.has(LANTERN)


## How far you see, in art pixels.
func light_reach() -> float:
	return float(AreaList.content("mine").light["bright_reach" if has_lantern() else "reach"])


## Hidden ore that glints in the light of your bright lantern: {cell: ore}.
func glinting() -> Dictionary[Vector2i, String]:
	if not has_lantern():
		return {}
	var most := float(AreaList.content("mine").light.glints_within) / PixelSize.BLOCK
	var found := _rules.sight.all()
	for cell: Vector2i in found.keys():
		if Vector2(cell).distance_to(_rules.digger) > most:
			found.erase(cell)
	return found


func can_use(id: String) -> bool:
	if count(id) == 0 or _rules.is_waiting() or _rules.ground.blocks_left() == 0:
		return false
	return id != MAGNET or not (is_magnet_on() or is_magnet_waiting())


func is_magnet_on() -> bool:
	if _waits_in != NO_ROOM and _rules.ground.room != _waits_in:
		_magnet_room = _rules.ground.room
		_waits_in = NO_ROOM
	return _magnet_room == _rules.ground.room


func is_magnet_waiting() -> bool:
	return not is_magnet_on() and _waits_in != NO_ROOM


func use_magnet() -> bool:
	if not can_use(MAGNET) or not _rules.spend({MAGNET: 1}):
		return false
	if _rules.ground.blocks_left() >= MAGNET_FROM * MineRules.COLUMNS * (_rules.ground.floor_row() - _rules.ground.top()):
		_magnet_room = _rules.ground.room
	else:
		_waits_in = _rules.ground.room
	return true


func _on_refilled() -> void:
	_magnet_room = _waits_in
	_waits_in = NO_ROOM


func ore_times() -> int:
	return 2 if is_magnet_on() else 1


## Breaks everything in the room. Returns {hits, count}, the same as a power move, or {}.
func blast() -> Dictionary:
	if not can_use(DYNAMITE) or not _rules.spend({DYNAMITE: 1}):
		return {}
	var hits: Array[Dictionary] = []
	for cell: Vector2i in _rules.ground.dirt_left():
		hits.append(_rules.hit(cell, _rules.ground.hits_left(cell)))
	_rules.arrive(_rules.digger)
	_rules.helper.talents.cheer()
	_rules.check_cleared()
	return {"hits": hits, "count": hits.size()}


func to_data() -> Dictionary:
	return {"magnet": _magnet_room, "waits": _waits_in}


func from_data(data: Dictionary) -> void:
	_magnet_room = int(data.get("magnet", NO_ROOM))
	_waits_in = int(data.get("waits", NO_ROOM))
