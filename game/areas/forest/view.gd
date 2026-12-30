class_name ForestView
extends AreaView
## The Forest on the screen. Tap the ground to walk or hold to keep walking, a tree to chop it, and once more while the axe flashes.

## So your finger doesn't have to be exact, in art pixels.
const TREE_BOX := Rect2(-17.0, -54.0, 34.0, 60.0)
const FALLEN_BOX := Rect2(-38.0, -36.0, 76.0, 44.0)
const ROOM := 5.0
## While you chop, a tap this close to you is for the beat.
const BEAT_ROOM := 46.0
const GOOD := Color("ffd23f")
const BIG := Color("ff9d3f")
const PLAIN := Color.WHITE
const EARLY := Color("aab4c8")
const BAR := Vector2(24, 3)
const BAR_FOR := 2.5
const FOLLOWS_EACH := 0.2  # seconds between looking where your finger is
const EDGE := 4  # art pixels
const HAMMERS_EACH := 0.45  # seconds

var _you: ForestYou
var _world: ForestWorld
var _effects: ForestEffects
var _over := Node2D.new()
var _axe := TabButton.new("Axe", "axe")
var _bag := TabButton.new("Bag", "tab_inventory", Rect2i(5, 5, 26, 23))
var _shakes_for := 9.0
var _shakes := 0.0
## Seconds since each tree was hit, for the bar over it.
var _hit_for: Array[float] = []
var _is_good := false
## Who hit each tree last: a Worker, or null for you.
var _last_by: Array[Worker] = []
## Your finger is down on the ground: you walk to it.
var _is_held := false
var _finger := Vector2.ZERO
var _follows_in := 0.0
## The building you walk to, to look at it, or "".
var _visits := ""
var _hammers_in := 0.0


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_you = ForestYou.new(rules)
	_world = ForestWorld.new(rules, _you)
	_effects = ForestEffects.new(_world)
	_hit_for.resize(rules.trees.size())
	_hit_for.fill(BAR_FOR)
	_last_by.resize(rules.trees.size())
	view.add_world(_world)
	var layer := CanvasLayer.new()
	layer.add_child(_over)
	view.add_world(layer)
	_over.draw.connect(_draw_over)
	rules.hit.connect(_on_hit)
	rules.felled.connect(_on_felled)
	rules.path_opened.connect(_on_path_opened)
	rules.built.connect(_on_built)
	rules.gear.changed.connect(func() -> void:
		_world.dress()
		_world.take_sled()
		_show_axe())
	_show_axe()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and _world.sled:
			_world.sled.unload())
	_you.swing.struck.connect(func(_times: float, is_good: bool, _is_big: bool) -> void: _is_good = is_good)
	_you.swing.too_early.connect(func() -> void: _effects.say(_you.at, 30.0, "Too early", EARLY))
	_world.hit_ground.connect(_on_hit_ground)
	_world.broke.connect(_on_broke)
	_effects.log_came.connect(func(from: Vector2) -> void: _play("pick", from, 0.7))
	for button: TabButton in [_bag, _axe]:
		button.size_flags_horizontal = Control.SIZE_FILL
		add_child(button)
	_bag.pressed.connect(bag_wanted.emit)
	_axe.pressed.connect(func() -> void: window_wanted.emit(ForestWindow.new(rules, pixel)))


func _show_axe() -> void:
	_axe.set_picture(rules.axe.picture())


func _fit_world(world_size: Vector2i) -> void:
	_world.camera.fit(world_size)
	for button: TabButton in [_bag, _axe]:
		button.fit(pixel)
	_bag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, EDGE * pixel)
	_axe.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, EDGE * pixel)


## The beat needs your finger at once, so this doesn't wait until you let go.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_is_held = false
		if button.pressed:
			_touch(button.position / pixel)
	elif event is InputEventMouseMotion:
		_finger = (event as InputEventMouseMotion).position / pixel


func _touch(at: Vector2) -> void:
	var tree := _tree_at(at)
	var building := _building_at(at)
	_visits = ""
	if _you.is_chopping and (tree == _you.tree or (tree == ForestYou.NONE and at.distance_to(_world.on_screen(_you.at) - Vector2(0.0, 10.0)) < BEAT_ROOM)):
		_you.swing.tap()
	elif building != "" and (tree == ForestYou.NONE or rules.trees[tree].foot.y < ForestCamp.place(building).y):
		_visits = building
		_you.walk_to(ForestCamp.door(building))
		_effects.show_goal(ForestCamp.door(building))
	elif tree != ForestYou.NONE:
		_you.go_chop(tree)
		_effects.show_goal(rules.trees[tree].foot)
		if not rules.can_chop(tree):
			_effects.say(rules.trees[tree].foot, 50.0, "Woodcutting %d first" % rules.trees[tree].level, EARLY)
	else:
		_you.walk_to(_world.on_ground(at))
		_effects.show_goal(_you.goal())
		_is_held = true
		_finger = at
		_follows_in = FOLLOWS_EACH * 1.5


