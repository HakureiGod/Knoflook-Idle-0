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
	return worker


func to_data() -> Dictionary:
	return {"name": name, "color": color, "face": face, "rarity": rarity, "trait": trait_id, "experience": experience,
		"job": job, "blocks": blocks, "ores": ores}


func level() -> int:
	return mini(Skills.level_for(experience), int(Content.file("workers").highest_level))


## How far they are in this level, from 0 to 1.
func level_share() -> float:
	if level() >= int(Content.file("workers").highest_level):
		return 1.0
	var from := Skills.total_for(level())
	return float(experience - from) / (Skills.total_for(level() + 1) - from)


## {name, text, and what it does}.
func trait_data() -> Dictionary:
	return Content.file("workers").traits.get(trait_id, {})


## {name, color}.
func rarity_data() -> Dictionary:
	return Content.file("workers").rarities[rarity]


## One number of their trait, or otherwise when it does something else.
func strength(of: String, otherwise := 1.0) -> float:
	return float(trait_data().get(of, otherwise))
