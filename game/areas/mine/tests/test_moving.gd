extends MineCase
## How you get around in the mine, and what falling dirt does.


func test_you_can_climb_back_and_drop_again() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check(mine.path(mine.digger, Vector2i(2, 0)).size() == 4, "the way up")
	_break(mine, Vector2i(3, 2))
	check_equal(mine.digger, Vector2i(2, 4), "back on the ground after the hit")
	mine.move_to(Vector2i(2, 2))
	mine.run(5.0)
	check_equal(mine.digger, Vector2i(2, 4), "also when you don't hit")


func test_you_move_like_a_person() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	var bottom := mine.digger
	var kinds := func(to: Vector2i) -> Array:
		return MineMoves.plan(mine.digger, mine.path(mine.digger, to), mine.has_floor).map(
			func(move: Dictionary) -> int: return move.kind)
	check_equal(kinds.call(Vector2i(3, -1)), [MineMoves.Kind.LEAP], "out of the shaft in one leap")
	check_equal(kinds.call(Vector2i(2, 1)), [MineMoves.Kind.REACH], "a jump to hit a high block")
	check_equal(kinds.call(Vector2i(5, -1)), [MineMoves.Kind.LEAP, MineMoves.Kind.HOP, MineMoves.Kind.HOP], "then hops")
	mine.digger = Vector2i(1, -1)
	check_equal(kinds.call(bottom), [MineMoves.Kind.HOP, MineMoves.Kind.FALL], "over the edge and down")
	check_equal(kinds.call(Vector2i(3, -1)), [MineMoves.Kind.HOP], "one hop over the shaft")
	# Two columns gone: walk along the ground first, then leap.
	for row: int in 5:
		mine.ground.take_hits(Vector2i(3, row), 99)
	mine.digger = bottom
	check_equal(kinds.call(Vector2i(4, -1)), [MineMoves.Kind.HOP, MineMoves.Kind.LEAP], "over the ground first")
	for kind: int in MineMoves.Kind.values():
		for ends: Array in [[0.0, Vector2(80, 160)], [1.0, Vector2(112, 0)]]:
			var at := MineMoves.feet(kind, Vector2(80, 160), Vector2(112, 0), ends[0])
			check(at.distance_to(ends[1]) < 0.1, "move %d starts and ends in the right place" % kind)


func test_where_a_flick_brings_you() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check_equal(mine.place_for(Vector2i(-1, -1)), Vector2i(1, -1), "up and left")
	check_equal(mine.place_for(Vector2i(1, -1)), Vector2i(3, -1), "up and right")
	check_equal(mine.place_for(Vector2i(0, -1)), Vector2i(3, -1), "straight up, to the side with the most dirt")
	check_equal(mine.place_for(Vector2i(0, 1)), MineRules.NOWHERE, "nothing is deeper")
	mine.digger = Vector2i(3, -1)
	check_equal(mine.place_for(Vector2i(-1, 0)), Vector2i(1, -1), "over the shaft")
	check_equal(mine.place_for(Vector2i(0, 1)), Vector2i(2, 4), "down into it")
	check_equal(mine.place_for(Vector2i(0, -1)), MineRules.NOWHERE, "you are at the top")
	mine.digger = Vector2i(5, -1)
	check_equal(mine.place_for(Vector2i(1, 0)), MineRules.NOWHERE, "that is the wall")
	# With steps on the right, one flick still brings you all the way up.
	mine.digger = Vector2i(2, 4)
	for row: int in 3:
		mine.ground._touch(row)[3] = 0
	check_equal(mine.place_for(Vector2i(1, -1)), Vector2i(4, -1), "past the step")