## The tree under your finger, the one in front first.
func _tree_at(at: Vector2) -> int:
	var found := ForestYou.NONE
	for number: int in rules.trees.size():
		if not rules.is_standing(number):
			continue
		var foot := _world.on_screen(rules.trees[number].foot)
		var box := FALLEN_BOX if rules.is_fallen(number) else TREE_BOX
		if Rect2(box.position + foot, box.size).grow(ROOM).has_point(at) \
				and (found == ForestYou.NONE or rules.trees[number].foot.y > rules.trees[found].foot.y):
			found = number
	return found


func _building_at(at: Vector2) -> String:
	for id: String in Base.ids():
		var box := _world.camp.box(id)
		if Rect2(box.position + _world.on_screen(ForestCamp.place(id)), box.size).grow(ROOM).has_point(at):
			return id
	return ""


## Its window opens once you are there.
func _visit() -> void:
	if _visits != "" and not _you.is_walking():
		var id := _visits
		_visits = ""
		if not rules.base.is_building(id):
			window_wanted.emit(BaseWindow.new(rules, id, pixel))


## Dust and hammering while something is built.
func _hammer(delta: float) -> void:
	_hammers_in -= delta
	if _hammers_in > 0.0:
		return
	_hammers_in = HAMMERS_EACH
	for id: String in Base.ids():
		if rules.base.is_building(id):
			var foot := ForestCamp.place(id) + Vector2(randf_range(-1.8, 1.8), 0.1)
			_effects.chips(foot, -1 if randf() < 0.5 else 1, 5)
			_play("chop", foot, 0.6)


func _on_built(id: String) -> void:
	if not is_visible_in_tree():
		return
	var foot := ForestCamp.place(id)
	Sounds.play("bonus")
	Input.vibrate_handheld(120)
	_shake(2.0)
	for side: int in [-1, 1]:
		_effects.chips(foot + Vector2(side * 1.4, 0.2), side, 12)
	_effects.say(foot, _world.camp.high(id) + 8.0, "%s, level %d!" % [Base.data(id).name, rules.base.level(id)], GOOD)


## Nobody has to leave a tree to you any more.
func _exit_tree() -> void:
	rules.your_tree = ForestYou.NONE


func _process(delta: float) -> void:
	if is_covered:
		return
	_follow_finger(delta)
	_you.pass_time(delta)
	_visit()
	_hammer(delta)
	_world.pass_time(delta)
	_effects.pass_time(delta)
	for number: int in _hit_for.size():
		_hit_for[number] += delta
	_shakes_for += delta
	_world.camera.h_offset = roundf(randf_range(-_shakes, _shakes)) / 16.0 if _shakes_for < 0.18 else 0.0
	_bag.visible = rules.bag.was_used()
	_bag.show_dot(rules.bag.has_new())
	_axe.show_dot(rules.axe.can_sharpen() and rules.bag.amount(Bag.GOLD) >= rules.axe.cost())
	_over.queue_redraw()


func _follow_finger(delta: float) -> void:
	_follows_in -= delta
	if _is_held and _follows_in <= 0.0:
		_follows_in = FOLLOWS_EACH
		_you.walk_to(_world.on_ground(_finger))


func _draw_over() -> void:
	for number: int in rules.trees.size():
		if rules.is_fallen(number) and rules.is_standing(number) and not rules.can_chop(number):
			_effects.draw_text(_over, _world.on_screen(rules.trees[number].foot) - Vector2(0.0, 40.0), "Level %d" % rules.trees[number].level, PLAIN)
		if rules.is_standing(number) and _hit_for[number] < BAR_FOR:
			var at := (_world.on_screen(rules.trees[number].foot) - Vector2(BAR.x / 2.0, 44.0 if rules.is_fallen(number) else 62.0)).round()
			_over.draw_rect(Rect2(at - Vector2.ONE, BAR + Vector2(2, 2)), Color.BLACK)
			_over.draw_rect(Rect2(at, Vector2(ceilf(BAR.x * rules.health_share(number)), BAR.y)), GOOD)
	_draw_camp()
	_effects.draw(_over)
	_world.crew.draw_signs(_over, _world)
	if _you.is_chopping:
		_draw_row()


## Over a sign, a building in the making, and one you can make bigger.
func _draw_camp() -> void:
	for id: String in Base.ids():
		var at := _world.on_screen(ForestCamp.place(id)) - Vector2(0.0, _world.camp.high(id) + 4.0)
		if rules.base.is_building(id):
			var bar := Rect2((at - Vector2(BAR.x / 2.0, 0.0)).round(), BAR)
			_over.draw_rect(bar.grow(1.0), Color.BLACK)
			_over.draw_rect(Rect2(bar.position, Vector2(ceilf(BAR.x * rules.base.built_share(id)), BAR.y)), GOOD)
		elif rules.base.level(id) == 0:
			_effects.draw_text(_over, at, Base.data(id).name, GOOD if rules.base.can_build(id) else PLAIN)
		elif id == Base.BARRACKS and rules.tickets.count > 0:
			var count: int = rules.tickets.count
			_effects.draw_text(_over, at, "%d ticket%s" % [count, "" if count == 1 else "s"], GOOD)
		elif rules.base.can_build(id) or (id == Base.BARRACKS and rules.can_ask()):
			_over.draw_rect(Rect2(at.round() - Vector2(3, 3), Vector2(6, 6)), Color.BLACK)
			_over.draw_rect(Rect2(at.round() - Vector2(2, 2), Vector2(4, 4)), Color("e43b44"))


