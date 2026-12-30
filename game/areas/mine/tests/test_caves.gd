extends MineCase
## The side caves, and what you find for your collection book.


func test_about_one_cave_in_four_rooms() -> void:
	for number: int in [3, 88, 4021]:
		var mine := _mine(number)
		check(mine.caves.crack().is_empty(), "not in the first room")
		var rooms: Array[int] = []
		for room: int in 50:
			if mine.caves.is_in_room(room):
				rooms.append(room)
		check(rooms.size() in [11, 12, 13], "13 in 50 rooms, or less because of the bosses")
		check_equal(rooms[0], 1, "the first one comes early")
	check(not _mine().caves.is_in_room(1), "a mine without a seed has none")


func test_a_dash_opens_the_cave() -> void:
	var mine := _at_a_cave(9)
	var crack := mine.caves.crack()
	check(crack.row > mine.ground.top() and crack.row < mine.ground.floor_row(), "a row with rock over it")
	var way := Vector2i(crack.side, 0)
	var cell := Vector2i(3, crack.row)
	check(mine.strike(way, cell).is_empty(), "not without a charge")
	mine.charges.fill_all()
	mine.strike(-way, cell)
	check(not mine.caves.is_inside(), "the other way is just a dash")
	for row: int in range(-9, 9):
		check_equal(mine.aim(way, Vector2i(3, crack.row + row)), cell, "from anywhere on the screen")
	check(not mine.strike(way, cell).is_empty(), "also when that row is empty by now")
	check(mine.caves.is_inside(), "you are in")
	check(mine.caves.crack().is_empty(), "no crack any more")
	check(mine.is_open_cell(Vector2i(0 if crack.side < 0 else 5, crack.row)), "the way back is open")


func test_the_shaft_waits() -> void:
	var mine := _at_a_cave(9)
	_enter(mine)
	var left := mine.ground.to_data()
	mine.run(60.0)
	check_equal(mine.ground.to_data(), left, "nothing falls while you are inside")
	check_equal(mine.seconds_to_next(), INF, "and nothing is about to")
	mine.caves.leave(mine)
	mine.run(5.0)
	check(mine.ground.to_data() != left, "it goes on when you are back")
	check(_clear_room(mine), "and the room can be cleared")


func test_the_floor_waits_for_the_cave() -> void:
	for skips: bool in [true, false]:
		var mine := _at_a_cave(9)
		var room := mine.ground.room
		var told: Array[bool] = []
		mine.caves.held.connect(told.append)
		mine.pickaxe.sharpened = 9
		mine.charges.from_data(0)
		check(_clear_room(mine), "clear it all")
		mine.charges.from_data(0)
		mine.check_cleared()
		check_equal(mine.charges.count(), 1, "without a crystal you get one")
		mine.run(60.0)
		check(mine.ground.room == room and mine.caves.holds_floor(), "the floor waits")
		var loaded := _mine()
		loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
		check(loaded.caves.holds_floor(), "also after loading")
		if skips:
			mine.caves.skip(mine)
			check(mine.caves.cells().is_empty(), "it stays closed")
		else:
			_empty_cave(mine)
			check(mine.caves.opened == 1, "you were in")
		mine.run(5.0)
		check_equal(mine.ground.room, room + 1, "then it goes on")


func test_what_is_inside() -> void:
	for kind: int in 4:
		var mine := _at_a_cave(31)
		mine.caves.opened = kind
		_enter(mine)
		mine.charges.from_data(0)
		var last: String = mine.caves.spots()[-1].kind
		check_equal(last, ["chest", "vein", "find", "camp"][kind], "cave %d" % kind)
		var gold := mine.bag.amount(Bag.GOLD)
		var ores := _ore_count(mine)
		var hits := 0
		while not mine.caves.next().is_empty() and hits < 500:
			mine.caves.do_next(mine)
			hits += 1
		match last:
			"chest": check(mine.bag.amount(Bag.GOLD) >= gold + 25 and _ore_count(mine) >= ores + 8, "a full chest")
			"vein": check(_ore_count(mine) - ores >= 16 and hits > 20, "a lot of ore, for some work")
			"find": check(not mine.book.is_empty(), "something for your book")
			"camp": check_equal(mine.charges.count(), 3, "all crystals full")


func test_a_cave_is_saved() -> void:
	var mine := _at_a_cave(31)
	mine.caves.opened = 1
	_enter(mine)
	mine.caves.do_next(mine)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.caves.spots(), mine.caves.spots(), "the same things are left")
	check_equal(loaded.caves.cells(), mine.caves.cells(), "in the same place")
	loaded.caves.leave(loaded)
	check(loaded.caves.crack().is_empty(), "you can't open it twice")


func test_finds_in_the_dirt() -> void:
	var mine := _mine(12)
	mine.skip_rooms(2)
	var cell := mine.finds.cell_in(2)
	check(cell != MineFinds.NO_CELL and mine.ground.is_dirt(cell), "the first one")
	var find := mine.find_at(cell)
	check(find != "", "it has a name")
	check(not mine.sight.finds(mine.book, mine.finds).has(cell), "hidden at first")
	check(_clear_room(mine), "clear the room")
	check(mine.book.has(find), "you got it, wherever it fell")
	var rooms := 0
	for room: int in 200:
		rooms += 1 if mine.finds.cell_in(room) != MineFinds.NO_CELL else 0
	check(rooms > 25 and rooms < 65, "now and then: %d in 200 rooms" % rooms)


func test_the_book_gets_full() -> void:
	var game := Game.new()
	game.bag.add("copper_ore", 100)
	check_equal(game.bag.worth(), 500, "without a set")
	var full: Array[String] = []
	for number: int in 24:
		var find := game.book.pick_missing(number * 7919)
		check(not game.book.has(find), "always a new one")
		var done := game.book.add(find)
		if done != "":
			full.append(done)
	check_equal(full.size(), 4, "four sets")
	check(full[0] in ["fossils", "kingdom"], "the first sets come first")
	check_equal(game.book.pick_missing(5), "", "nothing is missing")
	check_equal(game.bag.worth(), 525, "5% more gold")
	check_equal(game.bag.sell_all("copper_ore"), 525, "also when you sell")
	var total := 0
	for hit: int in 100:
		total += game.book.more(Book.EXPERIENCE, 1)
	check_equal(total, 105, "small amounts count, too")
	var loaded := Game.new()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(loaded.book.is_full("strange") and loaded.book.has_new(), "saved")


func test_every_find_has_a_picture() -> void:
	for id: String in Book.sets():
		check_equal(Book.sets()[id].finds.size(), 6, "%s has 6" % id)
		for find: String in Book.sets()[id].finds:
			check(Art.picture(find) != null, "a picture of %s" % find)


func _at_a_cave(number: int) -> MineRules:
	var mine := _mine(number)
	mine.skip_rooms(1)
	return mine


func _enter(mine: MineRules) -> void:
	mine.charges.fill_all()
	var crack := mine.caves.crack()
	mine.strike(Vector2i(crack.side, 0), Vector2i(2, crack.row))
