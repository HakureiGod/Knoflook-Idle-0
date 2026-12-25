extends MineCase
## Dynamite, the ore magnet and the bright lantern, and your armour in the fight.


func test_dynamite_breaks_the_whole_room() -> void:
	for number: int in range(1, 40):
		var mine := _mine(number)
		mine.gear.add(MineForge.ANVIL)
		var room := mine.ground.room
		var blocks := mine.ground.blocks_left()
		check(mine.things.blast().is_empty(), "nothing without dynamite")
		mine.bag.add(MineThings.DYNAMITE, 2)
		var ores := 0
		for cell: Vector2i in mine.ground.dirt_left():
			ores += 0 if mine.ground.ore_at(cell).is_empty() else 1
		var had := _ore_count(mine)
		var result := mine.things.blast()
		check(result.count == blocks and mine.ground.blocks_left() == 0 and mine.broken == blocks, "seed %d: all of it" % number)
		check(_ore_count(mine) >= had - 1 + ores, "seed %d: with all the ore" % number)
		check(mine.has_floor(mine.digger), "you stand on the floor")
		check_equal(mine.bag.amount(MineThings.DYNAMITE), 1, "one less")
		check(not mine.things.can_use(MineThings.DYNAMITE), "not in an empty room")
		mine.run(5.0)
		check(mine.ground.room == room + 1 or mine.caves.holds_floor() or mine.is_waiting(), "seed %d: and on you go" % number)


func test_not_in_a_fight() -> void:
	var mine := _mine()
	mine.bag.add(MineThings.DYNAMITE, 1)
	mine.bag.add(MineThings.MAGNET, 1)
	mine.gate.fight()
	check(not mine.things.can_use(MineThings.DYNAMITE) and not mine.things.use_magnet(), "the shaft waits")
	check(mine.things.blast().is_empty() and mine.bag.amount(MineThings.DYNAMITE) == 1, "you keep it")


func test_a_magnet_is_for_one_room() -> void:
	var one := _mine(5)
	var two := _mine(5)
	two.bag.add(MineThings.MAGNET, 2)
	check(two.things.use_magnet() and not two.things.use_magnet(), "one at a time")
	check_equal(two.things.ore_times(), 2, "double")
	two.bag.take({MineThings.MAGNET: 1})
	for mine: MineRules in [one, two]:
		mine.bag.add(MineThings.DYNAMITE, 1)
		mine.things.blast()
	check(_ore_count(one) > 0, "there is ore")
	check_equal(_ore_count(two), 2 * _ore_count(one), "twice as much")
	two.skip_rooms(1)
	check(two.things.ore_times() == 1 and not two.things.is_magnet_waiting(), "the next room is normal")


func test_a_magnet_late_in_a_room_waits() -> void:
	var mine := _mine(5)
	mine.bag.add(MineThings.MAGNET, 1)
	var blocks := mine.ground.dirt_left()
	for cell: Vector2i in blocks.slice(0, blocks.size() / 2):
		mine.hit(cell, 999)
	check(mine.things.use_magnet() and mine.things.ore_times() == 1 and mine.things.is_magnet_waiting(), "for the next room")
	var other := _mine(5)
	other.skip_rooms(0)
	other.things.from_data(JSON.parse_string(JSON.stringify(mine.things.to_data())))
	check(other.things.is_magnet_waiting(), "saved")
	mine.skip_rooms(1)
	check_equal(mine.things.ore_times(), 2, "now")
	check_equal(MineThings.new(mine).ore_times(), 1, "normal without one")


func test_the_same_room_again_is_normal() -> void:
	var mine := _mine(5)
	mine.bag.add(MineThings.MAGNET, 1)
	mine.things.use_magnet()
	mine.gate.refilled.emit()
	check_equal(mine.things.ore_times(), 1, "one time only")


func test_the_bright_lantern() -> void:
	var mine := _mine(5)
	var reach := mine.things.light_reach()
	check(mine.things.glinting().is_empty(), "hidden ore stays hidden")
	mine.gear.add(MineThings.LANTERN)
	check(mine.things.light_reach() > reach, "further")
	var found := mine.things.glinting()
	check(not found.is_empty() and found.size() < mine.sight.all().size(), "only near you")


func test_a_chestplate_gives_hearts() -> void:
	var mine := _mine()
	mine.gear.add("copper_chest")
	mine.gate.fight()
	check(mine.boss.hearts == 7 and mine.boss.most_hearts() == 7, "one more")
	mine.gear.add("bronze_chest")
	check_equal(mine.boss.most_hearts(), 8, "two more")


func test_a_helmet_stops_the_first_hits() -> void:
	for helmets: Array in [["copper_helmet"], ["copper_helmet", "bronze_helmet"]]:
		var mine := _mine()
		for id: String in helmets:
			mine.gear.add(id)
		mine.gate.fight()
		var outcomes: Array[String] = []
		mine.boss.landed.connect(func(attack: Dictionary) -> void:
			if attack.outcome in [MineBoss.SAVED, MineBoss.HURT]:
				outcomes.append(attack.outcome)
				check(attack.outcome == MineBoss.HURT or attack.hearts == 0, "costs nothing"))
		for step: int in 6000:
			mine.boss.run(0.02)
		check(outcomes.slice(0, helmets.size()).all(func(what: String) -> bool: return what == MineBoss.SAVED), "the first ones")
		check_equal(outcomes.count(MineBoss.SAVED), helmets.size(), "and no more")
