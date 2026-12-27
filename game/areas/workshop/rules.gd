class_name WorkshopRules
extends AreaRules
## The Furnace turns ore into bars, the Anvil turns bars into gear, and the Sawmill turns logs into planks and beams. You
## fill them or start them, and then they work by themselves, also while you are away.

## It lies on the anvil until you take it.
signal finished(gear_id: String)

var _content: Dictionary = AreaList.content("workshop")
var furnace: WorkshopStation
var sawmill: WorkshopSawmill
## What lies on the anvil, and the seconds until it is done.
var _gear := ""
var _gear_in := 0.0
## What got ready while you were away.
var _finished_away := ""
var _is_away := false


func set_up() -> void:
	furnace = WorkshopStation.new(self, _content.bars, int(_content.most_bars))
	sawmill = WorkshopSawmill.new(self, _content.sawmill)


func status() -> String:
	if sawmill.is_watched:
		return "Crafting level %d" % skills.level(WorkshopSawmill.SKILL)
	return "Furnace: %d to go" % furnace.left() if furnace.is_busy() else "The Furnace is empty"


func gears() -> Array:
	return _content.gear.keys()


## See Gear.data.
func gear_data(id: String) -> Dictionary:
	return _content.gear[id]


## [{id, name}]: the tabs of the Anvil. Some only come with something you found.
func kinds() -> Array:
	return _content.kinds.filter(func(kind: Dictionary) -> bool: return not kind.has("with") or gear.has(kind.with))


## What to show of this kind: everything that has no piece, and of each piece the next metal you can make.
func shown(kind: String) -> Array[String]:
	var found: Array[String] = []
	var pieces: Dictionary[String, String] = {}
	for id: String in gears():
		var data := gear_data(id)
		if data.kind != kind or (data.has("once") and is_done(id)):
			continue
		if data.has("area") and not unlocks.is_open(data.area):
			continue
		if data.has("piece") and kind == "drill" and not gear.has("drill"):
			continue
		if not data.has("piece") or data.piece == "axe":  # an axe wears out, so you may want any of them again
			found.append(id)
		elif not pieces.has(data.piece) or is_done(pieces[data.piece]):
			pieces[data.piece] = id
	var axes := found.filter(func(id: String) -> bool: return gear_data(id).get("piece", "") == "axe")
	return found.filter(func(id: String) -> bool: return id not in axes) + pieces.values() + axes


## You never need more of this. Things for Workers: one for everybody, of this metal or a better one.
func is_done(id: String) -> bool:
	var data := gear_data(id)
	if data.has("is_item"):
		return false
	if data.kind != "workers":
		return gear.has(id)
	if data.piece == "axe":  # one lies ready, and you can always make another one after that
		return crew.free_gear(id, gear) > 0
	var count := 0
	for other: String in gears():
		var better := gear_data(other)
		if better.kind == "workers" and better.piece == data.piece and better.rank >= data.rank:
			count += gear.amount(other)
	return count >= maxi(1, crew.workers.size())


## What lies on the anvil, or "".
func forging() -> String:
	return _gear


func is_forging() -> bool:
	return _gear != "" and _gear_in > 0.0


func is_ready() -> bool:
	return _gear != "" and _gear_in <= 0.0


func gear_share() -> float:
	return clampf(1.0 - _gear_in / float(gear_data(_gear).seconds), 0.0, 1.0) if _gear != "" else 0.0


func forges_for() -> float:
	return _gear_in


## What you have to make before this, or "".
func missing_before(id: String) -> String:
	var before: String = gear_data(id).get("after", "")
	return "" if before == "" or gear.has(before) else before


func can_forge(id: String) -> bool:
	return _gear == "" and not is_done(id) and missing_before(id) == "" and bag.has(gear_data(id).needs)


func forge(id: String) -> bool:
	if not can_forge(id) or not spend(gear_data(id).needs):
		return false
	_gear = id
	_gear_in = float(gear_data(id).seconds)
	return true


## Takes what is ready from the anvil. Returns what it is, or "".
func take() -> String:
	if not is_ready():
		return ""
	var taken := _gear
	_gear = ""
	if gear_data(taken).has("is_item"):
		earn(taken, 1)
	else:
		gear.add(taken)
	return taken


## Something waits for you here: gear to take, or enough bars for new gear. Not for things you use up.
func has_news() -> bool:
	return is_open() and (is_ready() or sawmill.can_build() or gears().any(func(id: String) -> bool: return not gear_data(id).has("is_item") and _is_wanted(id) and can_forge(id)))


## Not an axe while everybody in the Forest has one that is as good.
func _is_wanted(id: String) -> bool:
	var data := gear_data(id)
	if data.get("piece", "") != "axe":
		return true
	if not unlocks.is_open(data.area) or crew.workers.is_empty():
		return false
	var there := crew.working_in(data.area)
	return there.any(func(worker: Worker) -> bool: return worker.rank_of("axe") < data.rank) if not there.is_empty() else data.rank == 1


## For the test menu.
func finish_now() -> void:
	_gear_in = minf(_gear_in, 0.1)


func seconds_to_next() -> float:
	return minf(minf(furnace.seconds_to_next(), sawmill.seconds_to_next()), _gear_in if is_forging() else INF)


func run(seconds: float) -> void:
	furnace.run(seconds)
	sawmill.run(seconds)
	if is_forging():
		_gear_in -= seconds
		if _gear_in <= Clock.SAME_MOMENT:
			_gear_in = 0.0
			_finished_away = _gear if _is_away else ""
			finished.emit(_gear)


func start_counting(seconds := 0.0) -> void:
	super(seconds)
	_is_away = true
	_finished_away = ""


## {ready: what got done on the anvil}, or {}.
func stop_counting() -> Dictionary:
	_is_away = false
	return {} if _finished_away == "" else {"ready": _finished_away}


func to_data() -> Dictionary:
	return {"furnace": furnace.to_data(), "sawmill": sawmill.to_data(), "gear": _gear, "gear_in": _gear_in}


func from_data(data: Dictionary) -> void:
	# Before the Sawmill there was only the Furnace, under other names.
	furnace.from_data(data.get("furnace", {"what": data.get("bar", ""), "left": data.get("bars_left", 0), "next_in": data.get("bar_in", 0.0), "used": data.get("used", false)}))
	sawmill.from_data(data.get("sawmill", {}))
	_gear = data.get("gear", "")
	if not _content.gear.has(_gear):
		_gear = ""
	_gear_in = float(data.get("gear_in", 0.0))

