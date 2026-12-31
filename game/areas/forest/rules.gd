class_name ForestRules
extends AreaRules
## The Forest: trees you chop for logs. A tree leaves a stump, a young tree grows from it, and then it is big again.
## Between the clearings a fallen tree lies over the path. That one you chop only once, and then the path is open.

## what: {tree, damage, is_big, is_beside: it only stood next to the tree you hit, by: a Worker, or null for you, from: where
## they stand}
signal hit(what: Dictionary)
## The logs are in your bag at once.
signal felled(tree: int, logs: int)
signal grown(tree: int)
## You chopped the way free to the next clearing.
signal path_opened(tree: int)
## A building on your camp is ready.
signal built(id: String)

enum Stage { BIG, STUMP, YOUNG, GONE }

const SKILL := "woodcutting"
const FALLEN := "fallen_oak"
const BESIDE := 1.15  # metres from the middle of the tree
const IN_FRONT := 0.12
## Where you stand for a fallen tree over the path: in front of it.
const BEFORE_FALLEN := Vector2(0.7, 1.3)
## How much of the path a fallen tree closes, in metres.
const FALLEN_SIZE := Vector2(6.0, 1.0)
## Rather walk this much further than stand where somebody is.
const TAKEN := 100.0

var map: GroundMap
var axe := ForestAxe.new()
var day := ForestDay.new()
var plants: ForestPlants
var animals: ForestAnimals
var golden: ForestGolden
var ruins: ForestRuins
var shrine: ForestShrine
var merchant: ForestMerchant
var helpers: ForestHelpers
## The tree you chop or walk to, or -1.
var your_tree := -1
## Where you stood the last time, in metres.
var you_at: Vector2
## {id, kind, foot: where it stands, in metres, stage, health, most: its health when it is whole, grows_in,
## level: the Woodcutting it needs}
var trees: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("forest")
var _paths: ForestPaths
var _away_for := 0.0
var _trees_in: Dictionary[String, Array] = {}


func set_up() -> void:
	map = GroundMap.new(_content.clearing)
	for row: int in map.rows:
		for column: int in map.columns:
			var letter := map.thing_at(column, row)
			if letter in GroundMap.CHOPPED:
				var kind: String = _content.letters[letter]
				_add("%d,%d" % [column, row], kind, Vector2(column + 0.5, row + 0.6), float(_content.trees[kind].health), 1)
	for path: Dictionary in _content.closed_paths:
		_add(path.id, FALLEN, Vector2(path.at[0], path.at[1]), float(path.health), int(path.level))
	you_at = start()
	helpers = ForestHelpers.new(self)
	axe.gear = gear
	plants = ForestPlants.new(self)
	plants.fill()
	golden = ForestGolden.new(self)
	animals = ForestAnimals.new(self)
	ruins = ForestRuins.new(self)
	shrine = ForestShrine.new(self)
	merchant = ForestMerchant.new(self)
	merchant.unpack()
	day.turned.connect(func(_is_night: bool) -> void: _make_room())
	if base:
		base.built.connect(_on_built)


## Where you come into the Forest.
func start() -> Vector2:
	return Vector2(_content.clearing.start[0], _content.clearing.start[1])


func _add(id: String, kind: String, foot: Vector2, health: float, level: int) -> void:
	trees.append({"id": id, "kind": kind, "foot": foot, "stage": Stage.BIG, "health": health, "most": health, "grows_in": 0.0, "level": level})


func level_goals() -> Array[Dictionary]:
	var goals: Array[Dictionary] = []
	for path: Dictionary in _content.closed_paths:
		for place: Dictionary in _content.clearings:
			if place.get("behind", "") == path.id:
				goals.append({"skill": SKILL, "level": int(path.level), "what": "the path to %s" % place.name.to_lower()})
	return goals


func status() -> String:
	return "Woodcutting %d" % skills.level(SKILL)


## The way around everything. Made when someone needs it, as it takes a moment.
func paths() -> ForestPaths:
	if _paths == null:
		_paths = ForestPaths.new(map, start())
		for number: int in trees.size():
			if is_fallen(number):
				_paths.close(_fallen_area(number), is_standing(number))
		for area: Rect2 in built_on():
			_paths.close(area, true)
		_make_room()
	return _paths


## The merchant stands there by day only.
func _make_room() -> void:
	if _paths:
		_paths.close(ForestMerchant.area(), not day.is_night())


## Where the buildings, the campfire and the ruins stand: nobody walks there.
func built_on() -> Array[Rect2]:
	var found: Array[Rect2] = [ForestFire.area()]
	for id: String in Base.ids():
		found.append(ForestCamp.area(id))
	for id: String in ForestPlaces.ids():
		found.append(ForestPlaces.area(id))
	return found


