class_name MinePickaxe
extends RefCounted
## Your pickaxe: how sharp it is, the parts you made, and the ones on it. A part is yours for good.

signal changed

const HEAD := "head"
const HANDLE := "handle"
const GEM := "gem"
const SLOTS: Array[String] = [HEAD, HANDLE, GEM]
## What an extra hit came from.
const AROUND := "around"
const BELOW := "below"
const LIGHTNING := "lightning"
const POWER := "power"

## How many times you made it sharper.
var sharpened := 0
## Decides of which metal it is.
var gear: Gear

var _content: Dictionary = AreaList.content("mine")
var _made: Array[String] = []
## The part in each slot. "" is what you started with.
var _worn: Dictionary[String, String] = {HEAD: "", HANDLE: "", GEM: ""}


func power() -> int:
	return _power_at(sharpened)


## How much damage the next time adds.
func next_power() -> int:
	return _power_at(sharpened + 1) - power()


## How many times as tough this ore is for your metal.
func hardness(ore: String) -> float:
	var data: Dictionary = AreaList.content("mine").ores.get(ore, {})
	return float(data.get("hard", 1.0)) if metal() < int(data.get("soft_from", 0)) else 1.0


func _power_at(sharpness: int) -> int:
	return roundi((1 + sharpness) * float(metal_data().times) * float(_effect(HANDLE, "harder", 1.0)))


## The number of the best metal you forged: 0 is what you started with.
func metal() -> int:
	var best := 0
	for number: int in _content.metals.size():
		if gear and gear.has(_content.metals[number].gear):
			best = number
	return best


## {gear, name, highest: how many times you can sharpen it, times: how much harder it hits}
func metal_data() -> Dictionary:
	return _content.metals[metal()]


## The name of the metal after this one, or "".
func next_metal() -> String:
	return _content.metals[metal() + 1].name if metal() + 1 < _content.metals.size() else ""


func can_sharpen() -> bool:
	return sharpened < int(metal_data().highest)


## Gold for the next point of damage.
func sharpen_cost() -> int:
	return roundi(float(_content.sharpen_cost) * pow(float(_content.sharpen_growth), sharpened))


func sharpen() -> void:
	sharpened += 1
	changed.emit()


func parts_for(slot: String) -> Array[String]:
	var found: Array[String] = []
	for part: String in _content.parts:
		if _content.parts[part].slot == slot:
			found.append(part)
	return found


func all_parts() -> Array:
	return _content.parts.keys()


## {slot, name, text, cost}, and what it does. A part you can only win has no cost, but from: how you get it.
func part(id: String) -> Dictionary:
	var better := gear.better_part(id) if gear else {}
	return _content.parts[id].merged(better.better, true) if not better.is_empty() else _content.parts.get(id, {})


func is_made(id: String) -> bool:
	return id == "" or id in _made or (gear and not gear.better_part(id).is_empty())


func worn(slot: String) -> String:
	return _worn[slot]


func make(id: String) -> void:
	get_part(id)
	wear(part(id).slot, id)


## It is yours, but not on your pickaxe yet.
func get_part(id: String) -> void:
	if not is_made(id):
		_made.append(id)
		changed.emit()


func wear(slot: String, id: String) -> void:
	if is_made(id):
		_worn[slot] = id
		changed.emit()


## The wood of this handle: "" for a plain one.
func wood(id := _worn[HANDLE]) -> String:
	return gear.better_part(id).get("wood", "") if gear and id != "" else ""


## How many blocks away you can hit.
func reach() -> int:
	return int(_effect(HANDLE, "reach", 1))


## How much faster you hit than with the old handle.
func speed() -> float:
	return _effect(HANDLE, "speed", 1.0)


## Damage of one hit on a boss.
func boss_power() -> int:
	return roundi(power() * float(_effect(HANDLE, "boss_damage", 1.0)))


## With a head that hits what is under it, you start each column at the top.
func digs_from_top() -> bool:
	return _effect(HEAD, BELOW, 0.0) > 0.0


func shows_veins() -> bool:
	return _effect(GEM, "shows_veins", false)


## The extra hits that come with one hit on this block: [{cell, damage, from}].
func extra_hits(ground: MineGround, block: Vector2i, luck: RandomNumberGenerator) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var around: float = _effect(HEAD, AROUND, 0.0)
	if around > 0.0:
		for side: Vector2i in MineWays.SIDES:
			_add_hit(hits, ground, block + side, power() * around, AROUND, luck)
	var below: float = _effect(HEAD, BELOW, 0.0)
	var cell := block + Vector2i.DOWN
	var lowest := block.y + int(_effect(HEAD, "below_rows", 0))
	while below > 0.0 and cell.y <= lowest and ground.is_dirt(cell):
		_add_hit(hits, ground, cell, power() * below, BELOW, luck)
		cell += Vector2i.DOWN
	if luck.randf() < float(_effect(GEM, "lightning_chance", 0.0)):
		var others := ground.dirt_left()
		others.erase(block)
		for number: int in mini(int(_effect(GEM, "lightning_blocks", 0)), others.size()):
			var target := others[luck.randi_range(0, others.size() - 1)]
			others.erase(target)
			_add_hit(hits, ground, target, power(), LIGHTNING, luck)
	return hits


func to_data() -> Dictionary:
	return {"sharpened": sharpened, "made": _made.duplicate(), "worn": _worn.duplicate()}


func from_data(data: Dictionary) -> void:
	sharpened = int(data.get("sharpened", 0))
	_made.assign(data.get("made", []))
	for slot: String in SLOTS:
		var id: String = data.get("worn", {}).get(slot, "")
		_worn[slot] = id if is_made(id) and (id == "" or part(id).get("slot") == slot) else ""
	changed.emit()


## Half a point of damage is 1 point half of the time.
func _add_hit(
		hits: Array[Dictionary], ground: MineGround, cell: Vector2i, damage: float, from: String,
		luck: RandomNumberGenerator) -> void:
	var whole := floori(damage) + (1 if luck.randf() < damage - floorf(damage) else 0)
	if whole > 0 and ground.is_dirt(cell):
		hits.append({"cell": cell, "damage": whole, "from": from})


func _effect(slot: String, effect: String, otherwise: Variant) -> Variant:
	return part(_worn[slot]).get(effect, otherwise)
