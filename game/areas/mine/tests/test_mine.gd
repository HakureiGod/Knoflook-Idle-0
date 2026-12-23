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
	check_equal(mine.toughness(0), 3, "at the top")
	check(mine.toughness(99) > mine.toughness(0), "at 100 m")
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


func test_saves() -> void:
	var mine := _mine()
	mine.jump_down(5)
	mine.dig(mine.digger + Vector2i.DOWN)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.digger, mine.digger, "where you are")
	check_equal(loaded.hits_left(Vector2i(2, 5)), 2, "a half-dug block")
	check_equal(loaded.deepest, 4, "deepest")


func test_every_picture_exists() -> void:
	var mine := _mine()
	var wall := MineWall.new(mine)
	var luck := RandomNumberGenerator.new()
	luck.seed = 2
	for hit: int in 600:
		var block := mine.meant_by(Vector2i(luck.randi_range(0, 5), mine.digger.y + luck.randi_range(-1, 2)))
		if block != MineRules.NOWHERE:
			mine.dig(block)
	check(mine.deepest > 10, "600 hits go down, got %d" % mine.deepest)
	for row: int in range(-1, mine.deepest + 10):
		for column: int in MineRules.COLUMNS:
			var picture := wall.picture_at(Vector2i(column, row))
			check(picture.is_empty() or Art.picture(picture) != null, "%s is missing" % picture)
	wall.free()


func _break(mine: MineRules, block: Vector2i) -> void:
	while mine.can_dig(block):
		mine.dig(block)


func _mine() -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	return game.area("mine")
