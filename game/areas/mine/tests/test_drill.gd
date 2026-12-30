extends MineCase
## The Drill: finding it, its coal, its rider, its parts, and that nobody gets in each other's way.


func test_you_find_it_below_the_gate() -> void:
	var mine := _mine(5)
	mine.crew.add(_worker(0, MineHelper.AREA))
	mine.gear.add(MineForge.ANVIL)
	check(not mine.drill.is_near(), "not yet")
	mine.gate.has_handle = true
	mine.skip_rooms(11)
	check(mine.drill.is_near(), "below 100 m")
	mine.arm.enter_room()
	while mine.caves.crack().is_empty():
		mine.skip_rooms(1)
		mine.arm.enter_room()
	check(MineCaves.DRILL in _empty_cave(mine), "in the next cave")
	check(mine.gear.has(MineDrill.NEEDS) and not mine.drill.is_near() and not mine.drill.is_yours(), "but it is broken")
	var other := _mine(5)
	other.gear.add(MineForge.ANVIL)
	other.skip_rooms(11)
	check(not other.drill.is_near(), "never before your first Worker")


func test_it_digs_with_coal_and_a_rider() -> void:
	var mine := _with_drill()
	var blocks := mine.ground.blocks_left()
	mine.drill.coal = 0.0
	_live(mine, 20.0)
	check_equal(mine.ground.blocks_left(), blocks, "not without coal")
	mine.drill.coal = 30.0
	_live(mine, 20.0)
	check(mine.ground.blocks_left() < blocks, "it digs")
	check(mine.drill.coal < 30.0 and mine.drill.coal > 29.0, "a coal a minute")
	check_equal(mine.drill.rider().blocks, blocks - mine.ground.blocks_left(), "they are the rider's blocks")
	mine.crew.workers[1].job = ""
	blocks = mine.ground.blocks_left()
	_live(mine, 20.0)
	check_equal(mine.ground.blocks_left(), blocks, "not without a rider")


func test_whole_columns_from_the_top() -> void:
	var mine := _with_drill()
	mine.last_column = 2
	var order: Array[Vector2i] = []
	mine.drill.struck.connect(func(hit: Dictionary) -> void:
		if hit.broke:
			order.append(hit.cell))
	while order.size() < 12:
		_live(mine, 0.1)
	for number: int in range(1, 10):
		check_equal(order[number], order[number - 1] + Vector2i.DOWN, "down")
	check(order[10].x != order[0].x and order[10].y == order[0].y, "then the top of another one")


func test_nobody_in_the_way() -> void:
	for number: int in range(1, 25):
		var mine := _with_drill(number)
		mine.helper.is_on = true
		mine.pickaxe.sharpened = 3
		mine.gear.add("drill_copper_engine")
		var block := MineRules.NOWHERE
		var shared := 0
		var steps := 0
		var room := mine.ground.room
		while mine.ground.room == room and steps < 3000 and mine.ground.blocks_left() > 0:
			steps += 1
			if not mine.can_dig(block):
				block = mine.go_on(block)
			if mine.can_dig(block):
				mine.dig(block)
			_live(mine, 0.36)
			if mine.ground.blocks_left() > 36 and mine.drill.column == mine.helper.column:
				shared += 1
		check(steps < 3000, "seed %d: the room gets empty" % number)
		check(shared <= 1, "seed %d: each a column: %d" % [number, shared])


func test_the_last_block_stays_yours() -> void:
	for number: int in range(1, 30):
		var mine := _with_drill(number)
		mine.helper.is_on = true
		if mine.arm.kept_for() == "":
			continue
		_live(mine, 1500.0)
		check(mine.ground.blocks_left() == 1 and mine.drill.has_coal(), "seed %d: %d left for you" % [number, mine.ground.blocks_left()])


func test_the_tank() -> void:
	var mine := _with_drill()
	mine.drill.coal = 0.0
	mine.bag.add("coal", 45)
	check(mine.drill.tank() == 30 and mine.drill.fill(10) == 10 and mine.drill.fill(100) == 20, "30 fit")
	check(mine.drill.fill(1) == 0 and mine.bag.amount("coal") == 15, "full")
	mine.gear.add("drill_copper_tank")
	check(mine.drill.tank() == 90 and mine.drill.fill(100) == 15, "a bigger one, with all you have")
	check(is_equal_approx(mine.drill.lasts(), 45 * 60.0), "a minute for each")
	mine.gear.add("drill_bronze_engine")
	check(mine.drill.lasts() < 30 * 60.0, "the engine burns more")


