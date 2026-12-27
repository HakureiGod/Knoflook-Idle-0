class_name ForestRules
extends AreaRules
## The Forest: trees you chop for logs. A tree leaves a stump, a young tree grows from it, and then it is big again.
## Between the clearings a fallen tree lies over the path. That one you chop only once, and then the path is open.

## what: {tree, damage, is_big, is_beside: it only stood next to the tree you hit}
signal hit(what: Dictionary)
## The logs are in your bag at once.
signal felled(tree: int, logs: int)
signal grown(tree: int)
## You chopped the way free to the next clearing.
signal path_opened(tree: int)

enum Stage { BIG, STUMP, YOUNG, GONE }

const SKILL := "woodcutting"
const FALLEN := "fallen_oak"

var map: GroundMap
var axe := ForestAxe.new()
## Where you stood the last time, in metres.
var you_at: Vector2
## {id, kind, foot: where it stands, in metres, stage, health, most: its health when it is whole, grows_in,
## level: the Woodcutting it needs}
var trees: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("forest")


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


## Where you come into the Forest.
func start() -> Vector2:
	return Vector2(_content.clearing.start[0], _content.clearing.start[1])


func _add(id: String, kind: String, foot: Vector2, health: float, level: int) -> void:
	trees.append({"id": id, "kind": kind, "foot": foot, "stage": Stage.BIG, "health": health, "most": health, "grows_in": 0.0, "level": level})


func status() -> String:
	return "Woodcutting level %d" % skills.level(SKILL)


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
	_damage(tree, axe.power() * times, is_big, false)
	if is_big:
		for other: int in trees.size():
			if other != tree and trees[other].foot.distance_to(trees[tree].foot) <= float(_content.swing.beside_reach):
				_damage(other, axe.power() * times * float(_content.swing.beside), true, true)


func _damage(tree: int, damage: float, is_big: bool, is_beside: bool) -> void:
	if not can_chop(tree):
		return
	trees[tree].health -= damage
	hit.emit({"tree": tree, "damage": damage, "is_big": is_big, "is_beside": is_beside})
	if trees[tree].health > 0.001:
		return
	var data := tree_data(tree)
	trees[tree].stage = Stage.GONE if is_fallen(tree) else Stage.STUMP
	trees[tree].grows_in = INF if is_fallen(tree) else float(data.stump_for)
	earn(data.log, int(data.logs))
	felled.emit(tree, int(data.logs))
	if is_fallen(tree):
		path_opened.emit(tree)
	skills.add(SKILL, book.more(Book.EXPERIENCE, int(data.experience)))


func seconds_to_next() -> float:
	var next := INF
	for tree: Dictionary in trees:
		if tree.stage in [Stage.STUMP, Stage.YOUNG]:
			next = minf(next, maxf(0.0, tree.grows_in))
	return next


func run(seconds: float) -> void:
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


## {trees: {id: [stage, health, grows_in]} of the ones that are not whole, sharpened, you}
func to_data() -> Dictionary:
	var changed := {}
	for tree: Dictionary in trees:
		if tree.stage == Stage.GONE:
			changed[tree.id] = [tree.stage, 0.0, 0.0]
		elif tree.stage != Stage.BIG or tree.health < tree.most:
			changed[tree.id] = [tree.stage, tree.health, tree.grows_in]
	return {"trees": changed, "sharpened": axe.sharpened, "you": [you_at.x, you_at.y]}


func from_data(data: Dictionary) -> void:
	axe.sharpened = int(data.get("sharpened", 0))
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
