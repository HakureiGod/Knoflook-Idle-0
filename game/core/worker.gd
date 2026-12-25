class_name Worker
extends RefCounted
## One of your Workers: who they are, what they are good at, and what they did so far.

var name := ""
var color := ""
var face := 1
var rarity := "common"
var trait_id := ""
var experience := 0
## The area they work in, or "".
var job := ""
var blocks := 0
var ores := 0
## The talent you chose at each step, or "".
var talents: Array[String] = ["", "", "", ""]

## What they wear: {piece: the gear, or ""}. See Crew.give.
var wears: Dictionary[String, String] = {"pickaxe": "", "helmet": ""}

## _totals[level]: all the experience a level takes, counted from level 1.
static var _totals: PackedInt64Array = []


static func from_data(data: Dictionary) -> Worker:
	var worker := Worker.new()
	worker.name = data.get("name", "")
	worker.color = data.get("color", "red")
	worker.face = int(data.get("face", 1))
	worker.rarity = data.get("rarity", "common")
	worker.trait_id = data.get("trait", "")
	worker.experience = int(data.get("experience", 0))
	worker.job = data.get("job", "")
	worker.blocks = int(data.get("blocks", 0))
	worker.ores = int(data.get("ores", 0))
	var chosen: Array = data.get("talents", [])
	for step: int in mini(chosen.size(), worker.talents.size()):
		worker.talents[step] = chosen[step]
	for piece: String in worker.wears:
		worker.wears[piece] = data.get("wears", {}).get(piece, "")
	return worker


func to_data() -> Dictionary:
	return {"name": name, "color": color, "face": face, "rarity": rarity, "trait": trait_id, "experience": experience,
		"job": job, "blocks": blocks, "ores": ores, "talents": talents.duplicate(), "wears": wears.duplicate()}


func level() -> int:
	var found := 1
	while found < highest_level() and experience >= total_for(found + 1):
		found += 1
	return found


## How far they are in this level: {have, needs}. At the highest level both are 0.
func progress() -> Dictionary:
	var now := level()
	if now >= highest_level():
		return {"have": 0, "needs": 0}
	return {"have": experience - total_for(now), "needs": total_for(now + 1) - total_for(now)}


static func highest_level() -> int:
	return int(Content.file("workers").highest_level)


static func total_for(level_number: int) -> int:
	if _totals.is_empty():
		_totals = [0, 0]
		var cost: float = Content.file("workers").first_level_experience
		for next: int in range(2, highest_level() + 1):
			_totals.append(_totals[next - 1] + roundi(cost))
			cost *= float(Content.file("workers")["growth" if next < int(Content.file("workers").later_from) else "later_growth"])
	return _totals[level_number]


## Levels make them faster and stronger in turns. This tells if this one made them faster.
static func is_speed_level(level_number: int) -> bool:
	return level_number % 2 == 0


## How fast they work, with their level and their trait. 1 is a new Worker without one.
func speed() -> float:
	return strength("speed") * (1.0 + (level() / 2) * float(Content.file("workers").level_speed))


## How hard they hit, with their level and their pickaxe.
func damage() -> float:
	return own_damage() * gear_times("damage")


## The same without their pickaxe, for on a machine.
func own_damage() -> float:
	return 1.0 + ((level() - 1) / 2) * float(Content.file("workers").level_damage)


## How many times better their gear makes them at this.
func gear_times(of: String) -> float:
	var times := 1.0
	for piece: String in wears:
		times *= float(Gear.data(wears[piece]).get(of, 1.0))
	return times


## How good the metal of a piece they wear is: 1 for copper, and 0 for nothing.
func rank_of(piece: String) -> int:
	return int(Gear.data(wears[piece]).get("rank", 0))


## The metal of a piece they wear, or "".
func metal_of(piece: String) -> String:
	return Gear.data(wears[piece]).get("metal", "")


## The armour you see on them: {piece: metal}.
func armour() -> Dictionary:
	return {} if wears.helmet == "" else {"helmet": metal_of("helmet")}


## The two talents of this step: the one of their trait, and the one for everybody.
func choices(step: int) -> Array[String]:
	var two: Array[String] = [trait_data().talents[step], Content.file("workers").general_talents[step]]
	return two


static func talent_level(step: int) -> int:
	return int(Content.file("workers").talent_levels[step])


## {name, text, and its numbers}.
static func talent_data(id: String) -> Dictionary:
	return Content.file("workers").talents[id]


## What it does, with its numbers filled in.
static func talent_text(id: String) -> String:
	var numbers := {}
	for key: String in talent_data(id):
		var value: Variant = talent_data(id)[key]
		numbers[key] = int(value) if value is float and value == floorf(value) else value
	return talent_data(id).text.format(numbers)


func is_reached(step: int) -> bool:
	return level() >= talent_level(step)


## If there is a talent to choose that you haven't chosen yet.
func has_choice() -> bool:
	return range(talents.size()).any(func(step: int) -> bool: return talents[step] == "" and is_reached(step))


## Gold for this talent: nothing for the first one of a step, and something to change it.
func talent_cost(step: int) -> int:
	return 0 if talents[step] == "" else int(Content.file("workers").talent_costs[step])


func choose_talent(step: int, id: String, bag: Bag) -> bool:
	if not is_reached(step) or id not in choices(step) or talents[step] == id:
		return false
	var cost := talent_cost(step)
	if cost > 0 and not bag.take({Bag.GOLD: cost}):
		return false
	talents[step] = id
	return true


## {name, text, and what it does}.
func trait_data() -> Dictionary:
	return Content.file("workers").traits.get(trait_id, {})


## {name, color}.
func rarity_data() -> Dictionary:
	return Content.file("workers").rarities[rarity]


## One number of their trait, or otherwise when it does something else.
func strength(of: String, otherwise := 1.0) -> float:
	return float(trait_data().get(of, otherwise))
