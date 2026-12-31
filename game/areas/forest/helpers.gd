class_name ForestHelpers
extends RefCounted
## Your Workers in the Forest. Each walks from tree to tree in the clearing you chose, chops the kind you chose, and stops
## at your log limit. They run without a screen, so it goes the same while you look and while you are away.

## Why someone does nothing, or is slow.
const NO_AXE := "no_axe"
const LIMIT := "limit"
const WORN := "worn"

const AREA := "forest"
const NONE := -1
const WORN_SPEED := 0.5

## The game is closed: they go slower, and chop a whole tree in one go to save time.
var is_away := false
var talents: ForestTalents

var _content: Dictionary = AreaList.content(AREA).workers
var _rules: ForestRules
## For each: {at, way, faces_right, tree, side, hit_in, takes, struck_for, count: swings it takes at once}.
var _states: Dictionary[Worker, Dictionary] = {}
var _luck := RandomNumberGenerator.new()
## Half a point of experience that you still get.
var _half := 0
## Their levels when you left, for the window when you come back.
var _levels: Dictionary[Worker, int] = {}
## What you know already: {worker: why}.
var _seen: Dictionary[Worker, String] = {}


func _init(rules: ForestRules) -> void:
	_rules = rules
	talents = ForestTalents.new(rules)
	if rules.crew:
		rules.crew.moved.connect(_on_moved)


## Who works somewhere else now leaves their tree to the others.
func _on_moved() -> void:
	var here := crew()
	for who: Worker in _states.keys():
		if who not in here:
			_states.erase(who)


func crew() -> Array[Worker]:
	var none: Array[Worker] = []
	return none if _rules.crew == null else _rules.crew.working_in(AREA)


## {at: where they are, faces_right, tree, is_walking, share: how far the swing is, struck_for: seconds since the last one}
func shown(who: Worker) -> Dictionary:
	var state := _state(who)
	return {"at": state.at, "faces_right": state.faces_right, "tree": state.tree, "is_walking": not state.way.is_empty(),
		"share": 1.0 - state.hit_in / state.takes if state.tree != NONE and state.way.is_empty() else 0.0, "struck_for": state.struck_for}


## Lets time pass for the picture only.
func pass_time(delta: float) -> void:
	for who: Worker in _states:
		_states[who].struck_for += delta


# What you tell them.

## {clearing, tree, limit}. A limit of 0 is no limit.
static func order(who: Worker) -> Dictionary:
	if who.order.is_empty():
		who.order = {"clearing": "camp", "tree": "oak", "limit": int(AreaList.content(AREA).workers.limits[0])}
	return who.order


## Changes one part of it. The kind of tree changes along when it doesn't grow there.
func tell(who: Worker, part: String, value: Variant) -> void:
	order(who)[part] = value
	if part == "clearing" and who.order.tree not in _rules.kinds_in(value):
		who.order.tree = _rules.kinds_in(value)[0]
	if _states.has(who) and part != "limit":
		_leave_tree(_states[who])


## Why they do nothing or are slow, or "".
func trouble(who: Worker) -> String:
	if who.wears.axe == "":
		return NO_AXE
	if _is_full(who) and (not _states.has(who) or _states[who].tree == NONE):
		return LIMIT
	return WORN if who.is_axe_worn() else ""


func trouble_text(who: Worker) -> String:
	match trouble(who):
		NO_AXE:
			return "Needs an axe"
		LIMIT:
			return "Stopped: you have %d %ss" % [order(who).limit, Content.item_name(_log(who)).to_lower()]
		WORN:
			return "The axe is worn: half speed"
	return ""


## Something you didn't see yet.
func has_news() -> bool:
	return crew().any(func(who: Worker) -> bool: return trouble(who) != "" and _seen.get(who, "") != trouble(who))


func mark_seen() -> void:
	_seen.clear()
	for who: Worker in crew():
		_seen[who] = trouble(who)


