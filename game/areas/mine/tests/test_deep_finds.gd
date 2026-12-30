extends MineCase
## What only happens in The Caverns: bats, a flood, glow worms, the pool, the iron vein, the slime nest and the
## cave animals.


func test_new_events_take_turns_with_the_old() -> void:
	var mine := _deep(12)
	var seen: Array[String] = []
	mine.events.warned.connect(func(kind: String) -> void: seen.append(kind))
	for number: int in 7:
		mine.events.warn(mine.events._next_kind())
		mine.events.stop()
	check_equal(seen, ["bats", "rush", "flood", "dark", "worms", "gas", "cave_in"] as Array[String], "all seven, one after the other")
	var above := _mine(12)
	for number: int in 12:
		check(above.events._next_kind() in ["rush", "gas", "cave_in", "dark"], "only the old ones above the gate")
		above.events.warn("rush")
		above.events.stop()
	check(above.events.deep_count == 0 and mine.events.deep_count == 7, "counted on their own")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.events.deep_count, 7, "saved")


func test_bats_drop_what_you_hit() -> void:
	var mine := _with(_deep(3), "bats")
	var bats := mine.events.bats
	check_equal(bats.here.size(), 18, "a swarm")
	bats.hit(bats.here[0], mine)
	check_equal(mine.bag.amount(Bag.GOLD), 5 + mine.ground.top() / 25, "the first one had gold")
	var had := _ore_count(mine)
	bats.hit(bats.here[0], mine)
	check(_ore_count(mine) >= 2 + had, "and ore")
	check_equal(bats.hits, 2, "two hit")
	var kept := _ore_count(mine)
	_wait(mine, 29.0)
	check_equal(mine.events.kind, "", "the others are gone")
	check(bats.here.is_empty() and _ore_count(mine) == kept, "and you lost nothing")


func test_a_flood_gives_a_bonus_in_time() -> void:
	var mine := _with(_deep(), "flood")
	var won: Array[Dictionary] = []
	mine.events.won.connect(func(_kind: String, gives: Dictionary) -> void: won.append(gives))
	var room := mine.ground.room
	mine.pickaxe.sharpened = 60
	mine.door.ask_here()
	check(_clear_room(mine), "clear it")
	check(mine.door.is_here(), "a door is next, but the bonus doesn't wait")
	check(won.size() == 1 and mine.bag.amount(Bag.GOLD) >= 105, "gold: %s" % [won])
	check(mine.events.kind == "" and mine.ground.room == room, "over at once")
	var slow := _with(_deep(), "flood")
	_wait(slow, 36.5)
	check(slow.events.kind == "" and slow.bag.amount(Bag.GOLD) == 0, "too late: nothing")
	check_equal(slow.ground.blocks_left(), ROOM, "and you just dig on")


func test_glow_worms_lead_to_something_big() -> void:
	for number: int in [3, 5, 8, 21]:
		var mine := _with(_deep(number), "worms")
		_wait(mine, 0.1)
		var trail := mine.events.trail
		check_equal(trail.blocks.size(), 12, "twelve blocks")
		check(mine.events.is_dark() and trail.prize in ["iron_ore", "amber"], "lights out, and a prize")
		var ends := trail.cells()[-1]
		check_equal(mine.ground.ore_at(ends), trail.prize, "in the last one")
		mine.pickaxe.sharpened = 90
		var won: Array[Dictionary] = []
		mine.events.won.connect(func(_kind: String, gives: Dictionary) -> void: won.append(gives))
		var prize := trail.prize
		var had := mine.bag.amount(prize)
		for step: int in 12:
			var next := mine.go_on(MineRules.NOWHERE)
			check_equal(next, trail.cells()[0], "your Worker follows it, step %d" % step)
			_break(mine, next)
			mine.run(0.05)
		check(won.size() == 1 and mine.bag.amount(prize) >= had + int(won[0][prize]) + 1, "a big piece")
		check(mine.events.kind == "" and trail.blocks.is_empty(), "the lights are back")
		check(_clear_room(mine), "and the room can be cleared")


func test_too_late_for_the_glow_worms() -> void:
	var mine := _with(_deep(3), "worms")
	_wait(mine, 31.0)
	check(mine.events.kind == "" and mine.events.trail.blocks.is_empty(), "they are gone")
	check_equal(mine.ground.blocks_left(), ROOM, "nothing else changed")


func test_new_events_never_break_a_room() -> void:
	for kind: String in ["bats", "flood", "worms"]:
		for number: int in [5, 6, 7]:
			var mine := _deep(number)
			var first := mine.ground.room
			mine.pickaxe.sharpened = 12
			mine.events.warn(kind)
			for room: int in 3:
				check(_clear_room(mine), "%s, room %d" % [kind, room])
				if mine.door.is_here():
					mine.door.pass_by(mine)
				if mine.caves.holds_floor():
					mine.caves.skip(mine)
				mine.run(0.7)
				mine.run(0.7)
			check(mine.ground.room > first, "deeper: %s with %d, door %s" % [kind, number, mine.door.is_here()])


