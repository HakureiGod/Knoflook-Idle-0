class_name Base
extends RefCounted
## Your own place: the buildings on your camp, and what each level of them does for every area. A building does what its
## level does while the next level is being built.

signal built(id: String)
signal changed

const STOREHOUSE := "storehouse"
const BARRACKS := "barracks"

var bag: Bag

var _content: Dictionary = Content.file("base")
var _levels: Dictionary[String, int] = {}
## Seconds until the next level is there.
var _building: Dictionary[String, float] = {}


static func ids() -> Array:
	return Content.file("base").buildings.keys()


## {name, text, place, size, building_for, levels}
static func data(id: String) -> Dictionary:
	return Content.file("base").buildings[id]


## 0 before you built it.
func level(id: String) -> int:
	return _levels.get(id, 0)


func is_highest(id: String) -> bool:
	return level(id) >= data(id).levels.size()


func is_building(id: String) -> bool:
	return _building.has(id)


## 0 to 1.
func built_share(id: String) -> float:
	return clampf(1.0 - _building.get(id, 0.0) / float(data(id).building_for), 0.0, 1.0)


## What the next level costs, or {}.
func cost(id: String) -> Dictionary:
	return {} if is_highest(id) else data(id).levels[level(id)].cost


func can_build(id: String) -> bool:
	return not is_highest(id) and not is_building(id) and bag.has(cost(id))


func build(id: String) -> bool:
	if not can_build(id) or not bag.take(cost(id)):
		return false
	_building[id] = float(data(id).building_for)
	changed.emit()
	return true


## What a building does now, such as "waiting", or otherwise before you built it.
func of(id: String, what: String, otherwise: int) -> int:
	return int(data(id).levels[level(id) - 1][what]) if level(id) > 0 else otherwise


## How many Workers can live here.
func rooms() -> int:
	return of(BARRACKS, "rooms", int(_content.rooms_without))


## How many hours work goes on while you are away.
func away_hours() -> int:
	return of(STOREHOUSE, "hours", int(Content.file("time").away_hours))


## Every limit for logs that the Storehouse has room for.
func log_limits() -> Array[int]:
	var found: Array[int] = []
	for number: int in level(STOREHOUSE):
		found.append(int(data(STOREHOUSE).levels[number].limit))
	return found


func seconds_to_next() -> float:
	return _building.values().min() if not _building.is_empty() else INF


func run(seconds: float) -> void:
	for id: String in _building.keys():
		_building[id] -= seconds
		if _building[id] <= Clock.SAME_MOMENT:
			_building.erase(id)
			_levels[id] = level(id) + 1
			changed.emit()
			built.emit(id)


func to_data() -> Dictionary:
	return {"levels": _levels.duplicate(), "building": _building.duplicate()}


func from_data(saved: Dictionary) -> void:
	_levels.clear()
	_building.clear()
	for id: String in ids():
		var level_now := clampi(int(saved.get("levels", {}).get(id, 0)), 0, data(id).levels.size())
		if level_now > 0:
			_levels[id] = level_now
		if saved.get("building", {}).has(id) and not is_highest(id):
			_building[id] = float(saved.building[id])
	changed.emit()
