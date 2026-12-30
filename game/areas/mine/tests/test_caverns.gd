extends MineCase
## The Caverns: iron, amber, slimes, and where the cold stone starts.


func test_what_lies_where() -> void:
	check("iron_ore" not in MineOres.names_at(139) and "iron_ore" in MineOres.names_at(140), "iron from 140 m")
	check("amber" not in MineOres.names_at(96) and "amber" in MineOres.names_at(102), "amber behind the gate")
	var mine := _mine(4)
	check(MineLook.first_cold_row() == (mine.gate.room() + 1) * 11 and mine.ground.is_behind_gate(MineLook.first_cold_row()), "cold right behind the gate")
	check(not mine.ground.is_behind_gate(MineLook.first_cold_row() - 1), "and not before")
	var found := {"iron_ore": 0, "amber": 0}
	for room: int in range(10, 50):
		for row: int in 10:
			for column: int in 6:
				var ore := mine.ground.ores.ore_at(Vector2i(column, room * 11 + row))
				if found.has(ore):
					found[ore] += 1
	check(found.iron_ore > 40 and found.amber > 2, "enough of both in 40 rooms: %s" % found)


func test_iron_is_hard_until_bronze() -> void:
	var mine := _mine()
	mine.pickaxe.sharpened = 8
	mine.gear.add("copper_pickaxe")
	mine.skip_rooms(15)
	var block := Vector2i(2, mine.ground.top())
	mine.ground.put_ore(block, "iron_ore")
	check_equal(mine.power_on(block), roundi(mine.power() / 3.0), "a third with copper")
	check_equal(mine.power_on(block + Vector2i.RIGHT), mine.power(), "dirt as always")
	var hits := 0
	while mine.ground.is_solid(block):
		mine.hit(block, mine.power_on(block))
		hits += 1
	check(hits >= 6 and hits < 20, "tough, but always possible: %d" % hits)
	mine.gear.add("bronze_pickaxe")
	mine.ground.put_ore(block + Vector2i.RIGHT, "iron_ore")
	check_equal(mine.power_on(block + Vector2i.RIGHT), mine.power(), "bronze cuts it")


func test_slimes_only_come_in_the_caverns() -> void:
	var mine := _mine()
	for time: int in 500:
		mine.slimes.may_come(2)
	check(mine.slimes.here.is_empty(), "never in the mine")
	mine.skip_rooms(15)
	for time: int in 500:
		mine.slimes.may_come(2)
	check_equal(mine.slimes.here.size(), 2, "two at most")
	mine.skip_rooms(1)
	check(mine.slimes.here.is_empty(), "gone when you are somewhere else")


func test_a_slime_gives_what_it_ate() -> void:
	var mine := _mine()
	mine.skip_rooms(15)
	mine.slimes.come(3)
	var slime := mine.slimes.here[0]
	var had := _ore_count(mine)
	for time: int in 3:
		mine.slimes.strike(slime)
	check(_ore_count(mine) == had and mine.slimes.beaten == 0, "not yet")
	mine.slimes.strike(slime)
	check(mine.bag.amount(Bag.GOLD) >= 20 and _ore_count(mine) >= had + 3, "gold and ore")
	check(mine.slimes.beaten == 1 and mine.slimes.here.is_empty(), "beaten")
	mine.slimes.strike(slime)
	check_equal(mine.slimes.beaten, 1, "only once")
	var other := _mine()
	other.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(other.slimes.beaten, 1, "saved")


func test_a_slime_hops_and_leaves() -> void:
	var mine := _mine()
	mine.skip_rooms(15)
	mine.slimes.come(0)
	var hops: Array[int] = []
	mine.slimes.hopped.connect(func(slime: Dictionary) -> void: hops.append(slime.column))
	Clock.advance([mine] as Array[AreaRules], 13.0)
	check(hops.size() >= 5 and hops.all(func(column: int) -> bool: return column >= 0 and column < 6), "it stays in the shaft: %s" % [hops])
	check_equal(mine.slimes.here.size(), 1, "still there")
	Clock.advance([mine] as Array[AreaRules], 2.0)
	check(mine.slimes.here.is_empty(), "gone")


func test_every_piece_comes_in_iron() -> void:
	var gear: Dictionary = AreaList.content("workshop").gear
	for id: String in gear:
		if id.contains("bronze_") and gear[id].has("piece"):
			var iron := id.replace("bronze", "iron")
			check(gear.has(iron) and gear[iron].needs.has("iron_bar") and GearPicture.of(iron) != null, iron)
	check_equal(MinePickaxePicture.METALS.size(), GearPicture.METALS.size(), "a colour for each metal")
	check_equal(AreaList.content("mine").metals.size(), GearPicture.METALS.size(), "and a sharpness")
