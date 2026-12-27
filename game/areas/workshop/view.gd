class_name WorkshopView
extends AreaView
## The Workshop on the screen: the side for metal, and to the right of it the side for wood. Swipe to go there, and tap a
## thing to use it.

const BACK_SHADER := preload("res://assets/shaders/mine_back.gdshader")
const MOST_LIGHTS := 16
const GOLD_COLOR := Color(1.0, 0.85, 0.35)
const BAR_SIZE := Vector2(34, 5)
const BAR_COLOR := Color("fee761")
const LIFT_FOR := 2.4
const HOT := Color("f77622")
## So your finger doesn't have to be exact, in art pixels.
const ROOM := 14.0

## Slides to the other side when you let go after pulling this far, in art pixels.
const ENOUGH := 24.0
const SLIDE := 9.0
const EDGE := 44.0

var _room: WorkshopRoom
var _wood: WorkshopWoodSide
## How far you look to the right, in art pixels.
var _scroll := 0.0
var _is_at_wood := false
var _pulled := 0.0
var _still_for := 0.0
var _saws_in := 0.0
var _smith := WorkshopSmith.new()
var _drill: MineDrill
var _sparks := WorkshopSparks.new()
var _back := Node2D.new()
var _front := Node2D.new()
var _hand := MineHand.new()
var _time := 0.0
## What you hold over your head, and for how long already.
var _lifted: Texture2D
var _lifted_for := LIFT_FOR
var _was_placed := false


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_room = WorkshopRoom.new(rules)
	_wood = WorkshopWoodSide.new(rules)
	_drill = Session.game.area("mine").drill
	_smith.dress(rules.gear)
	rules.gear.changed.connect(func() -> void: _smith.dress(rules.gear))
	_back.material = ShaderMaterial.new()
	_back.material.shader = BACK_SHADER
	view.add_world(_back)
	view.add_world(_front)
	_back.draw.connect(func() -> void: _room.draw_back(_back))
	_front.draw.connect(_draw_front)
	_smith.struck.connect(_on_struck)
	rules.furnace.made.connect(_on_bar_made)
	rules.sawmill.made.connect(_on_sawn)
	rules.sawmill.built.connect(func() -> void:
		if is_visible_in_tree():
			Sounds.play("bonus")
			_sparks.burst(_wood.saw(), 26, 130.0, WorkshopWoodSide.DUST)
		noted.emit("The Sawmill is ready!"))
	rules.finished.connect(func(id: String) -> void: noted.emit("%s is ready!" % rules.gear_data(id).name))


## You look at the other side.
func go_to_side(is_wood: bool) -> void:
	_is_at_wood = is_wood and rules.sawmill.has_place()
	rules.sawmill.is_watched = _is_at_wood


func _pull(pixels: Vector2) -> void:
	if not _drag.is_held():
		_drag.stop()  # it slides to a side by itself
	elif rules.sawmill.has_place():
		_scroll = clampf(_scroll - pixels.x, 0.0, WorkshopWoodSide.AWAY)
		_pulled -= pixels.x
		_still_for = 0.0
		if absf(_pulled) > ENOUGH:
			go_to_side(_pulled > 0.0)
			_pulled = 0.0


func _fit_world(world_size: Vector2i) -> void:
	_room.extra = WorkshopWoodSide.AWAY if rules.sawmill.has_place() else 0.0
	_room.fit(world_size)
	_smith.feet.y = _room.floor_y
	_wood.middle = _room.middle + WorkshopWoodSide.AWAY
	_wood.floor_y = _room.floor_y
	if not _was_placed or not is_visible_in_tree():
		_smith.put(Vector2(_room.middle + WorkshopRoom.IDLE, _room.floor_y))
		_was_placed = true
	_back.queue_redraw()


