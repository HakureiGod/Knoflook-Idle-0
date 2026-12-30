class_name WorkshopRules
extends AreaRules
## The Furnace turns ore into bars and the Sawmill turns logs into planks and beams. At the Anvil you make things of
## metal, and at the workbench things of wood. You fill them or start them, and then they work by themselves, also while
## you are away.

var furnace: WorkshopStation
var sawmill: WorkshopSawmill
var anvil: WorkshopBench
var workbench: WorkshopBench

var _content: Dictionary = AreaList.content("workshop")
## What got ready while you were away.
var _finished_away: Array[String] = []
var _is_away := false


func set_up() -> void:
	furnace = WorkshopStation.new(self, _content.bars, int(_content.most_bars))
	sawmill = WorkshopSawmill.new(self, _content.sawmill)
	anvil = WorkshopBench.new(self, WorkshopBench.ANVIL, _content.gear, _content.kinds)
	workbench = WorkshopBench.new(self, WorkshopBench.WORKBENCH, _content.gear, _content.wood_kinds)
	for bench: WorkshopBench in benches():
		bench.finished.connect(func(thing: String) -> void:
			if _is_away:
				_finished_away.append(thing))


## Also the workbench while there is no Forest yet.
func benches() -> Array[WorkshopBench]:
	return [anvil, workbench]


func status() -> String:
	if sawmill.is_watched:
		return "Crafting level %d" % skills.level(WorkshopSawmill.SKILL)
	return "Furnace: %d to go" % furnace.left() if furnace.is_busy() else "The Furnace is empty"


## Everything you can make on both. See Gear.data.
func gears() -> Array:
	return _content.gear.keys()


func gear_data(id: String) -> Dictionary:
	return _content.gear[id]


func level_goals() -> Array[Dictionary]:
	var goals: Array[Dictionary] = []
	for item: String in _content.sawmill.makes:
		goals.append({"skill": WorkshopSawmill.SKILL, "level": int(sawmill.recipe(item).get("level", 1)), "what": Content.item_name(item).to_lower()})
	for thing: String in gears():
		goals.append({"skill": WorkshopSawmill.SKILL, "level": int(gear_data(thing).get("level", 1)), "what": gear_data(thing).name.to_lower()})
	return goals


## Something waits for you here.
func has_news() -> bool:
	return is_open() and (anvil.has_news() or has_wood_news())


## The same, on the side for wood.
func has_wood_news() -> bool:
	return sawmill.has_place() and (sawmill.can_build() or workbench.has_news())


## For the test menu.
func finish_now() -> void:
	for bench: WorkshopBench in benches():
		bench.finish_now()


func seconds_to_next() -> float:
	return minf(minf(furnace.seconds_to_next(), sawmill.seconds_to_next()), minf(anvil.seconds_to_next(), workbench.seconds_to_next()))


func run(seconds: float) -> void:
	furnace.run(seconds)
	sawmill.run(seconds)
	anvil.run(seconds)
	workbench.run(seconds)


func start_counting(seconds := 0.0) -> void:
	super(seconds)
	_is_away = true
	_finished_away.clear()


## {ready: [what got done]}, or {}.
func stop_counting() -> Dictionary:
	_is_away = false
	return {} if _finished_away.is_empty() else {"ready": _finished_away.duplicate()}


func to_data() -> Dictionary:
	return {"furnace": furnace.to_data(), "sawmill": sawmill.to_data(), "anvil": anvil.to_data(), "workbench": workbench.to_data()}


func from_data(data: Dictionary) -> void:
	# Before the Sawmill there was only the Furnace, and before the workbench only the Anvil, under other names.
	furnace.from_data(data.get("furnace", {"what": data.get("bar", ""), "left": data.get("bars_left", 0), "next_in": data.get("bar_in", 0.0), "used": data.get("used", false)}))
	sawmill.from_data(data.get("sawmill", {}))
	var before := {"what": data.get("gear", ""), "ready_in": data.get("gear_in", 0.0)}
	anvil.from_data(data.get("anvil", before))
	workbench.from_data(data.get("workbench", before))