## One dot over your head for every good hit in a row.
func _draw_row() -> void:
	var most := int(AreaList.content("forest").swing.row)
	if _you.swing.row == 0:
		return
	var at := (_world.on_screen(_you.at) - Vector2(most * 2.5, 34.0)).round()
	for number: int in most:
		_over.draw_rect(Rect2(at + Vector2(number * 5.0 - 1.0, -1.0), Vector2(5, 5)), Color.BLACK)
		_over.draw_rect(Rect2(at + Vector2(number * 5.0, 0.0), Vector2(3, 3)),
			(BIG if number == most - 1 else GOOD) if number < _you.swing.row else Color("3a4658"))


## Quiet, or not at all when it happens where you can't see it.
func _play(sound: String, place: Vector2, loud: float) -> void:
	if Rect2(Vector2.ZERO, _over.get_viewport_rect().size).grow(30.0).has_point(_world.on_screen(place)):
		Sounds.play(sound, loud)


func _shake(pixels: float) -> void:
	_shakes = pixels
	_shakes_for = 0.0


func _on_hit(what: Dictionary) -> void:
	_hit_for[what.tree] = 0.0
	_last_by[what.tree] = what.by
	var foot: Vector2 = rules.trees[what.tree].foot
	var side := 1 if foot.x >= what.from.x else -1
	if what.by:
		_effects.leaves(rules.tree_data(what.tree), foot, 40.0, 12.0, 2)
		_effects.chips(foot, side, 2)
		_play("chop", foot, 0.35)
		return
	_effects.leaves(rules.tree_data(what.tree), foot, 14.0 if rules.is_fallen(what.tree) else 40.0, 12.0, 8 if what.is_big else 4 if _is_good else 2)
	if what.is_beside:
		return
	_effects.chips(foot, side, 9 if what.is_big else 6 if _is_good else 3)
	Sounds.play("chop_big" if what.is_big else "chop_good" if _is_good else "chop")
	if what.is_big:
		_effects.say(foot, 50.0, "Big swing!", BIG)
		_shake(3.0)
		Input.vibrate_handheld(90)
	elif _is_good:
		_effects.say(foot, 50.0, "Good!" if _you.swing.row < 3 else "Great!", GOOD)
		_shake(1.0)
		Input.vibrate_handheld(35)


func _on_felled(tree: int, _logs: int) -> void:
	if not rules.is_fallen(tree):
		_play("timber", rules.trees[tree].foot, 1.0 if _last_by[tree] == null else 0.4)


func _on_path_opened(tree: int) -> void:
	Sounds.play("tree_falls")
	Input.vibrate_handheld(120)
	_shake(3.0)
	_effects.leaves(rules.tree_data(tree), rules.trees[tree].foot, 10.0, 24.0, 24)
	_effects.say(_you.at, 58.0, "The path is open!", GOOD)


func _on_hit_ground(tree: int, side: int) -> void:
	_play("tree_falls", rules.trees[tree].foot, 1.0 if _last_by[tree] == null else 0.4)
	if _last_by[tree] == null:
		Input.vibrate_handheld(120)
		_shake(3.0)
	_effects.leaves(rules.tree_data(tree), rules.trees[tree].foot + Vector2(side * 2.2, 0.0), 6.0, 18.0, 18)


func _on_broke(tree: int, side: int) -> void:
	_play("break", rules.trees[tree].foot, 0.6 if _last_by[tree] == null else 0.3)
	var by := _last_by[tree]
	var log_picture: String = Content.item(rules.tree_data(tree).log).picture
	var logs := int(rules.tree_data(tree).logs)
	var to := func() -> Vector2: return _you.at if by == null else rules.helpers.shown(by).at
	if by == null and _world.sled:
		to = func() -> Vector2: return _world.sled.at
		logs += 0 if rules.is_fallen(tree) else rules.axe.extra_logs()
		get_tree().create_timer(ForestEffects.LOG_LIES + ForestEffects.LOG_SLIDES).timeout.connect(func() -> void:
			for number: int in logs:
				_world.sled.load_log(log_picture))
	_effects.drop_logs(log_picture, to, rules.trees[tree].foot, side, logs)
	_effects.say(rules.trees[tree].foot + Vector2(side * 1.4, 0.0), 22.0, "+%d %s" % [logs, "logs" if logs > 1 else "log"], PLAIN)
