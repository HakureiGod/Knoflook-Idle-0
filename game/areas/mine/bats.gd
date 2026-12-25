class_name MineBats
extends RefCounted
## A swarm of bats that flies up through the shaft. Each holds something. Hit one and it drops that. The ones you
## miss fly away with it, and you lose nothing.

## This one dropped what it had. bat: {item, count, age, lane}
signal dropped(bat: Dictionary)

## How many you hit of this swarm.
var hits := 0
## The ones that still hold something: {item, count, age: seconds in the shaft, below 0 it still has to come, lane: 0 to 1}
var here: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("mine").events.bats


## A new swarm, in a few groups. row: how deep you are.
func come(luck: RandomNumberGenerator, row: int) -> void:
	here.clear()
	hits = 0
	var gold := int(_content.gold) + row / int(_content.gold_rows)
	for number: int in count():
		var group := number / int(_content.together)
		var place := number % int(_content.together)
		var has_gold := number % 2 == 0
		here.append({"item": Bag.GOLD if has_gold else MineOres.pick(luck, MineOres.PLAIN, row),
			"count": gold if has_gold else int(_content.ores),
			"age": -group * float(_content.group_every) - place * 0.35,
			"lane": (place + luck.randf_range(0.25, 0.75)) / int(_content.together)})


## How many are in one swarm.
func count() -> int:
	return int(_content.count)


## How long one takes from the bottom to the top.
func flies() -> float:
	return float(_content.flies)


func hit(bat: Dictionary, rules: MineRules) -> void:
	if bat not in here:
		return
	here.erase(bat)
	hits += 1
	rules.earn(bat.item, bat.count)
	dropped.emit(bat)


func run(seconds: float) -> void:
	for bat: Dictionary in here:
		bat.age += seconds
	here.assign(here.filter(func(bat: Dictionary) -> bool: return bat.age < flies()))
