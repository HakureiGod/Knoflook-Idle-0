class_name ForestAnimals
extends RefCounted
## Now and then an animal comes to eat near you. Walk while it eats and stand still while it looks up. When you are close
## it leaves you a gift. Nobody gets hurt. This only goes on while you look at the Forest.

signal came
## It sees you move. Do that for too long and it runs away.
signal startled
signal fled
## You made a friend. full: the set in your book this made full, or "".
signal gave(item: String, count: int, is_new: bool, full: String)

enum State { COMES, EATS, RISES, LOOKS, HAPPY, LEAVES }

const FRIENDS := "friends"
const APPEARS := Vector2(9.0, 14.0)  # metres from you
const COMES_FROM := 6.0
const TRIES := 40
const LONGER := 25.0  # seconds it stays on when you are near

## The animal that is here, or {}: {kind, at, faces_right, state, age: seconds in this state, lasts, alarm: 0 to 1, stays}
var now := {}

var _content: Dictionary = AreaList.content("forest").animals
var _rules: ForestRules
var _luck := RandomNumberGenerator.new()
var _comes_in := 0.0
var _from := Vector2.ZERO
## The last one, so the next one is another kind.
var _last := ""


func _init(rules: ForestRules) -> void:
	_rules = rules
	_luck.randomize()
	_comes_in = float(_content.first_after)


static func data(kind: String) -> Dictionary:
	return AreaList.content("forest").animals.kinds[kind]


## It notices you when you walk now.
func is_near(you: Vector2) -> bool:
	return not now.is_empty() and now.state in [State.EATS, State.RISES, State.LOOKS] and you.distance_to(now.at) < float(_content.notices)


func pass_time(delta: float, you: ForestYou) -> void:
	if now.is_empty():
		if not _rules.golden.now.is_empty():
			return  # never two at once
		_comes_in -= delta * (1.0 + _rules.book.percent("animals") / 100.0)
		if _comes_in <= 0.0:
			if _rules.golden.start_when_due(you.at):
				_wait()
			else:
				come("", you.at)
		return
	now.age += delta
	match now.state:
		State.COMES: _move_to(now.goal, delta, State.EATS)
		State.LEAVES: _leave(delta)
		State.HAPPY:
			if now.age >= float(_content.happy_seconds):
				_run_off(you.at)
		_: _graze(delta, you)


## kind: "" for one that fits the time of the day.
func come(kind: String, you: Vector2) -> bool:
	_wait()
	if kind == "":
		var when := "night" if _rules.day.is_night() else "day"
		var kinds: Array = _content.kinds.keys().filter(func(one: String) -> bool: return data(one).when == when and one != _last)
		kind = kinds[_luck.randi() % kinds.size()]
	var spots := Array(_rules.plants.spots()).filter(_rules.plants.is_reached)
	_last = kind
	for time: int in TRIES:
		var goal: Vector2 = spots[_luck.randi() % spots.size()]
		var far := goal.distance_to(you)
		if far < APPEARS.x or far > APPEARS.y or _rules.golden.chest.get("at", Vector2.INF).distance_to(goal) < 2.0:
			continue
		var from := goal + (goal - you).normalized() * COMES_FROM
		now = {"kind": kind, "at": from, "goal": goal, "faces_right": goal.x > from.x, "state": State.COMES, "age": 0.0, "lasts": 0.0,
			"alarm": 0.0, "stays": float(_content.stays)}
		came.emit()
		return true
	return false


## For the test menu.
func come_soon() -> void:
	_comes_in = 1.0


func _wait() -> void:
	_comes_in = _luck.randf_range(_content.comes_each[0], _content.comes_each[1])


## It eats, lifts its head, looks around, and eats again.
func _graze(delta: float, you: ForestYou) -> void:
	now.stays -= delta
	var near := is_near(you.at)
	if near and you.at.distance_to(now.at) <= float(_content.close):
		_give(you.at)
		return
	if now.state == State.LOOKS and near and you.is_walking() and now.age > float(_content.grace):
		if now.alarm == 0.0:
			startled.emit()
		now.alarm = minf(1.0, now.alarm + delta / float(_content.scared_after))
		now.faces_right = you.at.x > now.at.x
		if now.alarm >= 1.0:
			fled.emit()
			_run_off(you.at)
			return
	if now.stays <= (-LONGER if near else 0.0):
		_run_off(you.at)
	elif now.age >= now.lasts:
		match now.state:
			State.EATS: _begin(State.RISES, float(_content.rises))
			State.RISES: _begin(State.LOOKS, _luck.randf_range(data(now.kind).looks[0], data(now.kind).looks[1]))
			State.LOOKS: _begin(State.EATS, _luck.randf_range(data(now.kind).eats[0], data(now.kind).eats[1]))


func _begin(state: State, lasts := 0.0) -> void:
	now.state = state
	now.age = 0.0
	now.lasts = lasts


func _give(you: Vector2) -> void:
	now.faces_right = you.x > now.at.x
	_begin(State.HAPPY)
	var gift: Dictionary = data(now.kind).gift
	_rules.earn(gift.item, int(gift.count))
	var friend := "friend_%s" % now.kind
	var is_new := not _rules.book.has(friend)
	gave.emit(gift.item, int(gift.count), is_new, _rules.book.add(friend))


func _run_off(you: Vector2) -> void:
	_from = you
	_begin(State.LEAVES)


func _move_to(goal: Vector2, delta: float, then: State) -> void:
	now.at = now.at.move_toward(goal, float(_content.run_speed) * delta)
	if now.at.is_equal_approx(goal):
		_begin(then, 2.0)


func _leave(delta: float) -> void:
	var way: Vector2 = (now.at - _from).normalized() if now.at.distance_to(_from) > 0.1 else Vector2.RIGHT
	now.at += way * float(_content.run_speed) * delta
	now.faces_right = way.x > 0.0
	if now.age > 2.5:
		now = {}
