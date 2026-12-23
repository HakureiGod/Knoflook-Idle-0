extends TestCase
## The rules of digging, and the pictures that belong to them.


func test_a_block_takes_three_hits() -> void:
	var mine := _mine()
	var block := Vector2i(2, 0)
	check_equal(mine.stage(block), 0, "whole")
	check(not mine.dig(block).broke, "1 hit")
	check(not mine.dig(block).broke, "2 hits")
	check(mine.dig(block).broke, "3 hits")
	check(mine.is_open_cell(block), "it is gone")
	check(mine.dig(block).is_empty(), "nothing left to dig")


func test_you_fall_into_the_hole() -> void:
	var mine := _mine()
	_break(mine, Vector2i(2, 0))
	check_equal(mine.digger, Vector2i(2, 0), "one down")
	check_equal(mine.status(), "1 m", "depth")


func test_only_blocks_you_can_reach() -> void:
	var mine := _mine()
	check(not mine.can_dig(Vector2i(2, 1)), "buried")
	check(not mine.can_dig(Vector2i(6, 0)), "the rock at the side")
	check(not mine.can_dig(Vector2i(2, -1)), "air")
	_break(mine, Vector2i(2, 0))
	_break(mine, Vector2i(2, 1))
	check(mine.can_dig(Vector2i(3, 1)), "sideways")
	_break(mine, Vector2i(3, 1))
	check(mine.can_dig(Vector2i(3, 0)), "from below")


func test_touching_nearby_helps() -> void:
	var mine := _mine()
	check_equal(mine.meant_by(Vector2i(2, -1)), Vector2i(2, 0), "touching yourself digs down")
	check_equal(mine.meant_by(Vector2i(4, 1)), Vector2i(4, 0), "a buried block means the one above it")
	check_equal(mine.meant_by(Vector2i(4, 30)), MineRules.NOWHERE, "far away is nothing")


func test_deeper_is_tougher_and_gives_more() -> void:
	var mine := _mine()
	check_equal(mine.ground.toughness(0), 3, "at the top")
	check(mine.ground.toughness(99) > mine.ground.toughness(0), "at 100 m")
	mine.jump_down(99)
	var before := mine.skills.experience("mining")
	_break(mine, mine.digger + Vector2i.DOWN)
	check(mine.skills.experience("mining") - before > 1, "more experience")


func test_you_can_climb_back_and_drop_again() -> void:
	var mine := _mine()
	mine.jump_down(10)
	check(mine.path(mine.digger, Vector2i(2, 0)).size() == 9, "the way up")
	_break(mine, Vector2i(3, 2))
	check_equal(mine.digger, Vector2i(2, 2), "hanging beside it")
	mine.run(5.0)
	check_equal(mine.digger, Vector2i(2, 9), "back on the ground")


func test_dirt_without_support_falls() -> void:
	var mine := _mine()
	mine.jump_down(6)
	var falls: Array[Dictionary] = []
	mine.fell.connect(func(fall: Dictionary) -> void: falls.append(fall))
	_break(mine, Vector2i(3, 5))
	check(mine.is_loose(3), "it trembles first")
	check(mine.ground.is_open(Vector2i(3, 5)), "and doesn't fall yet")
	mine.run(1.0)
	check_equal(falls.size(), 1, "one fall")
	check_equal(falls[0].rows, [5, 4, 3, 2, 1] as Array[int], "the whole column, the lowest first")
	check(mine.ground.is_open(Vector2i(3, 0)), "the top is open now")
	check_equal(mine.ground.hits_left(Vector2i(3, 5)), 2, "one hit is done")
	check_equal(mine.ground.origin(Vector2i(3, 5)), Vector2i(3, 4), "it remembers where it was")
	check_equal(mine.digger, Vector2i(2, 5), "you were beside it")


func test_you_hop_aside() -> void:
	var mine := _mine()
	mine.jump_down(6)
	_break(mine, Vector2i(3, 5))
	mine.move_to(Vector2i(3, 5))
	mine.run(1.0)
	check_equal(mine.digger, Vector2i(2, 5), "back in the shaft")
	check(mine.ground.is_solid(Vector2i(3, 5)), "the dirt is where you were")