func _tap(on_screen: Vector2i) -> void:
	if rules.sawmill.has_place() and (on_screen.x < EDGE if _is_at_wood else on_screen.x > view.world_size().x - EDGE) and absf(on_screen.y - _sign_y()) < 24.0:
		go_to_side(not _is_at_wood)
		Sounds.play("pick")
		return
	var at := on_screen + Vector2i(roundi(_scroll), 0)
	if _is_at_wood:
		if _wood.mill_box().grow(ROOM).has_point(at) and not rules.sawmill.is_building():
			window_wanted.emit(StationWindow.new(rules, rules.sawmill, "Sawmill", "Take the wood out", pixel) if rules.sawmill.is_built() else BuildWindow.new(rules, pixel))
		return
	if _drill.is_yours() and _room.drill_box().grow(6.0).has_point(at):
		window_wanted.emit(DrillWindow.new(Session.game.area("mine"), pixel))
	elif _box_of_anvil().grow(ROOM).has_point(at):
		if rules.is_ready():
			_take()
		else:
			window_wanted.emit(AnvilWindow.new(rules, pixel))
	elif _room.furnace_box().grow(ROOM).has_point(at):
		window_wanted.emit(StationWindow.new(rules, rules.furnace, "Furnace", "Take the ore out", pixel))


func _box_of_anvil() -> Rect2:
	var top := _room.anvil_top() - Vector2(16.0, 24.0)
	return Rect2(top, Vector2(32.0, _room.floor_y - top.y))


func _process(delta: float) -> void:
	super(delta)
	_time = fmod(_time + delta, 600.0)
	_lifted_for += delta
	_room.heat = move_toward(_room.heat, 1.0 if rules.furnace.is_busy() else 0.0, delta * 1.5)
	_slide(delta)
	_smith.hammers = rules.sawmill.is_building() if _is_at_wood else rules.is_forging()
	if _lifted_for >= LIFT_FOR:
		_choose_place()
	_smith.pass_time(delta, 2.5 if absf(_smith.feet.x - _scroll - _room.middle) > 100.0 else 1.0)
	_saw(delta)
	_sparks.pass_time(delta)
	if rules.furnace.is_busy() and randf() < delta * 3.0:
		_sparks.burst(_room.fire() - Vector2(randf_range(-6.0, 6.0), 4.0), 1, 45.0)
	_hand.pass_time(delta)
	_light()
	_front.queue_redraw()


func _slide(delta: float) -> void:
	_still_for += delta
	if _still_for > 0.05:
		_pulled = 0.0
		_scroll = lerpf(_scroll, WorkshopWoodSide.AWAY if _is_at_wood else 0.0, 1.0 - exp(-SLIDE * delta))
	if _room.extra == 0.0 and rules.sawmill.has_place():
		_fit_world(view.world_size())
	var corner := Vector2(-roundf(_scroll), 0.0)
	_back.position = corner
	_front.position = corner
	_back.material.set_shader_parameter("scroll", -corner)


## Sawdust and its sound, while you look at it.
func _saw(delta: float) -> void:
	if not rules.sawmill.is_busy() or not _is_at_wood:
		_saws_in = 0.0
		return
	if randf() < delta * 14.0:
		_sparks.burst(_wood.saw(), 1, 70.0, WorkshopWoodSide.DUST)
	_saws_in -= delta
	if _saws_in <= 0.0 and rules.sawmill.share() > 0.2 and rules.sawmill.share() < 0.8:
		_saws_in = 2.6
		Sounds.play("saw", 0.35)


## At the Anvil while something is forged, by the fire while it burns, or in between.
func _choose_place() -> void:
	if _is_at_wood:
		_smith.go_to(_wood.middle + WorkshopWoodSide.IDLE, false)
	elif rules.is_forging():
		_smith.go_to(_room.middle + WorkshopRoom.ANVIL - 23.0, true)
	elif rules.furnace.is_busy():
		_smith.go_to(_room.middle + WorkshopRoom.FURNACE + 37.0, false)
	else:
		_smith.go_to(_room.middle + WorkshopRoom.IDLE, true)


func _light() -> void:
	var lights: PackedVector2Array = [_room.lantern() + Vector2(0.0, 8.0)]
	if _room.extra > 0.0:
		lights.append(lights[0] + Vector2(_room.extra, 0.0))
	if _room.heat > 0.3:
		lights.append(_room.fire())
	if rules.is_forging():
		lights.append(_room.anvil_top())
	var count := lights.size()
	lights.resize(MOST_LIGHTS)
	_back.material.set_shader_parameter("lights", lights)
	_back.material.set_shader_parameter("light_count", count)


