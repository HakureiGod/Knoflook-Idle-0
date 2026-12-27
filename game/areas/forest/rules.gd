class_name ForestRules
extends AreaRules
## The Forest: trees you chop for logs. A tree leaves a stump, a young tree grows from it, and then it is big again.

## what: {tree, damage, is_big, is_beside: it only stood next to the tree you hit}
signal hit(what: Dictionary)
## The logs are in your bag at once.
signal felled(tree: int, logs: int)
signal grown(tree: int)

enum Stage { BIG, STUMP, YOUNG }

const SKILL := "woodcutting"

var map: GroundMap
var axe := ForestAxe.new()
## {kind, foot: where it stands, in metres, stage, health, grows_in}
var trees: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("forest")


func set_up() -> void:
	map = GroundMap.new(_content.clearing)
	for row: int in map.rows:
		for column: int in map.columns:
			if map.thing_at(column, row) == GroundMap.CHOPPED:
				trees.append({"kind": "oak", "foot": Vector2(column + 0.5, row + 0.6), "stage": Stage.BIG,
					"health": float(_content.trees.oak.health), "grows_in": 0.0})


func status() -> String:
	return "Woodcutting level %d" % skills.level(SKILL)


func tree_data(tree: int) -> Dictionary:
	return _content.trees[trees[tree].kind]


func is_standing(tree: int) -> bool:
	return trees[tree].stage == Stage.BIG


## How much of the tree is left, 0 to 1.
func health_share(tree: int) -> float:
	return clampf(trees[tree].health / float(tree_data(tree).health), 0.0, 1.0)


## One swing at a tree. times: how much harder than a plain one. A big one also hits the trees beside it.
func chop(tree: int, times: float, is_big := false) -> void:
	_damage(tree, axe.power() * times, is_big, false)
	if is_big:
		for other: int in trees.size():
			if other != tree and trees[other].foot.distance_to(trees[tree].foot) <= float(_content.swing.beside_reach):
				_damage(other, axe.power() * times * float(_content.swing.beside), true, true)


func _damage(tree: int, damage: float, is_big: bool, is_beside: bool) -> void:
	if not is_standing(tree):
		return
	trees[tree].health -= damage
	hit.emit({"tree": tree, "damage": damage, "is_big": is_big, "is_beside": is_beside})
	if trees[tree].health > 0.001:
		return
	var data := tree_data(tree)
	trees[tree].stage = Stage.STUMP
	trees[tree].grows_in = float(data.stump_for)
	earn(data.log, int(data.logs))
	felled.emit(tree, int(data.logs))
	skills.add(SKILL, book.more(Book.EXPERIENCE, int(data.experience)))


func seconds_to_next() -> float:
	var next := INF
	for tree: Dictionary in trees:
		if tree.stage != Stage.BIG:
			next = minf(next, maxf(0.0, tree.grows_in))
	return next


func run(seconds: float) -> void:
	for number: int in trees.size():
		var tree := trees[number]
		if tree.stage == Stage.BIG:
			continue
		tree.grows_in -= seconds
		if tree.grows_in > Clock.SAME_MOMENT:
			continue
		if tree.stage == Stage.STUMP:
			tree.stage = Stage.YOUNG
			tree.grows_in = float(tree_data(number).young_for)
		else:
			tree.stage = Stage.BIG
			tree.health = float(tree_data(number).health)
		grown.emit(number)


## {trees: [[stage, health, grows_in]], sharpened}
func to_data() -> Dictionary:
	return {"trees": trees.map(func(tree: Dictionary) -> Array: return [tree.stage, tree.health, tree.grows_in]),
		"sharpened": axe.sharpened}


func from_data(data: Dictionary) -> void:
	axe.sharpened = int(data.get("sharpened", 0))
	var saved: Array = data.get("trees", [])
	if saved.size() != trees.size():
		return  # another clearing than before: its trees are all big
	for number: int in trees.size():
		trees[number].stage = int(saved[number][0]) as Stage
		trees[number].health = float(saved[number][1])
		trees[number].grows_in = float(saved[number][2])