## {way: the places to walk past, empty when you are there, side: -1 or 1}, or {} when you can't get there. The side
## where nobody stands goes first, and then the nearest one.
func way_to_tree(from: Vector2, tree: int) -> Dictionary:
	var foot: Vector2 = trees[tree].foot
	var away := BEFORE_FALLEN if is_fallen(tree) else Vector2(BESIDE, IN_FRONT)
	var best := {}
	var shortest := INF
	for side: int in [-1, 1]:
		var place := foot + Vector2(side * away.x, away.y)
		if not paths().can_stand(place):
			continue
		var way := paths().way(from, place)
		if way.is_empty() or not way[-1].is_equal_approx(place):
			continue  # something lies in between
		var far := ForestPaths.length(from, way) + (TAKEN if helpers.is_taken(tree, side) else 0.0)
		if far < shortest:
			shortest = far
			best = {"way": PackedVector2Array() if from.distance_to(place) < 0.05 else way, "side": side}
	return best


func clearings() -> Array:
	return _content.clearings


func clearing(clearing_id: String) -> Dictionary:
	for found: Dictionary in _content.clearings:
		if found.id == clearing_id:
			return found
	return _content.clearings[0]


## If you chopped the way there free.
func is_clearing_open(clearing_id: String) -> bool:
	var behind: String = clearing(clearing_id).get("behind", "")
	return behind == "" or is_path_open(behind)


func is_path_open(path_id: String) -> bool:
	return trees.any(func(tree: Dictionary) -> bool: return tree.id == path_id and tree.stage == Stage.GONE)


func trees_in(clearing_id: String) -> Array[int]:
	if not _trees_in.has(clearing_id):
		var data := clearing(clearing_id)
		var found: Array[int] = []
		for number: int in trees.size():
			if not is_fallen(number) and trees[number].foot.y >= float(data.from) and trees[number].foot.y < float(data.until):
				found.append(number)
		_trees_in[clearing_id] = found
	return _trees_in[clearing_id]


## The kinds of tree that grow there, the most special one first.
func kinds_in(clearing_id: String) -> Array[String]:
	var found: Array[String] = []
	for kind: String in _content.trees:
		if trees_in(clearing_id).any(func(tree: int) -> bool: return trees[tree].kind == kind):
			found.push_front(kind)
	return found


func tree_data(tree: int) -> Dictionary:
	return _content.trees[trees[tree].kind]


func is_standing(tree: int) -> bool:
	return trees[tree].stage == Stage.BIG


## A fallen tree over a path, which never comes back.
func is_fallen(tree: int) -> bool:
	return trees[tree].kind == FALLEN


func can_chop(tree: int) -> bool:
	return is_standing(tree) and skills.level(SKILL) >= trees[tree].level


## How much of the tree is left, 0 to 1.
func health_share(tree: int) -> float:
	return clampf(trees[tree].health / trees[tree].most, 0.0, 1.0)


## One swing at a tree. times: how much harder than a plain one. A big one also hits the trees beside it.
func chop(tree: int, times: float, is_big := false) -> void:
	var damage := axe.power() * times * (1.0 + book.percent(Book.CHOP) / 100.0)
	_damage(tree, damage, is_big, false)
	if is_big:
		for other: int in beside(tree):
			_damage(other, damage * float(_content.swing.beside), true, true)
		helpers.talents.cheer()


## A swing of a Worker.
func strike(tree: int, damage: float, by: Worker, from: Vector2) -> void:
	_damage(tree, damage, false, false, by, from)


## The trees that stand close to this one, the nearest first.
func beside(tree: int) -> Array[int]:
	var foot: Vector2 = trees[tree].foot
	var found: Array[int] = []
	for other: int in trees.size():
		if other != tree and is_standing(other) and not is_fallen(other) and trees[other].foot.distance_to(foot) <= float(_content.swing.beside_reach):
			found.append(other)
	found.sort_custom(func(one: int, two: int) -> bool: return trees[one].foot.distance_to(foot) < trees[two].foot.distance_to(foot))
	return found


## A stump becomes a young tree at once.
func grow_now(tree: int) -> void:
	if trees[tree].stage == Stage.STUMP:
		trees[tree].grows_in = 0.0


## Someone at home can come and work for you.
func can_ask() -> bool:
	return base.level(Base.BARRACKS) > 0 and crew.workers.size() < base.rooms() and not crew.at_home.is_empty()


## They join you, and start here in the Forest.
func ask(number: int) -> bool:
	if not can_ask():
		return false
	crew.call_back(number, ForestHelpers.AREA)
	return true


## How many logs a Worker can go on to. 0 is without an end.
func log_limits() -> Array[int]:
	var found: Array[int] = []
	found.assign(_content.workers.limits)
	found.erase(0)
	return found + base.log_limits() + ([0] as Array[int])


