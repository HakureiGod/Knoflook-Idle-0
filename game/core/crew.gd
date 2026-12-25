class_name Crew
extends RefCounted
## All your Workers, for every area.

signal joined(worker: Worker)
signal leveled(worker: Worker)

## How many faces there are to choose from.
const FACES := 48

var workers: Array[Worker] = []
## People you know who are not in your crew. You can hire them later.
var at_home: Array[Worker] = []

## How many you have looked at.
var _seen := 0


func add(worker: Worker) -> void:
	workers.append(worker)
	joined.emit(worker)


## Everyone with a job in this area.
func working_in(area: String) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool: return worker.job == area)


func has_new() -> bool:
	return workers.size() > _seen


## Someone reached a level where you choose a talent.
func has_choice() -> bool:
	return workers.any(func(worker: Worker) -> bool: return worker.has_choice())


func mark_seen() -> void:
	_seen = workers.size()


## New Workers to choose from, each with another look, name and trait. The same number gives the same ones.
static func make(count: int, number: int) -> Array[Worker]:
	var content := Content.file("workers")
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector2i(number, 12))
	var names := _shuffled(content.names, luck)
	var colors := _shuffled(content.colors, luck)
	var traits := _shuffled(content.traits.keys(), luck)
	var faces := _shuffled(range(1, FACES + 1), luck)
	var made: Array[Worker] = []
	for index: int in count:
		var worker := Worker.new()
		worker.name = names[index]
		worker.color = colors[index % colors.size()]
		worker.trait_id = traits[index % traits.size()]
		worker.face = faces[index]
		made.append(worker)
	return made


func to_data() -> Dictionary:
	return {"seen": _seen, "workers": _all_data(workers), "home": _all_data(at_home)}


func from_data(data: Dictionary) -> void:
	_seen = int(data.get("seen", 0))
	workers.assign(data.get("workers", []).map(Worker.from_data))
	at_home.assign(data.get("home", []).map(Worker.from_data))


static func _all_data(list: Array[Worker]) -> Array:
	return list.map(func(worker: Worker) -> Dictionary: return worker.to_data())


static func _shuffled(from: Array, luck: RandomNumberGenerator) -> Array:
	var order := from.duplicate()
	for last: int in range(order.size() - 1, 0, -1):
		var other := luck.randi_range(0, last)
		var kept: Variant = order[last]
		order[last] = order[other]
		order[other] = kept
	return order
