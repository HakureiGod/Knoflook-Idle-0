class_name MineCaveGames
extends RefCounted
## The two side caves of The Caverns where you do something else than dig: a pool where things come up, and a nest of
## slimes in front of a chest. This only makes them and keeps count. See MineCaveGamesShow.


## catches: what comes up, one after the other: {item, count}, or {find}. find: for your book, or "".
static func make_pool(at: Vector2i, luck: RandomNumberGenerator, row: int, find: String) -> Dictionary:
	var pool: Dictionary = AreaList.content("mine").caves.pool
	var catches: Array[Dictionary] = []
	if find != "":
		catches.append({"find": find})
	if luck.randf() < float(pool.gem_chance):
		catches.append({"item": MineOres.pick(luck, MineOres.GEMS, row), "count": 1})
	while catches.size() < int(pool.tries):
		if catches.size() % 2 == 0:
			catches.append({"item": Bag.GOLD, "count": int(pool.gold) + row / int(pool.gold_rows)})
		else:
			catches.append({"item": MineOres.pick(luck, MineOres.PLAIN, row), "count": int(pool.ores)})
	var mixed: Array[Dictionary] = []
	while not catches.is_empty():
		mixed.append(catches.pop_at(luck.randi_range(0, catches.size() - 1)))
	return {"kind": MineCaves.POOL, "at": at, "catches": mixed}


## slimes: the taps each still takes.
static func make_nest(at: Vector2i) -> Dictionary:
	var nest: Dictionary = AreaList.content("mine").caves.nest
	var slimes: Array[int] = []
	for number: int in int(nest.slimes):
		slimes.append(int(nest.taps))
	return {"kind": MineCaves.NEST, "at": at, "slimes": slimes}


## Takes what comes up from the pool, or taps this slime. When all is done, its spot goes away. Returns {kind, at, done,
## full: the set of your book it finished, catch: what came up}.
static func play(rules: MineRules, spot: Dictionary, slime: int, spots: Array) -> Dictionary:
	var result := {"kind": spot.kind, "at": spot.at, "full": "", "catch": {}}
	if spot.kind == MineCaves.POOL:
		result.catch = spot.catches.pop_front()
		if result.catch.has("find"):
			result.full = rules.book.add(result.catch.find)
		else:
			rules.earn(result.catch.item, result.catch.count)
		result.done = spot.catches.is_empty()
	else:
		var left := range(spot.slimes.size()).filter(func(number: int) -> bool: return spot.slimes[number] > 0)
		if spot.slimes[slime] <= 0:
			slime = left[0]
		spot.slimes[slime] -= 1
		result.done = spot.slimes.max() == 0
	if result.done:
		spots.erase(spot)
	return result


## You were too late, so this one stays in the water.
static func miss(rules: MineRules) -> void:
	var spot := rules.caves.next()
	spot.catches.pop_front()
	if spot.catches.is_empty():
		rules.caves.drop_next()


## Numbers from a save file are not whole.
static func repair(spot: Dictionary) -> void:
	if spot.has("slimes"):
		spot.slimes = spot.slimes.map(func(taps: float) -> int: return int(taps))
	for one: Dictionary in spot.get("catches", []):
		if one.has("count"):
			one.count = int(one.count)
