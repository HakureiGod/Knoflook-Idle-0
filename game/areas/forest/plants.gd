class_name ForestPlants
extends RefCounted
## Plants and mushrooms you can pick. A few always stand around where you can walk, some only by day or by night, and
## now and then a rare one.

signal grew(plant: Dictionary)
signal picked(plant: Dictionary, count: int)

const APART := 3.0  # metres
const TRIES := 40
const TREES: Array[String] = ["o", "w", "T", "D", "W", "V"]
const HIDDEN := 3  # metres behind a tree where you see nothing

## {kind, at: in metres}
var all: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("forest").plants
var _rules: ForestRules
var _luck := RandomNumberGenerator.new()
var _grows_in := 0.0
var _spots: PackedVector2Array


func _init(rules: ForestRules) -> void:
	_rules = rules
	_luck.randomize()
	_wait()
	rules.day.turned.connect(_on_turned)


static func data(kind: String) -> Dictionary:
	return AreaList.content("forest").plants.kinds[kind]


static func is_rare(kind: String) -> bool:
	return data(kind).get("rare", false)


## Every place where one can stand: on the light grass, away from trees and buildings, and not hidden behind a tree.
func spots() -> PackedVector2Array:
	if _spots.is_empty():
		var map := _rules.map
		for row: int in range(1, map.rows - 1):
			for column: int in range(1, map.columns - 1):
				if map.ground_at(column, row) == ForestPaths.LIGHT_GRASS and _is_free(map, column, row):
					_spots.append(Vector2(column + 0.5, row + 0.6))
	return _spots


func _is_free(map: GroundMap, column: int, row: int) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if map.thing_at(column + x, row + y) in GroundMap.SOLID:
				return false
	for y: int in range(1, HIDDEN + 1):
		for x: int in range(-1, 2):
			if map.thing_at(column + x, row + y) in TREES:
				return false
	var at := Vector2(column + 0.5, row + 0.6)
	for area: Rect2 in _rules.built_on() + [ForestMerchant.area()]:
		if area.grow(1.3).has_point(at):
			return false
	return true


## How many there are at most by themselves. More when more of the forest is open.
func most() -> int:
	var open := _rules.clearings().filter(func(place: Dictionary) -> bool: return _rules.is_clearing_open(place.id)).size()
	return int(_content.around) + (open - 1) * int(_content.more_each_clearing)


## You can walk there now.
func is_reached(at: Vector2) -> bool:
	if at.x > ForestBridge.place().x:
		return _rules.bridge.is_whole
	for path: Dictionary in AreaList.content("forest").closed_paths:
		if at.y < float(path.at[1]) + 1.5 and not _rules.is_path_open(path.id):
			return false
	return true


## For a new forest.
func fill() -> void:
	all.clear()
	while all.size() < most() and grow(_common()):
		pass


## One more of this kind. False when there is no room for it.
func grow(kind: String) -> bool:
	var near := Array(spots()).filter(is_reached)
	for time: int in TRIES:
		var at: Vector2 = near[_luck.randi() % near.size()]
		if all.all(func(plant: Dictionary) -> bool: return plant.at.distance_to(at) >= APART) and at.distance_to(_rules.you_at) > 1.5 \
				and (_rules.golden == null or _rules.golden.chest.get("at", Vector2.INF).distance_to(at) > 1.5):
			var plant := {"kind": kind, "at": at}
			all.append(plant)
			grew.emit(plant)
			return true
	return false


## You get what it gives. Returns how many.
func pick(plant: Dictionary) -> int:
	if plant not in all:
		return 0
	all.erase(plant)
	var count := int(data(plant.kind).count)
	_rules.earn(plant.kind, count)
	picked.emit(plant, count)
	return count


func seconds_to_next() -> float:
	return maxf(0.0, _grows_in) if all.size() < most() else INF


func run(seconds: float) -> void:
	if all.size() >= most():
		return
	_grows_in -= seconds
	if _grows_in <= Clock.SAME_MOMENT:
		_wait()
		var has_rare := all.any(func(plant: Dictionary) -> bool: return is_rare(plant.kind))
		grow(_rare() if not has_rare and _luck.randf() < float(_content.rare_chance) * (1.0 + _rules.book.percent("rare_plants") / 100.0) else _common())


func _wait() -> void:
	_grows_in = _luck.randf_range(_content.grows_each[0], _content.grows_each[1])


func _grows_now(kind: String) -> bool:
	return data(kind).get("when", "") in ["", "night" if _rules.day.is_night() else "day"]


func _common() -> String:
	if _rules.day.is_night() and _luck.randf() < float(_content.night_share):
		return "glowcap"
	return _drawn(_content.kinds.keys().filter(func(kind: String) -> bool: return not is_rare(kind) and _grows_now(kind)))


func _rare() -> String:
	return _content.kinds.keys().filter(func(kind: String) -> bool: return is_rare(kind) and _grows_now(kind))[0]


func _drawn(kinds: Array) -> String:
	var weights := PackedFloat32Array(kinds.map(func(kind: String) -> float: return float(data(kind).weight)))
	return kinds[_luck.rand_weighted(weights)]


## What needs the dark closes in the morning, and the other way around.
func _on_turned(is_night: bool) -> void:
	all = all.filter(func(plant: Dictionary) -> bool: return _grows_now(plant.kind))
	for number: int in int(_content.at_nightfall) if is_night else 0:
		grow("glowcap")


## What this many Workers brought from a night in the forest.
func bring(workers: int, seconds: float) -> void:
	var kinds: Array = _content.kinds.keys().filter(func(kind: String) -> bool: return data(kind).get("common", false))
	for number: int in workers * floori(seconds / 3600.0 / float(_content.brought_each_hours)):
		_rules.earn(_drawn(kinds), 1)


func to_data() -> Array:
	return all.map(func(plant: Dictionary) -> Array: return [plant.kind, plant.at.x, plant.at.y])


## saved: null in a save from before there were plants.
func from_data(saved: Variant) -> void:
	if not saved is Array:
		fill()
		return
	all.clear()
	for one: Array in saved:
		if _content.kinds.has(one[0]):
			all.append({"kind": one[0], "at": Vector2(one[1], one[2])})