func _on_built(id: String) -> void:
	built.emit(id)


func _fallen_area(tree: int) -> Rect2:
	return Rect2(trees[tree].foot - FALLEN_SIZE / 2.0, FALLEN_SIZE)


func _damage(tree: int, damage: float, is_big: bool, is_beside: bool, by: Worker = null, from := you_at) -> void:
	if not can_chop(tree):
		return
	trees[tree].health -= damage
	hit.emit({"tree": tree, "damage": damage, "is_big": is_big, "is_beside": is_beside, "by": by, "from": from})
	if trees[tree].health > 0.001:
		return
	var data := tree_data(tree)
	trees[tree].stage = Stage.GONE if is_fallen(tree) else Stage.STUMP
	trees[tree].grows_in = INF if is_fallen(tree) else float(data.stump_for)
	var logs := int(data.logs) + (0 if is_fallen(tree) else axe.extra_logs()) if by == null else helpers.logs_from(by, int(data.logs))
	earn(data.log, logs)
	helpers.share_felled(tree, by, logs)
	felled.emit(tree, logs)
	if tickets:
		tickets.worked()
	if is_fallen(tree):
		paths().close(_fallen_area(tree), false)
		path_opened.emit(tree)
	var experience := book.more(Book.EXPERIENCE, int(data.experience))
	skills.add(SKILL, experience if by == null or your_tree == tree else helpers.half(experience))


func begin() -> void:
	helpers.begin()


func start_counting(seconds := 0.0) -> void:
	super(seconds)
	_away_for = seconds
	your_tree = -1
	helpers.start_counting()


func stop_counting() -> Dictionary:
	plants.bring(helpers.crew().size(), _away_for)
	return helpers.stop_counting()


func seconds_to_next() -> float:
	var next := minf(helpers.seconds_to_next(), base.seconds_to_next())
	next = minf(next, minf(day.seconds_to_turn(), plants.seconds_to_next()))
	for tree: Dictionary in trees:
		if tree.stage in [Stage.STUMP, Stage.YOUNG]:
			next = minf(next, maxf(0.0, tree.grows_in))
	return next


func run(seconds: float) -> void:
	base.run(seconds)
	helpers.run(seconds)
	plants.run(seconds)
	day.run(seconds)
	ruins.run(seconds)
	golden.run(seconds)
	for number: int in trees.size():
		var tree := trees[number]
		if tree.stage in [Stage.BIG, Stage.GONE]:
			continue
		tree.grows_in -= seconds
		if tree.grows_in > Clock.SAME_MOMENT:
			continue
		if tree.stage == Stage.STUMP:
			tree.stage = Stage.YOUNG
			tree.grows_in = float(tree_data(number).young_for)
		else:
			tree.stage = Stage.BIG
			tree.health = tree.most
		grown.emit(number)


## {trees: {id: [stage, health, grows_in]} of the ones that are not whole, sharpened, you, day: seconds since the morning,
## plants, ruins, shrine, golden: the golden deer, merchant}
func to_data() -> Dictionary:
	var changed := {}
	for tree: Dictionary in trees:
		if tree.stage == Stage.GONE:
			changed[tree.id] = [tree.stage, 0.0, 0.0]
		elif tree.stage != Stage.BIG or tree.health < tree.most:
			changed[tree.id] = [tree.stage, tree.health, tree.grows_in]
	return {"trees": changed, "sharpened": axe.sharpened, "you": [you_at.x, you_at.y],
		"day": day.time, "plants": plants.to_data(),
		"ruins": ruins.to_data(), "shrine": shrine.to_data(), "golden": golden.to_data(),
		"merchant": merchant.to_data()}


func from_data(data: Dictionary) -> void:
	axe.check()
	axe.sharpened = int(data.get("sharpened", 0))
	_paths = null
	var you: Array = data.get("you", [])
	if you.size() == 2:
		you_at = Vector2(you[0], you[1])
	# In 0.3.0 this was a list, for the one clearing there was. Its trees are all whole now.
	var saved: Dictionary = data.trees if data.get("trees") is Dictionary else {}
	for tree: Dictionary in trees:
		if saved.has(tree.id):
			tree.stage = int(saved[tree.id][0]) as Stage
			tree.health = float(saved[tree.id][1])
			tree.grows_in = INF if tree.stage == Stage.GONE else float(saved[tree.id][2])
	day.time = clampf(float(data.get("day", 0.0)), 0.0, day.length() - 1.0)
	plants.from_data(data.get("plants"))
	ruins.from_data(data.get("ruins", {}))
	shrine.from_data(data.get("shrine", {}))
	golden.from_data(data.get("golden", {}))
	merchant.from_data(data.get("merchant", {}))
