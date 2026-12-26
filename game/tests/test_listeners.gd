extends TestCase
## A view that goes away takes everything with it, so no sound plays twice after you come back.


func test_a_view_stops_listening() -> void:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	for id: String in ["mine", "workshop"]:
		var before := _listeners_of(game)
		for visit: int in 2:
			var view: AreaView = load(AreaList.file(id, "view.gd")).new()
			view.open(game.area(id))
			var part: WeakRef = weakref(view._digger if id == "mine" else view)
			check(id != "mine" or _listeners_of(game) > before, "the mine listens")
			(Engine.get_main_loop() as SceneTree).root.add_child(view)
			await (Engine.get_main_loop() as SceneTree).process_frame
			if view.top_part and view.top_part.get_parent() == null:
				view.top_part.free()
			view.free()
			check_equal(_listeners_of(game), before, "%s: nobody listens after visit %d" % [id, visit + 1])
			check(part.get_ref() == null, "%s: its parts are gone" % id)


func _listeners_of(game: Game) -> int:
	var count := 0
	var mine: MineRules = game.area("mine")
	for object: Object in [game.gear, game.crew, game.book, mine, game.area("workshop"), mine.caves, mine.events, mine.gate, mine.deep_gate,
			mine.boss, mine.wall_boss, mine.helper, mine.drill, mine.slimes, mine.pickaxe]:
		for about: Dictionary in object.get_signal_list():
			count += object.get_signal_connection_list(about.name).size()
	return count
