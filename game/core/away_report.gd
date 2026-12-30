class_name AwayReport
extends RefCounted
## What happened while you were away: {seconds, counted, areas: [{id, title, items: {item: count}, story: more to tell,
## see the area's stop_counting()}]}. It waits, also in the save file, until you have looked at it.


## Two times away in a row, told as one.
static func merge(old: Dictionary, new: Dictionary) -> Dictionary:
	if old.is_empty():
		return new
	var both := new.duplicate(true)
	both.seconds += old.seconds
	both.counted += old.counted
	both.tickets = int(old.get("tickets", 0)) + int(new.get("tickets", 0))
	for before: Dictionary in old.areas:
		var same: Array = both.areas.filter(func(area: Dictionary) -> bool: return area.id == before.id)
		if same.is_empty():
			both.areas.append(before)
			continue
		var area: Dictionary = same[0]
		for item: String in before.items:
			area.items[item] = int(area.items.get(item, 0)) + int(before.items[item])
		area.story = _merge_stories(before.story, area.story)
	return both


## Someone is no longer in your crew, so everyone after them moves up a place.
static func forget_worker(report: Dictionary, number: int) -> void:
	for area: Dictionary in report.get("areas", []):
		for list: String in ["workers", "crew"]:
			if not area.story.has(list):
				continue
			area.story[list] = area.story[list].filter(func(told: Dictionary) -> bool: return int(told.number) != number)
			for told: Dictionary in area.story[list]:
				told.number = int(told.number) - int(int(told.number) > number)


## Everything that was dug up, without the gold.
static func ores_in(report: Dictionary) -> int:
	var count := 0
	for area: Dictionary in report.areas:
		for item: String in area.items:
			count += int(area.items[item]) if area.id == "mine" and item != Bag.GOLD else 0
	return count


## What got made. An older version kept only one, without a list.
static func ready_in(story: Dictionary) -> Array:
	var made: Variant = story.get("ready", [])
	return made.duplicate() if made is Array else [made]


static func _merge_stories(old: Dictionary, new: Dictionary) -> Dictionary:
	if old.is_empty() or new.is_empty():
		return old if new.is_empty() else new
	if old.has("crew") and new.has("crew"):
		var told := new.duplicate(true)
		for worker: Dictionary in told.crew:
			for before: Dictionary in old.crew:
				if int(before.number) == int(worker.number):
					worker.was = before.was
		return told
	if old.has("ready") and new.has("ready"):
		var made := ready_in(old)
		made.append_array(ready_in(new).filter(func(id: String) -> bool: return id not in made))
		return {"ready": made}
	if not old.has("from"):  # only the mine tells how deep you went
		return new
	var both := new.duplicate(true)
	both.from = old.from
	both.find = old.find if new.find.is_empty() else new.find
	if old.has("drill") and not both.has("drill"):
		both.drill = old.drill
	for worker: Dictionary in both.workers:
		for before: Dictionary in old.workers:
			if int(before.number) == int(worker.number):
				worker.was = before.was
	return both