# What they do.

func begin() -> void:
	for who: Worker in crew():
		if not has_tree(who) and who.wears.axe != "" and not _is_full(who):
			_go_next(who)


func has_tree(who: Worker) -> bool:
	return _states.has(who) and _states[who].tree != NONE


func seconds_to_next() -> float:
	var next := INF
	for who: Worker in crew():
		if has_tree(who):
			var state := _states[who]
			next = minf(next, 0.0 if not _rules.is_standing(state.tree) else maxf(0.0, _left_to_walk(state) / _speed(who) if state.way else state.hit_in))
	return next


func run(seconds: float) -> void:
	talents.run(seconds)
	for who: Worker in crew():
		if not has_tree(who):
			continue
		var state := _states[who]
		if not _rules.is_standing(state.tree):
			_leave_tree(state)
			continue
		who.use_axe(seconds)
		if not state.way.is_empty():
			_walk(state, _speed(who) * seconds)
			if state.way.is_empty():
				_start(who, state)
			continue
		state.hit_in -= seconds
		if state.hit_in <= Clock.SAME_MOMENT:
			_hit(who, state)


## A tree fell. Everyone who was at it learns from it, and whoever did it gets the logs.
func share_felled(tree: int, by: Worker, logs: int) -> void:
	for who: Worker in crew():
		if who != by and not (has_tree(who) and _states[who].tree == tree and _states[who].way.is_empty()):
			continue
		var level := who.level()
		who.learn(int(_rules.tree_data(tree).worker_experience))
		if who == by:
			who.trees += 1
			who.logs += logs
			if who.finds_gem("gem_every_trees", who.trees):
				_rules.earn(ForestTalents.GEM, 1)
		if who.level() > level and not is_away:
			_rules.crew.leveled.emit(who)


## Half of the experience, without losing the odd points.
func half(experience: int) -> int:
	_half += experience
	var yours := _half / 2
	_half %= 2
	return yours


## The logs from a tree this one cut down.
func logs_from(who: Worker, logs: int) -> int:
	return logs * 2 if _luck.randf() < who.strength("extra_ore", 0.0) else logs


## Someone stands or comes on this side of the tree.
func is_taken(tree: int, side: int) -> bool:
	return crew().any(func(who: Worker) -> bool: return has_tree(who) and _states[who].tree == tree and _states[who].side == side)


# While you are away.

func start_counting() -> void:
	is_away = true
	_levels.clear()
	for who: Worker in crew():
		_levels[who] = who.level()
		if has_tree(who):
			_leave_tree(_states[who])


## {crew: [{number: in your crew, was: their level before, trouble: what to know, or ""}]}, or {}.
func stop_counting() -> Dictionary:
	is_away = false
	# On a place where they can really stand.
	for who: Worker in _states:
		var way: PackedVector2Array = _rules.paths().way(_states[who].at, _states[who].at)
		_states[who].at = way[-1] if not way.is_empty() else _rules.start()
	var told: Array = []
	for who: Worker in crew():
		if _states.has(who):
			_leave_tree(_states[who])
		told.append({"number": _rules.crew.workers.find(who), "was": _levels.get(who, who.level()), "trouble": trouble_text(who)})
	return {} if told.is_empty() else {"crew": told}


## Seconds between two swings.
func hit_seconds(who: Worker) -> float:
	return float(_content.hit_seconds) / who.speed() / _pace(who)


## How hard one swing is. A plain one of yours with an axe that isn't sharp is 1.
func damage(who: Worker) -> float:
	return float(_content.damage) * who.own_damage() * who.gear_times("chop") * who.strength("tree_damage")


func _pace(who: Worker) -> float:
	var pace := WORN_SPEED if who.is_axe_worn() else 1.0
	if is_away:
		var chosen := who.talents.filter(func(talent: String) -> bool: return talent != "").size()
		pace *= float(_content.away_pace) * (1.0 + chosen * float(_content.away_talent)) * who.gear_times("night")
	return pace


