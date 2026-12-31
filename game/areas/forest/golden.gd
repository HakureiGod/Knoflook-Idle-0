class_name ForestGolden
extends RefCounted
## The golden deer. It comes once in a few days, runs ahead of you, waits, and brings you to a chest.

signal came
signal ran
signal gave_up
signal arrived(full: String)

const STEP := 6.5  # metres between two places where it waits
const FRIEND := "friend_golden_deer"
const TRIES := 14
const APPEARS := 4.5  # metres ahead of you

## {kind, at, faces_right, is_running, waits: seconds it waits already} or {}
var now := {}
## What it brought you to: {at, prize}, or {}.
var chest := {}

var _content: Dictionary = AreaList.content("forest").golden_deer
var _rules: ForestRules
var _luck := RandomNumberGenerator.new()
## Seconds until it can come again. The time you are away counts too.
var comes_in := 0.0
var _way := PackedVector2Array()


func _init(rules: ForestRules) -> void:
	_rules = rules
	_luck.randomize()
	comes_in = float(_content.first_after_hours) * 3600.0


func run(seconds: float) -> void:
	comes_in = maxf(0.0, comes_in - seconds)


func start_when_due(you: Vector2) -> bool:
	return comes_in <= 0.0 and chest.is_empty() and start(you)


## The longest way of a few leads you around.
func start(you: Vector2) -> bool:
	var spots := Array(_rules.plants.spots()).filter(_rules.plants.is_reached)
	var best := 0.0
	for time: int in TRIES:
		var goal: Vector2 = spots[_luck.randi() % spots.size()]
		var way := _rules.paths().way(you, goal)
		if way.is_empty() or not way[-1].is_equal_approx(goal):
			continue
		var far := ForestPaths.length(you, way)
		if far > best and far <= float(_content.longest):
			best = far
			_way = way
	if best < STEP:
		return false
	now = {"kind": "golden_deer", "at": you, "faces_right": true, "is_running": false, "waits": 0.0, "left": APPEARS}
	_run(APPEARS / float(_content.run_speed))
	comes_in = _luck.randf_range(_content.comes_each_hours[0], _content.comes_each_hours[1]) * 3600.0
	came.emit()
	return true


func pass_time(delta: float, you: ForestYou) -> void:
	if now.is_empty():
		return
	if now.is_running:
		_run(delta)
		return
	now.waits += delta
	now.faces_right = you.at.x > now.at.x
	if you.at.distance_to(now.at) < float(_content.close) and now.waits > 0.6:
		now.is_running = true
		now.left = STEP
		ran.emit()
	elif now.waits > float(_content.waits_for):
		now = {}
		comes_in = 3600.0
		gave_up.emit()


func _run(delta: float) -> void:
	var far := minf(float(_content.run_speed) * delta, now.left)
	now.left -= far
	while far > 0.0 and not _way.is_empty():
		var next := _way[0]
		if absf(next.x - now.at.x) > 0.05:
			now.faces_right = next.x > now.at.x
		var left: float = now.at.distance_to(next)
		now.at = now.at.move_toward(next, far)
		far -= left
		if now.at.is_equal_approx(next):
			_way.remove_at(0)
	if _way.is_empty():
		var at: Vector2 = now.at
		now = {}
		chest = {"at": at, "prize": ChestPrizes.pick(prizes(), _luck)}
		arrived.emit(_rules.book.add(FRIEND))
	elif now.left <= 0.0:
		now.is_running = false
		now.waits = 0.0


func prizes() -> Array[Dictionary]:
	return ChestPrizes.all(_content, _rules.book, _rules.tickets != null and _rules.tickets.is_on())


## Everything in it is yours now. Returns {item: count}.
func open_chest() -> Dictionary:
	if chest.is_empty():
		return {}
	var got: Dictionary = {chest.prize.item: int(chest.prize.count)}
	for item: String in _content.always:
		got[item] = int(got.get(item, 0)) + int(_content.always[item])
	chest = {}
	for item: String in got:
		if item == Tickets.ITEM:
			_rules.tickets.gain()
		else:
			_rules.earn(item, got[item])
	return got


func to_data() -> Dictionary:
	return {"comes_in": comes_in, "chest": {} if chest.is_empty() else {"at": [chest.at.x, chest.at.y], "prize": chest.prize}}


func from_data(saved: Dictionary) -> void:
	comes_in = float(saved.get("comes_in", comes_in))
	var kept: Dictionary = saved.get("chest", {})
	chest = {} if kept.is_empty() else {"at": Vector2(kept.at[0], kept.at[1]), "prize": kept.prize}