func test_touching_high_up() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check_equal(mine.meant_by(Vector2i(3, 2)), Vector2i(3, 0), "a high block, from the top")
	check_equal(mine.meant_by(Vector2i(4, 2)), Vector2i(4, 0), "also when it is inside the dirt")
	check_equal(mine.meant_by(Vector2i(3, 4)), Vector2i(3, 4), "beside you, from here")
	check_equal(mine.place_in_air(Vector2i(4, -1)), Vector2i(4, -1), "the air over a column")
	check_equal(mine.place_in_air(Vector2i(2, 1)), Vector2i(3, -1), "the air in the shaft brings you out")
	check_equal(mine.place_in_air(Vector2i(2, 4)), MineRules.NOWHERE, "where you are is not up")
	mine.pickaxe.make("long")
	check_equal(mine.meant_by(Vector2i(3, 2)), Vector2i(3, 2), "the long handle reaches it from the ground")
	check_equal(mine.meant_by(Vector2i(3, 1)), Vector2i(3, 0), "but not this one")


func test_on_top_you_stay_on_top() -> void:
	for handle: String in ["", "long"]:
		var mine := _mine()
		if not handle.is_empty():
			mine.pickaxe.make(handle)
		# Holes on both sides of column 3, and column 1 a little lower.
		for row: int in 5:
			mine.ground._touch(row)[2] = 0
			mine.ground._touch(row)[4] = 0
		mine.ground._touch(0)[1] = 0
		for top: int in 5:
			mine.digger = Vector2i(3, top - 1)
			for row: int in range(top, 5):
				var block := mine.meant_by(Vector2i(3, row))
				check_equal(block, Vector2i(3, top), "touching row %d digs the top" % row)
				check_equal(mine.stand_for(block), mine.digger, "from where you are")
			if top > 2:
				check_equal(mine.meant_by(Vector2i(3, 5)), Vector2i(3, top), "touching the floor under it, too")
			mine.ground._touch(top)[3] = 0
		mine.digger = Vector2i(0, -1)
		check_equal(mine.meant_by(Vector2i(1, 3)), Vector2i(1, 1), "another column that is not higher, too")
	var mine := _mine()
	_shaft(mine, 3)
	check_equal(mine.place_in_air(Vector2i(2, 1)), MineRules.NOWHERE, "a tap just over your head still digs down")
	check_equal(mine.meant_by(Vector2i(2, 1)), Vector2i(2, 3), "the block under you")


func test_going_on_clears_the_room() -> void:
	for start: Vector2i in [Vector2i(2, 0), Vector2i(5, 0)]:
		var mine := _mine()
		var block := start
		var hits := 0
		while mine.ground.blocks_left() > 0 and hits < 200:
			if mine.can_dig(block):
				mine.dig(block)
				hits += 1
			else:
				block = mine.next_block(0)
			if mine.ground.blocks_left() > 0:
				mine.run(0.05)
		check_equal(mine.ground.blocks_left(), 0, "all gone")
		check(hits < 91, "without wasting hits: %d" % hits)


func test_the_finger() -> void:
	check_equal(MineFinger.way_of(Vector2(3, -40)), Vector2i(0, -1), "straight up")
	check_equal(MineFinger.way_of(Vector2(-30, -40)), Vector2i(-1, -1), "up and left")
	check_equal(MineFinger.way_of(Vector2(40, 10)), Vector2i(1, 0), "sideways")
	check_equal(MineFinger.way_of(Vector2(4, 40)), Vector2i(0, 1), "down")
	var shaky := MineFinger.new()
	shaky.read(_finger_event(Vector2(100, 200), true), 1.0)
	shaky.read(_finger_event(Vector2(105, 194)), 1.0)
	for frame: int in 5:
		shaky.pass_time(0.05)
	check_equal(shaky.state, MineFinger.State.HOLDING, "a thumb that rolls a little still holds")
	var late := MineFinger.new()
	late.flicked.connect(func(way: Vector2i) -> void: check_equal(way, Vector2i(0, -1), "after a short rest"))
	late.read(_finger_event(Vector2(100, 200), true), 1.0)
	for frame: int in 5:
		late.pass_time(0.05)
	check_equal(late.state, MineFinger.State.HOLDING, "it holds")
	late.read(_finger_event(Vector2(100, 170)), 1.0)
	check_equal(late.state, MineFinger.State.DONE, "and still flicks")
	for seconds: float in [0.05, 0.3]:
		var finger := MineFinger.new()
		var ways: Array[Vector2i] = []
		finger.flicked.connect(func(way: Vector2i) -> void: ways.append(way))
		finger.read(_finger_event(Vector2(100, 200), true), 1.0)
		finger.read(_finger_event(Vector2(100, 189)), 1.0)
		for frame: int in roundi(seconds / 0.05):
			finger.pass_time(0.05)
		finger.read(_finger_event(Vector2(100, 170)), 1.0)
		check_equal(ways.size(), 1 if seconds < 0.1 else 0, "only a quick one is a flick")
		check_equal(finger.state == MineFinger.State.LOOKING, seconds > 0.1, "a slow one looks around")


