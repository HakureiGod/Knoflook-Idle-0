class_name Worker
extends RefCounted
## One of your Workers: who they are, what they are good at, and what they did so far.

var name := ""
var color := ""
var face := 1
var rarity := "common"
var trait_id := ""
var experience := 0
## How much faster they learn, in percent. See Album.
var learns_more := 0
## How much faster they work on what you cooked, in percent.
var fed := 0
## What is left over from learning faster, less than 1.
var _learned := 0.0
## The area they work in, or "".
var job := ""
var blocks := 0
var ores := 0
var trees := 0
var logs := 0
## What you told them to do in their area, such as which trees to chop. The area knows what is in it.
var order: Dictionary = {}
## Seconds they used their axe since it was sharp, and how often you sharpened it.
var axe_used := 0.0
var axe_sharpened := 0
## The talent you chose at each step, or "".
var talents: Array[String] = ["", "", "", ""]

## What they wear: {piece: the gear, or ""}. See Crew.give.
var wears: Dictionary[String, String] = {"pickaxe": "", "helmet": "", "axe": ""}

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
	worker._learned = float(data.get("learned", 0.0))
	worker.job = data.get("job", "")
	worker.blocks = int(data.get("blocks", 0))
	worker.ores = int(data.get("ores", 0))
	worker.trees = int(data.get("trees", 0))
	worker.logs = int(data.get("logs", 0))
	worker.order = data.get("order", {}).duplicate()
	worker.axe_used = float(data.get("axe_used", 0.0))
	worker.axe_sharpened = int(data.get("axe_sharpened", 0))
	var chosen: Array = data.get("talents", [])
	for step: int in mini(chosen.size(), worker.talents.size()):
		worker.talents[step] = chosen[step]
	for piece: String in worker.wears:
		worker.wears[piece] = data.get("wears", {}).get(piece, "")
	return worker


func to_data() -> Dictionary:
	return {"name": name, "color": color, "face": face, "rarity": rarity, "trait": trait_id, "experience": experience, "learned": _learned,
		"job": job, "blocks": blocks, "ores": ores, "talents": talents.duplicate(), "wears": wears.duplicate(),
		"trees": trees, "logs": logs, "order": order.duplicate(), "axe_used": axe_used, "axe_sharpened": axe_sharpened}


func learn(count: int) -> void:
	_learned += count * learns_more / 100.0
	experience += count + int(_learned)
	_learned -= int(_learned)


func level() -> int:
	return level_for(experience)


static func level_for(count: int) -> int:
	total_for(1)  # fills the list
	return maxi(1, _totals.bsearch(count, false) - 1)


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
	return rarity_times() * strength("speed") * (1.0 + fed / 100.0) * (1.0 + (level() / 2) * float(Content.file("workers").level_speed))


## How hard they hit, with their level and their pickaxe.
func damage() -> float:
	return own_damage() * gear_times("damage")


## The same without their pickaxe, for on a machine.
func own_damage() -> float:
	return rarity_times() * (1.0 + ((level() - 1) / 2) * float(Content.file("workers").level_damage))


## How much better their rarity makes them, at the same level.
func rarity_times() -> float:
	return float(rarity_data().times)


## How many times better their gear makes them at this.
func gear_times(of: String) -> float:
	var times := 1.0
	for piece: String in wears:
		times *= float(Gear.data(wears[piece]).get(of, 1.0))
	return times


## They used their axe for this many seconds.
func use_axe(seconds: float) -> void:
	if not keeps_sharp():
		axe_used += seconds


func keeps_sharp() -> bool:
	return strength("never_blunt", 0.0) > 0.0


## Seconds their axe stays sharp. Each time you sharpen it a bit shorter.
func axe_lasts() -> float:
	var axe := Gear.data(wears.axe)
	return 0.0 if axe.is_empty() else float(axe.hours) * 3600.0 * maxf(float(axe.least), pow(float(axe.shorter), axe_sharpened))


## 1 is sharp and 0 is worn.
func axe_share() -> float:
	return 0.0 if wears.axe == "" else 1.0 if keeps_sharp() else clampf(1.0 - axe_used / axe_lasts(), 0.0, 1.0)


func is_axe_worn() -> bool:
	return wears.axe != "" and axe_share() <= 0.0


func sharpen_cost() -> int:
	return roundi(float(Gear.data(wears.axe).get("sharpen", 0)) * (1.0 + axe_sharpened * 0.5))


func sharpen_axe(bag: Bag) -> bool:
	if wears.axe == "" or axe_used <= 0.0 or not bag.take({Bag.GOLD: sharpen_cost()}):
		return false
	axe_used = 0.0
	axe_sharpened += 1
	return true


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
static func talent_text(id: String, area := "") -> String:
	var numbers := {}
	for key: String in talent_data(id):
		var value: Variant = talent_data(id)[key]
		numbers[key] = int(value) if value is float and value == floorf(value) else value
	return _text_for(area, talent_data(id)).format(numbers)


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


## {name, text, and what it does}. A higher rarity has a stronger one.
func trait_data() -> Dictionary:
	var data: Dictionary = Content.file("workers").traits.get(trait_id, {})
	return data.merged(data.get("better", {}).get(rarity, {}), true)


## What their trait does where they work.
func trait_text() -> String:
	return _text_for(job, trait_data())


## Some things do something else with trees than with stone.
static func _text_for(area: String, data: Dictionary) -> String:
	return data.get("tree_text", data.text) if area == "forest" else data.text


## {name, color}.
func rarity_data() -> Dictionary:
	return Content.file("workers").rarities[rarity]


## One number of their trait, or otherwise when it does something else.
func strength(of: String, otherwise := 1.0) -> float:
	var data: Dictionary = Content.file("workers").traits.get(trait_id, {})
	return float(data.get("better", {}).get(rarity, {}).get(of, data.get(of, otherwise)))


## If their trait finds a gem in this block or tree. of: "gem_every" or "gem_every_trees". count: how many they did.
func finds_gem(of: String, count: int) -> bool:
	var every := int(strength(of, 0.0))
	return every > 0 and count % every == 0
