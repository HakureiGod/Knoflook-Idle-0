extends MineCase
## Charges and power moves.


func test_digging_fills_charges() -> void:
	var mine := _mine()
	check(mine.strike(Vector2i.DOWN, Vector2i(2, 0)).is_empty(), "nothing without a charge")
	mine.pickaxe.sharpened = -1  # no damage, only hits
	for hit: int in 34:
		mine.dig(Vector2i(2, 0))
	check_equal(mine.charges.count(), 0, "almost")
	mine.dig(Vector2i(2, 0))
	check_equal(mine.charges.count(), 1, "one ready")
	for hit: int in 200:
		mine.dig(Vector2i(2, 0))
	check_equal(mine.charges.count(), 3, "never more than three")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.charges.count(), 3, "saved")
	loaded.from_data({"digger": [2, -1], "room": 0, "seed": 4, "rows": {}})
	check_equal(loaded.charges.count(), 0, "a save from before there were charges")


func test_smash_down() -> void:
	var mine := _charged()
	mine.move_to(Vector2i(4, -1))
	var result := mine.strike(Vector2i.DOWN, Vector2i(4, 3))
	check_equal(result.hits.size(), 10, "the whole column")
	check_equal(mine.ground.blocks_left(), 50, "is gone")
	check_equal(mine.digger, Vector2i(4, 9), "you land on the stone floor")
	check_equal(result.bonus.word, "Great!", "10 at once")
	check_equal(mine.bag.amount(Bag.GOLD), 5, "with some gold")
	check_equal(mine.charges.count(), 2, "one charge less")


func test_dash() -> void:
	var mine := _charged()
	var result := mine.strike(Vector2i.LEFT, Vector2i(3, 2))
	check_equal(result.hits[0].cell, Vector2i(5, 2), "from the other side")
	check_equal(result.stop, Vector2i(0, 2), "up to the wall")
	check_equal(result.count, 12, "6 broke, and 6 columns come down")
	check_equal(result.bonus.word, "Great!", "a lot at once")
	mine.run(0.3)
	check_equal(mine.digger, Vector2i(0, 0), "you soon pop out on top")
	check_equal(mine.ground.blocks_left(), 54, "nothing else is lost")


func test_shock() -> void:
	var mine := _charged()
	_shaft(mine, 2)
	var result := mine.strike(Vector2i.UP, Vector2i(3, 0))
	check_equal(result.hits.size(), 6, "the top of every column")
	check_equal(result.hits[0].cell, Vector2i(3, 0), "first where you land")
	check(not mine.ground.is_solid(Vector2i(2, 2)), "also the deeper one")


func test_a_move_is_never_wasted() -> void:
	var mine := _charged()
	check_equal(mine.charges.aim(Vector2i.RIGHT, Vector2i(2, -4)), Vector2i(2, 0), "too high means the top row")
	check_equal(mine.charges.aim(Vector2i.LEFT, Vector2i(2, 14)), Vector2i(2, 9), "too low the bottom row")
	_shaft(mine, 10)
	check_equal(mine.charges.aim(Vector2i.DOWN, Vector2i(2, 0)).x in [1, 3], true, "an empty column means the next one")
	for row: int in 10:
		for column: int in MineRules.COLUMNS:
			mine.ground._touch(row)[column] = 0
	check_equal(mine.charges.aim(Vector2i.DOWN, Vector2i(2, 0)), MineRules.NOWHERE, "nothing left")


func test_double_ore() -> void:
	var mine := _mine(5)
	mine.charges.fill_all()
	var there := 0
	for row: int in 10:
		there += 0 if mine.ground.ore_at(Vector2i(2, row)).is_empty() else 1
	check(there > 0, "the first vein is in this column")
	mine.pickaxe.sharpened = 3
	mine.strike(Vector2i.DOWN, Vector2i(2, 0))
	check_equal(_ore_count(mine), there * 2, "twice as much")


## In a normal room you should get a move or two, and it should be worth something.
func test_about_two_moves_per_room() -> void:
	var mine := _mine()
	for room: int in 5:
		_clear_room(mine)
		mine.run(1.0)
	var per_room := _hits_done / 5.0 / float(AreaList.content("mine").power.hits_per_charge)
	print("  %.1f charges per room at the start" % per_room)
	check(per_room > 1.0 and per_room < 5.0, "charges per room: %.1f" % per_room)


func _charged() -> MineRules:
	var mine := _mine()
	mine.charges.fill_all()
	return mine
