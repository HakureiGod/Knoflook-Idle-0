extends TestCase
## The core: numbers, items, skills, unlocks, the clock, time away and saving.

const FILE := "user://test_save.json"


class Miner extends AreaRules:
	var busy := 0.0

	func _init() -> void:
		id = "miner"

	func seconds_to_next() -> float:
		return 1.0 - busy

	func run(seconds: float) -> void:
		busy += seconds
		if busy >= 1.0 - Clock.SAME_MOMENT:
			busy = 0.0
			earn("copper_ore", 1)


class Sawmill extends AreaRules:
	var busy := 0.0

	func _init() -> void:
		id = "sawmill"

	func seconds_to_next() -> float:
		return 3600.0 - busy

	func run(seconds: float) -> void:
		busy += seconds
		if busy >= 3600.0 - Clock.SAME_MOMENT:
			busy = 0.0
			earn("plank", 1)


class Anvil extends AreaRules:
	var left := INF

	func _init() -> void:
		id = "anvil"

	func begin() -> void:
		if left == INF and spend({"plank": 1}):
			left = 1800.0

	func seconds_to_next() -> float:
		return left

	func run(seconds: float) -> void:
		left -= seconds
		if left <= Clock.SAME_MOMENT:
			left = INF
			earn("sword", 1)


func test_short_numbers() -> void:
	var expected := {0: "0", 999: "999", 1000: "1.00K", 12_345: "12.3K", 999_999: "999K", 4_560_000: "4.56M",
		1_050_000: "1.05M", 7_000_000_000: "7.00B", -1500: "-1.50K"}
	for number: int in expected:
		check_equal(NumberText.short(number), expected[number], str(number))
	check_equal(NumberText.time(27_000), "7h 30m", "time")
	check_equal(NumberText.time(28_801), "8h", "whole hours")


func test_locked_items_are_never_sold() -> void:
	var game := Game.new()
	var bag := game.bag
	check(not bag.was_used(), "never used")
	bag.add("copper_ore", 4)
	bag.add("coal", 3)
	bag.add("ruby_from_the_future", 1)
	bag.add("amethyst", 2)
	check(bag.has_new(), "something new")
	bag.mark_seen()
	check(not bag.has_new(), "seen")
	check(bag.is_locked("amethyst"), "gems are locked from the start")
	check_equal(bag.sell("amethyst", 1), 0, "a locked item stays")
	bag.set_locked("coal", true)
	check_equal(bag.sell("copper_ore", 1), 5, "one")
	check_equal(bag.worth(), 15, "the rest of the copper")
	var loaded := Game.new()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(not loaded.bag.has_new(), "seen, after loading")
	check_equal(loaded.bag.sell_everything(), 15, "only what isn't locked")
	check_equal(loaded.bag.amount("coal"), 3, "the lock is saved")
	check_equal(loaded.bag.amount("gold"), 20, "gold")


func test_bag_takes_all_or_nothing() -> void:
	var bag := Bag.new()
	bag.add("copper_ore", 5)
	check(not bag.take({"copper_ore": 3, "gold": 1}), "no gold, so nothing is taken")
	check_equal(bag.amount("copper_ore"), 5, "the ore is still there")
	check_equal(bag.sell_all("copper_ore"), 25, "gold for 5 ore")
	check_equal(bag.amount("copper_ore"), 0, "the ore is gone")


func test_skill_levels() -> void:
	var skills := Skills.new()
	var reached: Array[int] = []
	skills.level_reached.connect(func(_skill: String, level: int) -> void: reached.append(level))
	check_equal(skills.level("mining"), 1, "a new skill")
	skills.add("mining", Skills.total_for(4))
	check_equal(reached, [2, 3, 4] as Array[int], "every level is told")
	for level: int in range(3, Skills.highest_level() + 1):
		var step := Skills.total_for(level) - Skills.total_for(level - 1)
		check(step > Skills.total_for(level - 1) - Skills.total_for(level - 2), "level %d is slower" % level)
	skills.add("mining", Skills.total_for(99) * 2)
	check_equal(skills.level("mining"), 99, "the highest level")


