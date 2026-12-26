class_name MineView
extends MineStage
## The mine on the screen: hold or tap anywhere to dig, flick for a power move, drag slowly to look around.

## While holding, you jump for a high block this long before the next hit, so it stays steady.
const JUMP_EARLY := 0.16
const FOUND_COLOR := Color(0.949, 0.788, 0.298)

## The block your Worker is working on. They choose it themselves.
var _block := MineRules.NOWHERE
## The next hit to do: {block, wait}. {} for none.
var _next: Dictionary = {}
var _rest := 0.0  # until you can hit again
var _told_iron := false
var _had := 0  # charges, a moment ago


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_falls.landed.connect(_on_landed)
	_loot.picked.connect(_on_picked)
	_strikes.struck.connect(func(result: Dictionary) -> void:
		_wall.redraw()
		_helper.dodge(result))
	_strikes.struck_small.connect(func(block: Vector2i) -> void: _dig_soon(block, rules.tap_seconds()))
	for part: Variant in [_strikes, _hits, _helper]:
		part.found.connect(func(hit: Dictionary) -> void: _cave.lift(hit.find, hit.full))
	_cave.joined.connect(_helper.join)
	_cave.choice_wanted.connect(func() -> void:
		var window := ChooseWindow.new(_cave.trapped(), pixel)
		window.chosen.connect(_cave.choose)
		window.closed.connect(func() -> void: _cave.is_choosing = false)
		window_wanted.emit(window))
	_deep.noted.connect(noted.emit)
	_door.entered.connect(_open_vault)
	for part: Variant in [_strikes, _hits, _cave, _event, _door, _first_boss, _wall_boss, _gate, _deep_gate]:
		part.shaken.connect(_shake_by)
		if part not in [_strikes, _hits]:
			part.noted.connect(noted.emit)
	for boss: MineBossShow in [_first_boss, _wall_boss]:
		boss.window_wanted.connect(window_wanted.emit)
		boss.moved.connect(func() -> void:
			_wall.redraw()
			_camera.top = _camera_goal())
		_finger.pressed.connect(boss.press)
	_night.opened.connect(func() -> void: night_opened.emit())
	_slimes.noted.connect(noted.emit)
	_arm.noted.connect(noted.emit)
	_had = rules.charges.count()
	_finger.tapped.connect(_on_tapped)
	_finger.pressed.connect(_door.press)
	_finger.let_go.connect(_tap_door)
	_finger.flicked.connect(_on_flicked)
	_buttons.bag_pressed.connect(bag_wanted.emit)
	_buttons.pickaxe_pressed.connect(func() -> void: window_wanted.emit(PickaxeWindow.new(rules, pixel)))
	_blast.shaken.connect(_shake_by)
	_blast.struck.connect(func(result: Dictionary) -> void:
		_wall.redraw()
		_helper.dodge(result))
	_blast.thrown.connect(func() -> void:
		_block = MineRules.NOWHERE
		_next = {}
		_camera.look_back())
	_drill.pressed.connect(func() -> void: window_wanted.emit(DrillWindow.new(rules, pixel)))
	top_part.pressed.connect(func() -> void: window_wanted.emit(GateWindow.new(rules, pixel)))
	_waiting.pressed.connect(func() -> void: window_wanted.emit(WaitingWindow.new(rules, pixel)))
	rules.fell.connect(_on_fell)
	rules.floor_cracked.connect(_on_floor_cracked)
	rules.floor_opened.connect(_on_floor_opened)
	_digger.landed.connect(_on_dropped)


## Behind another tab your Worker digs on. When you come back, everything is already in its place.
func _notification(what: int) -> void:
	if rules == null or what not in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_EXIT_TREE]:
		return
	rules.is_paused = rules.is_paused and what != NOTIFICATION_EXIT_TREE
	var is_shown := visible and what != NOTIFICATION_EXIT_TREE
	rules.arm.watch(is_shown)
	for part: Variant in [_helper, _slimes, _water]:
		part.show_now(is_shown)
	if not is_shown:
		_blast.forget()
	if is_shown:
		_settle()


## Everything may be somewhere else now, so it goes there at once.
func _settle() -> void:
	_falls.forget()
	_digger.settle_now()
	_camera.top = _camera_goal()
	_wall.redraw()


## You know what happened, so the mine goes on.
func end_night() -> void:
	_night.is_told = false