func test_it_bursts_when_you_cannot_get_away() -> void:
	var mine := _mine()
	# A closed place: you at (3, 5), dirt on both sides, and the shaft filled up.
	mine.jump_down(6)
	_break(mine, Vector2i(3, 5))
	mine.run(1.0)
	mine.digger = Vector2i(2, 5)
	for row: int in 6:
		mine.ground._rows[row][2] = 3 if row < 4 else 0
	var before := mine.broken
	mine._find_loose()
	mine.run(1.0)
	check_equal(mine.broken, before + 1, "one block broke on your head")
	check_equal(mine.digger, Vector2i(2, 5), "you are fine")
	check(mine.ground.is_open(mine.digger), "and not inside the dirt")
	check(mine.ground.is_solid(Vector2i(2, 4)), "you hold up the rest")
	check(not mine.is_loose(2), "it is still")


func test_fallen_dirt_in_the_way() -> void:
	var mine := _mine()
	mine.jump_down(6)
	for row: int in 6:
		mine.ground._rows[row][2] = 3 if row in [2, 3, 4] else 0
	check(mine.meant_by(Vector2i(4, 0)) in [Vector2i(2, 4), Vector2i(3, 5)], "you dig from where you are")


func test_a_long_random_dig_never_gets_stuck() -> void:
	var mine := _mine()
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var wrong := 0
	for hit: int in 3000:
		var touched := Vector2i(luck.randi_range(0, 5), mine.digger.y + luck.randi_range(-3, 2))
		var block := mine.meant_by(touched)
		if block != MineRules.NOWHERE:
			mine.dig(block)
		mine.run(0.2)
		if not mine.is_open_cell(mine.digger):
			wrong += 1
	check_equal(wrong, 0, "you are never inside dirt")
	mine.run(1.0)
	for step: int in 50:
		mine.run(1.0)
	for column: int in MineRules.COLUMNS:
		check_equal(mine.hanging(column), MineGround.NONE, "nothing hangs in column %d" % column)


func test_saves() -> void:
	var mine := _mine()
	mine.jump_down(5)
	mine.dig(mine.digger + Vector2i.DOWN)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.digger, mine.digger, "where you are")
	check_equal(loaded.ground.hits_left(Vector2i(2, 5)), 2, "a half-dug block")
	check_equal(loaded.ground.deepest, 4, "deepest")
	_break(mine, Vector2i(3, 4))
	mine.run(1.0)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.ground.origin(Vector2i(3, 4)), Vector2i(3, 3), "what fell")
	loaded.from_data({"digger": [2, 0], "deepest": 0, "rows": {"0": [3, 3, 0, 3, 3, 3]}})
	check_equal(loaded.status(), "1 m", "a save from before blocks could fall")


func test_every_picture_exists() -> void:
	var mine := _mine()
	var wall := MineWall.new(mine)
	var luck := RandomNumberGenerator.new()
	luck.seed = 2
	for hit: int in 600:
		var block := mine.meant_by(Vector2i(luck.randi_range(0, 5), mine.digger.y + luck.randi_range(-1, 2)))
		if block != MineRules.NOWHERE:
			mine.dig(block)
			mine.run(0.2)
	check(mine.ground.deepest > 10, "600 hits go down, got %d" % mine.ground.deepest)
	for row: int in range(-1, mine.ground.deepest + 10):
		for column: int in MineRules.COLUMNS:
			var picture := wall.picture_at(Vector2i(column, row))
			check(picture.is_empty() or Art.picture(picture) != null, "%s is missing" % picture)
			check(wall.cracks_at(Vector2i(column, row)) <= MineCracks.LINES.size(), "cracks exist")
	wall.free()


func _break(mine: MineRules, block: Vector2i) -> void:
	while mine.can_dig(block):
		mine.dig(block)


func _mine() -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	return game.area("mine")