func test_parts_and_rider_make_it_better() -> void:
	var mine := _with_drill()
	var who := mine.drill.rider()
	who.trait_id = "golden_touch"
	var plain := mine.drill.power(who)
	mine.gear.add("drill_copper_bit")
	check(is_equal_approx(mine.drill.power(who), plain * 1.3), "the bit")
	mine.gear.add("drill_copper_engine")
	check(is_equal_approx(mine.drill.power(who), plain * 1.3 * 1.25), "the engine")
	who.trait_id = "quick_hands"
	check(is_equal_approx(mine.drill.power(who), plain * 1.3 * 1.25 * 1.25), "quick hands")
	who.experience = Worker.total_for(10)
	check(mine.drill.power(who) > plain * 1.3 * 1.25 * 1.25 * 1.2, "a higher level")
	check_equal(mine.drill.pieces(who), 1, "one ore")
	mine.gear.add("drill_bronze_cart")
	var count := 0
	for time: int in 1000:
		count += mine.drill.pieces(who)
	check(count > 1230 and count < 1370, "with a cart sometimes two: %d" % count)


func test_choosing_the_rider() -> void:
	var mine := _mine()
	mine.crew.add(_worker(0, MineHelper.AREA))
	mine.crew.at_home.append(_worker(1, ""))
	mine.gear.add(MineDrill.GEAR)
	check(not mine.drill.is_here(), "nobody yet")
	var second := mine.crew.call_back(0, MineDrill.JOB)
	check(mine.drill.rider() == second and mine.helper.worker() == mine.crew.workers[0] and mine.crew.at_home.is_empty(), "back for good")
	mine.crew.swap(mine.crew.workers[0], MineDrill.JOB)
	check(mine.drill.rider() == mine.crew.workers[0] and mine.helper.worker() == second, "the other way round")


func test_away_until_the_coal_is_gone() -> void:
	var with: Array[int] = []
	for coal: float in [0.0, 10.0, 90.0]:
		var mine := _with_drill(3)
		mine.gear.add("drill_copper_tank")
		mine.drill.coal = coal
		mine.start_counting(8.0 * 3600.0)
		Clock.advance([mine] as Array[AreaRules], 8.0 * 3600.0)
		var story := mine.stop_counting()
		check_equal(mine.drill.coal, 0.0, "all gone")
		with.append(mine.drill.rider().blocks)
		if coal > 0.0:
			var most := coal * 60.0 / 0.5
			check(absf(float(story.drill.stopped) - most) < 1.0, "it stopped after %d of %d" % [story.drill.stopped, most])
		check_equal(story.workers.size(), 2 if coal > 0.0 else 1, "who dug")
	check(with[0] == 0 and with[1] > 0 and with[2] > with[1] * 2, "more coal, more blocks: %s" % [with])
	var short := _with_drill(3)
	short.start_counting(600.0)
	Clock.advance([short] as Array[AreaRules], 600.0)
	check(not short.stop_counting().has("drill") and short.drill.has_coal(), "a short time leaves some")


func test_saved() -> void:
	var mine := _with_drill()
	mine.drill.coal = 12.5
	mine.drill.column = 4
	var other := _mine()
	other.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check(is_equal_approx(other.drill.coal, 12.5) and other.drill.column == 4, "the same")


func _worker(number: int, job: String) -> Worker:
	var worker := Crew.make(3, 4)[number]
	worker.job = job
	return worker


func _with_drill(number := 0) -> MineRules:
	var mine := _mine(number)
	mine.crew.add(_worker(0, MineHelper.AREA))
	mine.crew.add(_worker(1, MineDrill.JOB))
	mine.gear.add(MineForge.ANVIL)
	mine.gear.add(MineDrill.GEAR)
	mine.drill.coal = 30.0
	mine.drill.is_on = true
	return mine


func _live(mine: MineRules, seconds: float) -> void:
	Clock.advance([mine] as Array[AreaRules], seconds)