func _take() -> void:
	var taken: String = rules.take()
	_lifted = GearPicture.of(taken)
	_lifted_for = 0.0
	_smith.go_to(_smith.feet.x, true)
	Sounds.play("bonus")
	Input.vibrate_handheld(120)
	_sparks.burst(_room.anvil_top(), 24, 130.0)
	_sparks.say(_smith.feet - Vector2(0.0, 56.0), rules.gear_data(taken).name, GOLD_COLOR)
	match rules.gear_data(taken).kind:
		"workers":
			noted.emit("Give it to a Worker!")
		"drill":
			noted.emit("Now it needs a rider!" if taken == MineDrill.GEAR else "The Drill has it now!")
		"mine":
			noted.emit("Use it in the mine!" if rules.gear_data(taken).has("is_item") else "%s: yours!" % rules.gear_data(taken).name)
		_:
			noted.emit("%s: yours!" % rules.gear_data(taken).name)


func _on_struck() -> void:
	if is_visible_in_tree() and _is_at_wood:
		Sounds.play("chop", 0.6)
		_sparks.burst(_wood.saw() + Vector2(24.0, 12.0), 7, 90.0, WorkshopWoodSide.DUST)
	elif is_visible_in_tree():
		Sounds.play("hit_metal", 0.5)
		_sparks.burst(_room.anvil_top(), 9, 110.0)


func _on_bar_made(bar: String) -> void:
	if is_visible_in_tree():
		Sounds.play("pick")
		_sparks.burst(_room.fire(), 6, 80.0)
		_sparks.say(Vector2(_room.middle + WorkshopRoom.BARS, _room.floor_y - 20.0), "+1", GOLD_COLOR, Art.picture(Content.item(bar).picture))


func _on_sawn(item: String) -> void:
	if is_visible_in_tree() and _is_at_wood:
		Sounds.play("pick")
		_sparks.say(Vector2(_wood.middle + WorkshopWoodSide.PILE + 16.0, _room.floor_y - 30.0), "+1", GOLD_COLOR, Art.picture(Content.item(item).picture))


func _draw_front() -> void:
	_room.draw_things(_front, _time)
	_wood.draw(_front, _time)
	if _drill.is_yours():
		_room.draw_drill(_front, _drill, _time)
	_draw_on_anvil()
	_smith.draw(_front, _room.floor_y)
	_sparks.draw(_front)
	_draw_signs()
	_draw_lifted()


## Hot metal that slowly gets its shape, or what is ready.
func _draw_on_anvil() -> void:
	var at := _room.anvil_top()
	if rules.is_forging():
		var long := roundf(lerpf(8.0, 16.0, rules.gear_share()))
		_front.draw_rect(Rect2(at + Vector2(-long / 2.0 - 1.0, -5.0), Vector2(long + 2.0, 5.0)), Color.BLACK)
		_front.draw_rect(Rect2(at + Vector2(-long / 2.0, -4.0), Vector2(long, 3.0)), HOT if fmod(_time, 0.5) < 0.3 else HOT.lightened(0.25))
	elif rules.is_ready():
		var picture := GearPicture.of(rules.forging())
		var up := roundf(sin(_time * 3.5) * 2.0) + 4.0
		_draw_rays(at - Vector2(0.0, up + picture.get_height() / 2.0), 13.0)
		_front.draw_texture(picture, (at - Vector2(picture.get_width() / 2.0, picture.get_height() + up)).round())


func _draw_rays(at: Vector2, away: float) -> void:
	for number: int in 8:
		var way := Vector2.from_angle(number * TAU / 8.0 + _time * 1.2)
		_front.draw_line((at + way * away).round(), (at + way * (away + 5.0 + 2.0 * sin(_time * 9.0 + number))).round(), GOLD_COLOR, 1.0)


## What is going on, over the Furnace and the Anvil.
func _draw_signs() -> void:
	var over_fire := Vector2(_room.middle + WorkshopRoom.FURNACE, _room.furnace_box().position.y - 10.0)
	if rules.furnace.is_busy():
		_draw_sign(over_fire, Art.picture(Content.item(rules.furnace.making()).picture), "x%d" % rules.furnace.left(), rules.furnace.share())
	else:
		_draw_word(over_fire, "Furnace")
	var over_anvil := _room.anvil_top() - Vector2(0.0, 40.0)
	if rules.is_forging():
		_draw_sign(over_anvil, null, NumberText.clock(rules.forges_for()), rules.gear_share())
	elif rules.is_ready():
		_draw_word(over_anvil, "Take it!")
	else:
		_draw_word(over_anvil + Vector2(0.0, 24.0), "Anvil")
	if rules.sawmill.has_place():
		_draw_wood_signs()
	if rules.is_ready():
		_hand.draw(_front, _room.anvil_top() + Vector2(4.0, 4.0))
	elif not rules.furnace.was_used() and _lifted_for >= LIFT_FOR:
		_hand.draw(_front, _room.fire() - Vector2(0.0, 6.0))


