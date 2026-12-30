extends MineCase
## The mystery door and its vault.


func test_about_one_door_in_six_rooms() -> void:
	for number: int in [3, 88, 4021]:
		var mine := _mine(number)
		var rooms := 0
		for room: int in 80:
			if mine.door.is_in_room(room):
				rooms += 1
				check(not mine.caves.is_in_room(room), "never with a side cave")
		check(rooms in [12, 13, 14], "14 in 80 rooms, or less because of the bosses: %d" % rooms)
	check(not _mine().door.is_in_room(3), "none without a seed")


func test_the_floor_waits_for_you() -> void:
	var mine := _at_a_door(3)
	check(mine.door.is_here(), "it stands there when the room is empty")
	mine.run(30.0)
	check_equal(mine.floor_cracks(), 0.0, "the floor doesn't crack")
	check_equal(mine.seconds_to_next(), INF, "nothing happens by itself")
	var room := mine.ground.room
	mine.door.pass_by(mine)
	check(not mine.door.is_here(), "you left it")
	mine.run(1.0)
	check_equal(mine.ground.room, room + 1, "and dropped into the next room")
	check_equal(mine.bag.amount(Bag.GOLD), 0, "without gold")


func test_take_the_gold() -> void:
	var mine := _at_a_door(3)
	var gold := mine.door.safe_gold(mine.book)
	check(gold >= 60, "worth something")
	var result := mine.door.choose(false, mine)
	check(result.won and result.gem == "", "always safe")
	check_equal(mine.bag.amount(Bag.GOLD), gold, "what the button said")
	mine.door.pass_by(mine)
	mine.run(1.0)
	check(not mine.door.is_here(), "only once")


func test_dig_for_more() -> void:
	var won := 0
	var most := 200
	for number: int in range(1, most + 1):
		var mine := _at_a_door(number)
		mine.bag.add(Bag.GOLD, 7)
		var more := mine.door.risky_gold(mine.book)
		var result := mine.door.choose(true, mine)
		if result.won:
			won += 1
			check_equal(mine.bag.amount(Bag.GOLD), 7 + more, "what the button said")
			check_equal(mine.bag.amount(result.gem), 1, "and a gem")
		else:
			check_equal(mine.bag.amount(Bag.GOLD), 7, "you never lose what you had")
	check(won > most * 0.4 and won < most * 0.6, "about half the time: %d of %d" % [won, most])


func test_a_door_is_saved() -> void:
	var mine := _at_a_door(12)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check(loaded.door.is_here(), "it still stands there")
	var first := mine.door.choose(true, mine)
	check_equal(loaded.door.choose(true, loaded), first, "closing the game doesn't change your luck")
	var again := _mine()
	again.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check(not again.door.is_here(), "you can't choose twice")
	again.run(1.0)
	check(again.ground.room > mine.ground.room, "the floor breaks")


## In a room with a door, with all blocks gone.
func _at_a_door(number: int) -> MineRules:
	var mine := _mine(number)
	mine.skip_rooms(3 if mine.door.is_in_room(3) else 4)
	for cell: Vector2i in mine.ground.dirt_left():
		mine.ground.take_hits(cell, 999)
	mine._fall()
	mine.check_cleared()
	return mine