func _speed(who: Worker) -> float:
	return float(_content.walk_speed) * (float(_content.away_pace) if is_away else _rules.pace_at(_states[who].at))


func _log(who: Worker) -> String:
	return AreaList.content(AREA).trees[order(who).tree].log


func _is_full(who: Worker) -> bool:
	return int(order(who).limit) > 0 and _rules.bag.amount(_log(who)) >= int(order(who).limit)


## Someone new starts in the middle of their clearing.
func _state(who: Worker) -> Dictionary:
	if not _states.has(who):
		var middle: Array = _rules.clearing(order(who).clearing).middle
		var at: PackedVector2Array = _rules.paths().way(Vector2(middle[0], middle[1]), Vector2(middle[0], middle[1]))
		_states[who] = {"at": at[-1] if not at.is_empty() else _rules.start(), "way": [], "faces_right": true, "tree": NONE, "side": 1,
			"hit_in": 0.0, "takes": 1.0, "struck_for": 9.0, "count": 1}
	return _states[who]


func _leave_tree(state: Dictionary) -> void:
	state.tree = NONE
	state.way = []


## The nearest tree of the right kind where nobody is. Without one they wait until something has grown.
func _go_next(who: Worker) -> void:
	var state := _state(who)
	var best := NONE
	var taken: Dictionary[int, bool] = {_rules.your_tree: true}
	for other: Worker in _states:
		taken[_states[other].tree] = true
	for tree: int in _rules.trees_in(order(who).clearing):
		if _rules.trees[tree].kind == order(who).tree and _rules.is_standing(tree) and not taken.has(tree) \
				and (best == NONE or state.at.distance_to(_rules.trees[tree].foot) < state.at.distance_to(_rules.trees[best].foot)):
			best = tree
	if best == NONE:
		return
	# While you are away nobody sees the way, and there is a lot of walking to work out.
	var found: Dictionary = {"way": [_rules.trees[best].foot + Vector2(ForestRules.BESIDE, ForestRules.IN_FRONT)], "side": 1} if is_away \
		else _rules.way_to_tree(state.at, best)
	if found.is_empty():
		return
	state.tree = best
	state.side = found.side
	state.way = Array(found.way)
	talents.start_tree(who)
	if state.way.is_empty():
		_start(who, state)


func _start(who: Worker, state: Dictionary) -> void:
	state.faces_right = _rules.trees[state.tree].foot.x > state.at.x
	_lift(who, state)


## The axe goes up again.
func _lift(who: Worker, state: Dictionary) -> void:
	state.takes = hit_seconds(who) if is_away else talents.wait(who, hit_seconds(who), state.tree)
	state.count = ceili(_rules.trees[state.tree].health / damage(who) - 0.001) if is_away else 1
	state.takes *= maxi(1, state.count)
	state.hit_in = state.takes


func _hit(who: Worker, state: Dictionary) -> void:
	state.struck_for = 0.0
	if is_away:
		_rules.strike(state.tree, damage(who) * state.count, who, state.at)
	else:
		talents.hit(who, state.tree, state.at)
	if _rules.is_standing(state.tree):
		_lift(who, state)
	else:
		_leave_tree(state)


func _left_to_walk(state: Dictionary) -> float:
	var total := 0.0
	var here: Vector2 = state.at
	for place: Vector2 in state.way:
		total += here.distance_to(place)
		here = place
	return total


func _walk(state: Dictionary, far: float) -> void:
	far += 0.001
	while far > 0.0 and not state.way.is_empty():
		var next: Vector2 = state.way[0]
		if absf(next.x - state.at.x) > 0.05:
			state.faces_right = next.x > state.at.x
		var left: float = state.at.distance_to(next)
		state.at = state.at.move_toward(next, far)
		far -= left
		if state.at.is_equal_approx(next):
			state.way.pop_front()