func test_the_new_side_caves() -> void:
	var kinds: Array[String] = []
	for number: int in 7:
		var mine := _deep(31)
		mine.caves.opened_deep = number
		_open_cave(mine)
		kinds.append(mine.caves.spots()[0].kind if number < 2 else mine.caves.spots()[-1].kind)
	check_equal(kinds, ["pool", "nest", "vein", "chest", "find", "vein", "camp"] as Array[String], "seven kinds take turns")


func test_the_pool_gives_what_comes_up() -> void:
	var mine := _deep(31)
	_open_cave(mine)
	var pool := mine.caves.next()
	check_equal(pool.catches.size(), 5, "five tries")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.caves.spots(), mine.caves.spots(), "saved")
	pool.catches.push_front({"item": Bag.GOLD, "count": 1})
	MineCaveGames.miss(mine)
	check_equal(mine.caves.next().catches.size(), 5, "too late for one")
	while not mine.caves.next().is_empty():
		mine.caves.do_next(mine)
	check(mine.bag.amount(Bag.GOLD) >= 30, "gold from the water")
	check(not mine.book.is_empty(), "and something for your book")
	var late := _deep(31)
	_open_cave(late)
	var had := _ore_count(late)
	for number: int in 5:
		MineCaveGames.miss(late)
	check(late.caves.next().is_empty() and _ore_count(late) == had, "you can miss them all")


func test_the_slime_nest() -> void:
	var mine := _deep(31)
	mine.caves.opened_deep = 1
	_open_cave(mine)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.caves.spots(), mine.caves.spots(), "saved")
	for number: int in 9:
		check_equal(mine.caves.next().kind, "nest", "tap %d" % number)
		mine.caves.do_next(mine, 2)
	check_equal(mine.caves.next().kind, "chest", "then the chest")
	mine.caves.do_next(mine)
	check(mine.bag.amount(Bag.GOLD) >= 70 and _ore_count(mine) >= 14, "a full one")


func test_the_iron_vein() -> void:
	var hits := {}
	for metal: String in ["copper_pickaxe", "bronze_pickaxe"]:
		var mine := _deep(31)
		mine.pickaxe.sharpened = 8
		mine.gear.add(metal)
		mine.caves.opened_deep = 2
		_open_cave(mine)
		hits[metal] = 0
		while not mine.caves.next().is_empty() and hits[metal] < 500:
			mine.caves.do_next(mine)
			hits[metal] += 1
		check(mine.bag.amount("iron_ore") >= 15 and mine.bag.amount("amber") >= 3, "iron and amber")
	check(hits.copper_pickaxe > hits.bronze_pickaxe and hits.copper_pickaxe < 100, "bronze is faster: %s" % hits)


func test_cave_animals_only_live_deep_down() -> void:
	var mine := _deep(4)
	check(not mine.book.is_known("animals"), "a secret at first")
	for number: int in 300:
		check(not mine.book.pick_missing(number).begins_with("animal_"), "never above the gate")
	var animals := 0
	for number: int in 300:
		animals += 1 if mine.book.pick_missing(number, true).begins_with("animal_") else 0
	check(animals > 100 and animals < 200, "half of the finds: %d" % animals)
	var chance := mine.slimes.chance()
	for find: String in Book.sets().animals.finds:
		check(not mine.book.is_full("animals"), "not yet")
		mine.book.add(find)
	check(mine.book.is_known("animals") and mine.book.is_full("animals"), "a full page")
	check(is_equal_approx(mine.slimes.chance(), chance * 1.5), "more slimes")
	mine.slimes.come(3)
	for tap: int in 4:
		mine.slimes.strike(mine.slimes.here[0])
	check(_ore_count(mine) >= 5, "with more ore")
	check(not mine.book.pick_missing(3, true).begins_with("animal_"), "no more of them")


## In The Caverns, in a room of its own.
func _deep(number := 0) -> MineRules:
	var mine := _mine(number)
	mine.gate.has_handle = true
	mine.crew.add(Crew.make(1, 4)[0])
	for thing: String in ["old_anvil", "old_drill"]:
		mine.gear.add(thing)
	mine.skip_rooms(15)
	return mine


func _with(mine: MineRules, kind: String) -> MineRules:
	mine.events.warn(kind)
	_wait(mine, 1.85)
	return mine


func _open_cave(mine: MineRules) -> void:
	mine.caves.ask_here()
	mine.charges.fill_all()
	mine.pickaxe.sharpened = maxi(mine.pickaxe.sharpened, 5)
	var crack := mine.caves.crack()
	mine.strike(Vector2i(crack.side, 0), Vector2i(2, crack.row))


## Lets time pass like the clock does: one thing at a time.
func _wait(mine: MineRules, seconds: float) -> void:
	while seconds > 0.0001:
		var step := clampf(mine.seconds_to_next(), 0.0001, minf(seconds, 0.1))
		mine.run(step)
		seconds -= step