## You were away. Your Worker waits for you on a pile of what came in.
func show_night(items: Dictionary, seconds: float) -> void:
	_block = MineRules.NOWHERE
	_next = {}
	_night.start(items, seconds)
	if not _cave.is_active() and not _boss.is_active():
		_settle()


func _gui_input(event: InputEvent) -> void:
	_camera.read(event)
	_finger.read(event, pixel)
	var motion := event as InputEventMouseMotion
	if motion and _finger.state != MineFinger.State.UP:
		_deep.bats.swipe((motion.position - motion.relative) / pixel, motion.position / pixel)


func _on_tapped() -> void:
	if _night.is_active():
		_night.open()
		return
	if _boss.is_active():
		_boss.tap()
		return
	if _door.is_active():
		_tap_door()
		return
	if _cave.is_active():
		_cave.tap(_finger_place())
	elif not _deep.bats.swipe(_finger.at / pixel, _finger.at / pixel) and not _slimes.tap(_finger_place()):
		_want(rules.tap_seconds())


func _tap_door() -> void:
	_door.tap(_finger_place())


## Your finger, in art pixels of the mine.
func _finger_place() -> Vector2:
	return _finger.at / pixel + Vector2(_corner())


func _open_vault() -> void:
	var vault := VaultWindow.new(rules, pixel)
	vault.closed.connect(_door.come_out)
	window_wanted.emit(vault)


func _on_flicked(way: Vector2i, from: Vector2) -> void:
	if _boss.is_active():
		_boss.flick(way)
		return
	if _door.is_active() or _night.is_active() or _blast.is_active():
		return
	if _cave.is_active():
		_cave.flick(way)
		return
	if _deep.bats.takes_flick():
		return
	_strikes.ask(way, _cell_at(from))
	_block = MineRules.NOWHERE
	_next = {}
	_camera.look_back()


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_finger.pass_time(delta)
	_strikes.pass_time(delta)
	_cave.pass_time(delta)
	_event.pass_time(delta)
	_deep.pass_time(delta)
	_door.pass_time(delta)
	_first_boss.pass_time(delta, is_covered)
	_wall_boss.pass_time(delta, is_covered)
	_gate.pass_time(delta)
	_deep_gate.pass_time(delta)
	_night.pass_time(delta, _cave.is_active() or _boss.is_active() or _door.is_active() or _gate.is_opening())
	_helper.on_pile = _night.height()
	_blast.pass_time(delta)
	rules.is_paused = _night.is_active() or _blast.is_active()
	_helper.pass_time(delta, _boss.is_active())
	_buttons.are_off = _boss.is_active()
	_drill.are_off = _things.are_off
	_things.are_off = _boss.is_active() or _cave.is_active() or _door.is_active() or _gate.is_opening() or _night.is_active()
	var was_on: bool = rules.arm.is_on
	_arm.pass_time(delta, _finger.state, _strikes.is_busy() or _blast.is_active() or _cave.is_active() or _door.is_active() or _boss.is_active() or _gate.is_opening() or _night.is_active())
	if was_on and not rules.arm.is_on:
		_rest = minf(_rest, rules.tap_seconds())  # you take over at once
		_next = {}
	if _next.is_empty() and _rest <= JUMP_EARLY:
		if _finger.state == MineFinger.State.HOLDING and (rules.is_waiting() or not _slimes.hold(_finger_place())):
			_want(rules.hold_seconds())
		elif _arm.wants_hit():
			_want(rules.arm.hit_seconds())
	_dig_when_ready()
	_digger.pass_time(delta)
	_bits.pass_time(delta)
	_falls.pass_time(delta)
	_loot.pass_time(delta, _digger.middle())
	_slimes.pass_time(delta)
	_water.pass_time(delta, _corner().y, _corner().y + view.world_size().y)
	_effects.pass_time(delta)
	_hand.pass_time(delta)
	_camera.pass_time(delta, _camera_goal(), _finger.state, rules.ground.floor_row(), size, pixel, _cave.is_active() or _boss.is_active())
	_wall.look_from(_corner())
	var lights: PackedVector2Array = [_digger.middle()] if _event.is_lit() and _wall_boss.lights.is_lit() else []
	lights.append_array(_cave.lights())
	_wall.light(lights, _event.dark, _wall_boss.lights.gloom)
	_front.queue_redraw()


func _go_to(place: Vector2i) -> void:
	_digger.go_to(rules.digger, place)
	rules.move_to(place)


