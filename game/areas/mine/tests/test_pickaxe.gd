extends MineCase
## The parts of your pickaxe.


func test_a_sharper_pickaxe() -> void:
	var mine := _mine()
	check(not MineBench.sharpen(mine), "no gold")
	mine.bag.add(Bag.GOLD, 70)
	check(MineBench.sharpen(mine) and MineBench.sharpen(mine), "two times")
	check_equal(mine.bag.amount(Bag.GOLD), 6, "20 and 44 gold")
	check_equal(mine.power(), 3, "damage")
	check(mine.dig(Vector2i(2, 0)).broke, "dirt breaks at once")


func test_making_parts() -> void:
	var mine := _mine()
	check(not MineBench.make_part(mine, "hammer"), "nothing to make it from")
	mine.bag.add("stone", 8)
	mine.bag.add("copper_ore", 5)
	mine.bag.add(Bag.GOLD, 40)
	check(MineBench.make_part(mine, "hammer"), "made")
	check_equal(mine.bag.amount("copper_ore"), 1, "it cost 4 copper")
	check(not MineBench.can_make(mine, "hammer"), "only once")
	check_equal(mine.pickaxe.worn("head"), "hammer", "it is on")
	mine.pickaxe.wear("head", "")
	mine.pickaxe.wear("head", "chisel")
	check_equal(mine.pickaxe.worn("head"), "", "you can't wear what you don't have")
	mine.pickaxe.wear("head", "hammer")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.pickaxe.worn("head"), "hammer", "saved")
	loaded.from_data({"digger": [2, -1], "room": 0, "seed": 4, "sharpened": 3, "rows": {}})
	check_equal(loaded.power(), 4, "a save from before there were parts")


func test_hammer_and_chisel() -> void:
	var mine := _with_parts(["hammer"], 3)  # 4 damage, 2 around it
	mine.dig(Vector2i(2, 0))
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(3, 0), Vector2i(2, 1)]:
		check_equal(mine.ground.hits_left(cell), 1, "around it: %s" % cell)
	check_equal(mine.ground.hits_left(Vector2i(4, 0)), 3, "not further")
	mine = _with_parts(["chisel"], 3)
	mine.dig(Vector2i(2, 0))
	for row: int in range(1, 5):
		check_equal(mine.ground.hits_left(Vector2i(2, row)), 1, "under it, row %d" % row)
	check_equal(mine.ground.hits_left(Vector2i(2, 5)), 3, "not further down")
	check(mine.ground.is_solid(Vector2i(2, 10)), "the stone floor holds")
	check_equal(mine.ground.hits_left(Vector2i(1, 0)), 3, "not beside it")


func test_handles() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check(mine.stand_for(Vector2i(3, 2)) != mine.digger, "too high for the old handle")
	mine.pickaxe.make("long")
	check_equal(mine.stand_for(Vector2i(3, 2)), mine.digger, "the long one reaches it from the ground")
	check(mine.stand_for(Vector2i(3, 1)) != mine.digger, "but not 3 up")
	var steady := mine.hold_seconds()
	mine.pickaxe.make("light")
	check(is_equal_approx(mine.hold_seconds() * 1.35, steady), "the light one is faster")
	check_equal(mine.pickaxe.reach(), 1, "and shorter")


func test_gems() -> void:
	var mine := _mine(5)
	mine.pickaxe.make("amethyst")
	_break(mine, Vector2i(2, 0))
	check(mine.sight.lit().is_empty(), "dirt lights nothing up")
	mine.dig(Vector2i(2, 1))
	var lit := mine.sight.lit()
	check(lit.size() >= 2 and lit.values().all(func(ore: String) -> bool: return ore == "copper_ore"), "the vein")
	mine = _with_parts(["topaz"], 0)
	var bolts := 0
	for number: int in 400:
		var hits := mine.pickaxe.extra_hits(mine.ground, Vector2i(2, 0), mine._luck)
		check(hits.size() in [0, 3], "3 blocks at once")
		bolts += 1 if hits.size() == 3 else 0
	check(bolts > 35 and bolts < 90, "about 15 in 100, got %d in 400" % bolts)


## The test of this step in the plan: two builds make you dig differently.
func test_builds_differ() -> void:
	var seconds: Dictionary = {}
	for build: Array in [[], ["hammer"], ["chisel"], ["light"], ["topaz"], ["hammer", "light", "topaz"], ["chisel", "light", "topaz"]]:
		var mine := _with_parts(build, 1)
		var before := _hits_done
		for room: int in 12:
			check(_clear_room(mine), "%s clears a room" % [build])
			mine.run(1.0)
		seconds[build] = (_hits_done - before) / 12.0 * mine.hold_seconds()
		print("  %-32s %.1f s per room" % [build, seconds[build]])
		var share: float = seconds[build] / seconds[[]]
		check(build.is_empty() or (share < 0.95 and share > 0.25), "%s helps, but not too much" % [build])


func test_the_chisel_starts_at_the_top() -> void:
	for parts: Array in [[], ["chisel"]]:
		var mine := _with_parts(parts, 0)
		_shaft(mine, 10)
		var next := mine.go_on(MineRules.NOWHERE)
		check_equal(next.y, 9 if parts.is_empty() else 0, "with %s" % [parts])
