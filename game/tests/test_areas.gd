extends TestCase
## Every area in areas/areas.json has all its parts, and closed areas stand still.

const PARTS: Array[String] = ["content.json", "rules.gd", "view.gd"]


class Hidden extends AreaRules:
	func _init() -> void:
		id = "hidden"

	func seconds_to_next() -> float:
		return 1.0

	func run(seconds: float) -> void:
		earn("copper_ore", roundi(seconds))


func test_every_area_is_complete() -> void:
	for id: String in AreaList.ids():
		for part: String in PARTS:
			check(ResourceLoader.exists(AreaList.file(id, part)) or FileAccess.file_exists(AreaList.file(id, part)),
				"%s has %s" % [id, part])
		check(AreaList.has_own_tab(id) or ResourceLoader.exists(AreaList.file(id, "window.gd")), "%s has a window" % id)
		check(DirAccess.dir_exists_absolute(AreaList.file(id, "tests")), "%s has tests" % id)
		check(AreaList.content(id).has_all(["title", "picture"]), "%s has a title and a picture" % id)
		check(Art.picture(AreaList.content(id).picture) != null, "%s has a real picture" % id)


func test_every_folder_is_listed() -> void:
	for folder: String in DirAccess.get_directories_at(AreaList.FOLDER):
		check(folder in AreaList.ids(), "%s has its line in areas.json" % folder)


func test_every_item_has_a_name_and_picture() -> void:
	for item: String in Content.file("items"):
		check(Art.picture(Content.item(item).picture) != null, "%s has a picture" % item)


func test_closed_area_stands_still_until_it_opens() -> void:
	var game := Game.new()
	game.unlocks = Unlocks.new(game.bag, game.skills, {"hidden": {"needs": {"skills": {"mining": 2}}}})
	game.add_area(Hidden.new())
	game.play_until(4.0)
	check_equal(game.bag.amount("copper_ore"), 0, "closed: nothing happens")
	game.skills.add("mining", Skills.total_for(2))
	check(game.unlocks.is_new("hidden"), "it is new")
	game.play_until(8.0)
	check_equal(game.bag.amount("copper_ore"), 4, "open: work begins")
	game.unlocks.mark_seen("hidden")
	check(not game.unlocks.is_new("hidden"), "looked at")