func _sign_y() -> float:
	return _room.floor_y - 60.0


## Over the Sawmill, and an arrow to the side you don't see.
func _draw_wood_signs() -> void:
	var mill: WorkshopSawmill = rules.sawmill
	var over := Vector2(_wood.middle + WorkshopWoodSide.MILL, _wood.mill_box().position.y - 12.0)
	if mill.is_busy():
		_draw_sign(over, Art.picture(Content.item(mill.making()).picture), "x%d" % mill.left(), mill.share())
	elif mill.is_building():
		_draw_sign(over, null, "Building", mill.built_share())
	else:
		_draw_word(over, "Sawmill" if mill.is_built() else "Build here")
	_draw_way_over()


## A small sign on the edge of the screen: what is on the other side.
func _draw_way_over() -> void:
	var way := -1.0 if _is_at_wood else 1.0
	var picture := Art.picture("anvil" if _is_at_wood else "prof_sawmill")
	var plate := Rect2(0.0, _sign_y() - 17.0, picture.get_width() + 14.0, 23.0)
	plate.position.x = roundf(_scroll) + (2.0 if _is_at_wood else view.world_size().x - plate.size.x - 2.0)
	_front.draw_rect(plate.grow_individual(-1.0, 0.0, -1.0, 0.0), Color.BLACK)
	_front.draw_rect(plate.grow_individual(0.0, -1.0, 0.0, -1.0), Color.BLACK)
	_front.draw_rect(plate.grow(-1.0), Color("333941"))
	var middle := plate.get_center().round()
	_front.draw_texture(picture, (middle - picture.get_size() / 2.0 - Vector2(way * 4.0, 0.0)).round())
	var tip := Vector2(plate.end.x - 4.0 if way > 0.0 else plate.position.x + 3.0, middle.y) + Vector2(way * roundf(0.5 + 0.5 * sin(_time * 4.0)), 0.0)
	for step: int in 4:  # an arrow
		_front.draw_rect(Rect2(tip.x - way * step, tip.y - step, 1.0, 1.0 + 2.0 * step), GOLD_COLOR)
	if not _is_at_wood and rules.sawmill.can_build():
		_front.draw_rect(Rect2(plate.position + Vector2(-2.0, -2.0), Vector2(5.0, 5.0)), Color(0.9, 0.2, 0.2))


func _draw_word(at: Vector2, text: String) -> void:
	WorkshopSparks.write(_front, (at - Vector2(WorkshopSparks.width_of(text) / 2.0, 0.0)).round(), text, PixelTheme.TEXT_COLOR)


func _draw_sign(at: Vector2, picture: Texture2D, text: String, share: float) -> void:
	var wide := WorkshopSparks.width_of(text) + (picture.get_width() + 3.0 if picture else 0.0)
	var left := roundf(at.x - wide / 2.0)
	if picture:
		_front.draw_texture(picture, Vector2(left, at.y - 9.0))
		left += picture.get_width() + 3.0
	WorkshopSparks.write(_front, Vector2(left, at.y - 1.0), text, PixelTheme.TEXT_COLOR)
	var bar := Rect2((at + Vector2(-BAR_SIZE.x / 2.0, 2.0)).round(), BAR_SIZE)
	_front.draw_rect(bar.grow(1.0), Color.BLACK)
	_front.draw_rect(bar, Color("333941"))
	_front.draw_rect(Rect2(bar.position, Vector2(roundf(BAR_SIZE.x * share), BAR_SIZE.y)), BAR_COLOR)


func _draw_lifted() -> void:
	if _lifted_for >= LIFT_FOR:
		return
	var rise := 16.0 * (1.0 - pow(1.0 - minf(1.0, _lifted_for / 0.25), 3.0))
	var at := (_smith.feet - Vector2(0.0, 20.0 + rise)).round()
	_draw_rays(at, 14.0)
	_front.draw_texture(_lifted, (at - _lifted.get_size() / 2.0).round())
