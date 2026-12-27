class_name Gear
extends RefCounted
## Everything special that is never sold: what you forged for yourself and for your Workers, and the old anvil.
## What it does is in the content of the Workshop.

signal changed

## You can have more of the things for Workers.
var _owned: Array[String] = []


## {name, kind, needs, seconds, text}, and maybe after: what you make before it, piece and metal: what you wear,
## rank: higher is better, is_item: goes in your bag, and what it does.
static func data(id: String) -> Dictionary:
	return AreaList.content("workshop").gear.get(id, {})


func has(id: String) -> bool:
	return id in _owned


func amount(id: String) -> int:
	return _owned.count(id)


func add(id: String) -> void:
	if not has(id) or data(id).get("kind", "") == "workers":
		_owned.append(id)
		changed.emit()


## One of these is gone, such as an old axe.
func lose(id: String) -> void:
	if has(id):
		_owned.erase(id)
		changed.emit()


## The highest number of this in all your own gear, such as "hearts". 0 when nothing has it.
func best(of: String) -> int:
	var found := 0
	for id: String in _owned:
		found = maxi(found, int(data(id).get(of, 0)))
	return found


## The same for the parts of your Drill, with a number for when you have none.
func most(of: String, otherwise: float) -> float:
	for id: String in _owned:
		otherwise = maxf(otherwise, float(data(id).get(of, 0.0)))
	return otherwise


## The best metal you have of this part of your Drill, or "".
func metal_of(piece: String) -> String:
	var found := ""
	for id: String in AreaList.content("workshop").gear:
		if has(id) and data(id).kind == "drill" and data(id).get("piece", "") == piece:
			found = data(id).metal
	return found


## The armour you wear: {piece: metal}.
func wears() -> Dictionary:
	var worn := {}
	for id: String in AreaList.content("workshop").gear:
		var thing := data(id)
		if has(id) and thing.kind == "you" and thing.piece != "pickaxe":
			worn[thing.piece] = thing.metal
	return worn


## The best you have for this part of your pickaxe, such as a better handle, or {}.
func better_part(part: String) -> Dictionary:
	var found := {}
	if part == "":
		return found
	for id: String in _owned:  # you make the best one last
		if data(id).get("part", "") == part:
			found = data(id)
	return found


func to_data() -> Array:
	return _owned.duplicate()


func from_data(data_list: Array) -> void:
	_owned.assign(data_list)
	changed.emit()