## Remembers one hit on the next block. Where you touch doesn't matter: your Worker finds the way.
func _want(wait: float) -> void:
	if _cave.is_active():
		_cave.want(wait)
		return
	if _night.is_active():
		_night.open()
		return
	if _strikes.is_busy() or _door.is_active() or _boss.is_active() or _blast.is_active():
		return
	if not rules.can_dig(_block):
		_block = rules.go_on(_block)
	if rules.can_dig(_block):  # else it is still falling into its place, or the room is empty
		_dig_soon(_block, wait)


func _dig_soon(block: Vector2i, wait: float) -> void:
	_block = block
	_next = {"block": block, "wait": wait}
	_camera.look_back()


func _dig_when_ready() -> void:
	if _next.is_empty() or _digger.is_riding() or _cave.is_active():
		return
	var block: Vector2i = _next.block
	if _falls.is_in_the_air(block):
		return
	if not rules.can_dig(block):
		_next = {}
		return
	var stand: Vector2i = rules.stand_for(block)
	if stand != rules.digger:
		_go_to(stand)
		return
	if _rest > 0.0 or not _digger.is_there():
		return
	_rest = _next.wait
	_next = {}
	var picture := MineLook.at(_wall.picture_at(block), block.y)
	var result: Dictionary = rules.dig(block)
	_digger.swing_at(block, stand, MineArmShow.SWING if rules.arm.is_on else MineDigger.SWING)
	_hits.show(block, picture, stand, result)
	_wall.redraw()
	_shows_hand = false
	if not _told_iron and rules.pickaxe.hardness(result.ore) > 1.0:
		_told_iron = true
		noted.emit("Bronze cuts iron faster")
	if rules.charges.count() > _had:
		_hits.play("charge")
	_had = rules.charges.count()


## With you under it, you pop out on top, and go on from there.
func _on_fell(fall: Dictionary) -> void:
	if not visible:
		return
	if not fall.carried:
		if rules.digger.x == fall.column:
			_digger.stop()
		return
	_digger.ride(_falls.height_left.bind(fall.column))
	_bits.ring(fall.from)
	_bits.shatter(rules.digger, MineLook.at("blocks_under_1", rules.digger.y))
	_hits.play("break")
	_block = MineRules.NOWHERE
	_next = {}


## The more blocks came down, the harder it hits.
func _on_landed(count: int, is_first: bool) -> void:
	var strength := clampf(count / 8.0, 0.0, 1.0)
	_hits.play("thud", lerpf(0.55, 1.0, strength) if is_first else 0.4)
	_shake_by(lerpf(2.0, 5.0, strength) if is_first else 1.5, lerpf(0.15, 0.4, strength) if is_first else 0.1)
	if is_first:
		_hits.buzz(roundi(lerpf(35.0, 150.0, strength)))


func _on_picked(item: String) -> void:
	if item == Bag.GOLD:
		_hits.play("coins", 0.4)
		return
	_hits.play("pick")
	_bits.say(_digger.middle() + Vector2(-3.0, -12.0), "+1", FOUND_COLOR)


func _on_floor_cracked() -> void:
	if not visible:
		return
	if _gate.is_opening():
		_go_to(Vector2i(MineRules.START.x, rules.digger.y))
		_gate.start_opening()
		return
	_hits.play("crack")
	_shake_by(2.0, rules.seconds_to_next())


func _on_floor_opened(row: int) -> void:
	if not visible:
		return
	for column: int in MineRules.COLUMNS:
		_bits.shatter(Vector2i(column, row), Art.picture(MineWall.FLOOR_PICTURE))
	_wall.redraw()
	_digger.drop()
	_hits.play("collapse")
	_shake_by(5.0, 0.35)
	_hits.buzz(200)
	var note := _gate.room_note(rules.ground.room_of(row) == rules.gate.room())
	if note == "":
		note = "New: Steady arm. See Pickaxe" if rules.arm.is_new() else "Cleared! %d m" % rules.depth()
	noted.emit(note)


func _on_dropped() -> void:
	_bits.landing(rules.digger, 1.0)
	_hits.play("thud", 0.7)
	_shake_by(3.0, 0.2)


func _shake_by(pixels: float, seconds: float) -> void:
	if not rules.arm.is_on:
		_camera.shake_by(pixels, seconds)


func _cell_at(at: Vector2) -> Vector2i:
	var corner := Vector2(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera.top))
	var cell := Vector2i(((at / pixel + corner) / BLOCK).floor())
	return Vector2i(clampi(cell.x, 0, MineRules.COLUMNS - 1), cell.y)