func test_dirt_without_support_falls() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	var falls: Array[Dictionary] = []
	mine.fell.connect(func(fall: Dictionary) -> void: falls.append(fall))
	_break(mine, Vector2i(3, 4))
	check(mine.is_loose(3), "it trembles first")
	check(mine.ground.is_open(Vector2i(3, 4)), "and doesn't fall yet")
	mine.run(1.0)
	check_equal(falls.size(), 1, "one fall")
	check_equal(falls[0].rows, [4, 3, 2, 1] as Array[int], "the whole column, the lowest first")
	check(mine.ground.is_open(Vector2i(3, 0)), "the top is open now")
	check_equal(mine.ground.hits_left(Vector2i(3, 4)), 2, "one hit is done")
	check_equal(mine.ground.origin(Vector2i(3, 4)), Vector2i(3, 3), "it remembers where it was")
	check_equal(mine.digger, Vector2i(2, 4), "you were beside it")


func test_you_pop_out_on_top() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	mine.move_to(Vector2i(3, 4))
	var before := mine.broken
	mine.run(0.7)
	check_equal(mine.digger, Vector2i(3, 4), "over your head it waits longer")
	mine.run(0.2)
	check_equal(mine.digger, Vector2i(3, 0), "on top of what fell")
	check(mine.ground.is_solid(Vector2i(3, 1)) and mine.ground.is_solid(Vector2i(3, 4)), "all of it came down")
	check_equal(mine.broken, before, "nothing breaks for free")
	check_equal(mine.path(mine.digger, Vector2i(5, -1)).is_empty(), false, "never walled in")


func test_a_column_beside_you_falls_quickly() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	check_equal(mine.next_after(Vector2i(3, 4)), Vector2i(3, 4), "you wait for the next one")
	mine.run(0.11)
	check(mine.can_dig(Vector2i(3, 4)), "it is there at once when you dig it yourself")
	check_equal(mine.digger, Vector2i(2, 4), "you stay where you are")
	_break(mine, Vector2i(3, 4))
	mine.move_to(Vector2i(3, 4))
	mine.move_to(Vector2i(2, 4))
	mine.run(0.26)
	check(mine.ground.is_solid(Vector2i(3, 4)), "stepping out lets it fall")


func test_next_after() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check_equal(mine.next_after(Vector2i(2, 4)), MineRules.NOWHERE, "nothing falls here")
	mine.ground._touch(1)[2] = 3
	mine.ground._touch(2)[2] = 3
	mine._find_loose()
	check_equal(mine.next_after(Vector2i(2, 3)), Vector2i(2, 2), "you go on up")


func test_you_stay_out_from_under_dirt() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	for row: int in 5:
		mine.ground._touch(row)[4] = 0 if row > 1 else 3
	mine.digger = Vector2i(0, -1)
	check_equal(mine.stand_for(Vector2i(3, 4)), Vector2i(2, 4), "in the open shaft, not under column 4")


func test_breaking_out() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	for row: int in 5:
		mine.ground._rows[row][2] = 3 if row in [1, 2, 3] else 0
	check_equal(mine.meant_by(Vector2i(4, 0)), Vector2i(2, 3), "first straight up")
	mine.ground._touch(3)[2] = 0
	check_equal(mine.meant_by(Vector2i(4, 0)), Vector2i(2, 2), "also when it is higher")
	mine = _mine()
	check(mine.meant_by(Vector2i(5, 4)) != MineRules.NOWHERE, "a block deep in the dirt brings you close")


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