func test_unlocks_open_once_and_stay_open() -> void:
	var bag := Bag.new()
	var skills := Skills.new()
	var unlocks := Unlocks.new(bag, skills, {
		"second": {"needs": {"unlocks": ["first"]}}, "first": {"needs": {"skills": {"mining": 3}, "items": {"gold": 10}}}})
	skills.add("mining", Skills.total_for(3))
	check(not unlocks.is_open("first"), "gold is still missing")
	bag.add("gold", 10)
	check(unlocks.is_open("first") and unlocks.is_open("second"), "both open")
	bag.take({"gold": 10})
	check(unlocks.is_open("first"), "it stays open without the gold")
	unlocks.from_data(JSON.parse_string(JSON.stringify(unlocks.to_data())))
	check(unlocks.is_open("first"), "also after saving")


func test_time_away_goes_in_time_order() -> void:
	# The Anvil comes first in the list, and still uses planks sawn during the same time away.
	for order: Array in [[Anvil.new(), Sawmill.new()], [Sawmill.new(), Anvil.new()]]:
		var game := Game.new()
		for area: AreaRules in order:
			game.add_area(area)
		game.play_until(8.0 * 3600.0)
		check_equal(game.bag.amount("sword"), 7, "swords from 8 hours of planks")


func test_time_away() -> void:
	var game := _game()
	var start := Time.get_ticks_msec()
	var report := game.play_until(1000.0 + 8.0 * 3600.0)
	check(Time.get_ticks_msec() - start < 2000, "8 hours take under 2 seconds")
	check_equal(game.bag.amount("copper_ore"), 28_800, "ore from 8 hours")
	check_equal(report.areas[0].items, {"copper_ore": 28_800} as Dictionary[String, int], "the report")
	report = game.play_until(game.seen + 100.0 * 3600.0)
	check_equal(game.bag.amount("copper_ore"), 57_600, "never more than 8 hours")
	check(game.play_until(500.0).is_empty(), "a clock set back gives nothing")
	check_equal(game.bag.amount("copper_ore"), 57_600, "and takes nothing")


func test_live_and_away_give_the_same() -> void:
	var live := _game()
	for frame: int in 60 * 60:
		live.play_until(1000.0 + (frame + 1) / 60.0)
	var away := _game()
	away.play_until(1060.0)
	check(absi(live.bag.amount("copper_ore") - away.bag.amount("copper_ore")) <= 1, "one minute, both ways")


func test_save_and_load() -> void:
	var file := SaveFile.new(FILE)
	file.erase()
	check(file.read().is_empty(), "a new player has no save")
	var game := _game()
	game.bag.add("gold", 123_456_789_012_345)
	game.bag.add("item_from_the_future", 3)
	game.skills.add("mining", 1000)
	var data := game.to_data()
	data.areas["area_from_the_future"] = {"fish": 4}
	check(file.write(data), "it is written")
	var loaded := _game()
	loaded.from_data(file.read())
	check_equal(loaded.bag.amount("gold"), 123_456_789_012_345, "gold")
	check_equal(loaded.skills.experience("mining"), 1000, "experience")
	check_near(loaded.seen, 1000.0, 0.01, "the time")
	var again := loaded.to_data()
	check_equal(int(again.areas.area_from_the_future.fish), 4, "an unknown area is kept")
	check_equal(int(again.bag.item_from_the_future), 3, "an unknown item is kept")
	file.erase()


func test_broken_save_uses_the_backup() -> void:
	var file := SaveFile.new(FILE)
	file.erase()
	file.write({"version": 1, "bag": {"gold": 1}})
	file.write({"version": 1, "bag": {"gold": 2}})
	var broken := FileAccess.open(FILE, FileAccess.WRITE)
	broken.store_string("{\"version\": 1, \"bag\": {\"go")
	broken.close()
	check_equal(int(file.read().bag.gold), 1, "the save before it")
	file.write({"version": 1, "bag": {"gold": 3}})
	check_equal(int(file.read().bag.gold), 3, "saving works again")
	file.erase()
	DirAccess.remove_absolute(FILE + SaveFile.BROKEN)


func _game() -> Game:
	var game := Game.new()
	game.add_area(Miner.new())
	game.seen = 1000.0
	return game
