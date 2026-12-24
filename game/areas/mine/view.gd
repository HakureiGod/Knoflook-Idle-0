class_name MineView
extends AreaView
## The mine on the screen: hold or tap anywhere to dig, flick for a power move, drag slowly to look around.

const BLOCK := PixelSize.BLOCK
## While holding, you jump for a high block this long before the next hit, so it stays steady.
const JUMP_EARLY := 0.16
## Where you are on the screen, as a share of its height.
const EYES := 0.42
const LOOKS_AHEAD := 3.0 * BLOCK
const SHAKE := 0.12
const SHAKE_BREAK := 1.5  # art pixels
const HAMMER_SHAKE := 1.5
const VIBRATE := 12  # milliseconds
const FOUND_COLOR := Color(0.949, 0.788, 0.298)

var _wall: MineWall
var _digger: MineDigger
var _bits: MineBits
var _front := Node2D.new()

var _finger := MineFinger.new()
## The block your Worker is working on. They choose it themselves.
var _block := MineRules.NOWHERE
## The next hit to do: {block, wait}. {} for none.
var _next: Dictionary = {}
var _rest := 0.0  # until you can hit again
var _camera := MineCamera.new()
var _falls: MineFalls
var _loot: MineLoot
var _buttons: MineButtons
var _fight: FightButton
var _waiting: WaitingButton
var _arm: MineArmShow
var _effects: MineEffects
var _strikes: MineStrikes
var _cave: MineCaveShow
var _event: MineEventShow
var _door: MineDoorShow
var _boss: MineBossShow
var _gate: MineGateShow
var _had := 0  # charges, a moment ago
var _hand := MineHand.new()
## The hand shows this until your first hit.
var _shows_hand := false


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_wall = MineWall.new(rules)
	_digger = MineDigger.new(rules)
	_bits = MineBits.new(rules)
	_falls = MineFalls.new(rules, _wall, _bits)
	_falls.landed.connect(_on_landed)
	_loot = MineLoot.new(_bits)
	_loot.picked.connect(_on_picked)
	_effects = MineEffects.new(_bits)
	_strikes = MineStrikes.new(rules, _digger, _bits, _loot, _effects)
	_strikes.struck.connect(_wall.redraw)
	_strikes.struck_small.connect(func(block: Vector2i) -> void: _dig_soon(block, rules.tap_seconds()))
	_strikes.found.connect(_show_find)
	_cave = MineCaveShow.new(rules, _digger, _wall, _bits, _loot)
	_event = MineEventShow.new(rules, _bits)
	_door = MineDoorShow.new(rules, _digger, _bits)
	_door.entered.connect(_open_vault)
	_gate = MineGateShow.new(rules, _digger, _bits)
	_boss = MineBossShow.new(rules, _digger, _bits, _loot, _finger, _gate)
	for part: Variant in [_strikes, _cave, _event, _door, _boss, _gate]:
		part.shaken.connect(_shake_by)
		if part != _strikes:
			part.noted.connect(noted.emit)
	_boss.window_wanted.connect(window_wanted.emit)
	_boss.moved.connect(func() -> void:
		_wall.redraw()
		_camera.top = _camera_goal())
	_finger.pressed.connect(_boss.press)
	_arm = MineArmShow.new(rules)
	_arm.noted.connect(noted.emit)
	_had = rules.charges.count()
	_shows_hand = rules.broken == 0
	_finger.tapped.connect(_on_tapped)
	_finger.pressed.connect(_door.press)
	_finger.let_go.connect(_tap_door)
	_finger.flicked.connect(_on_flicked)
	_buttons = MineButtons.new(rules)
	_buttons.bag_pressed.connect(bag_wanted.emit)
	_buttons.pickaxe_pressed.connect(func() -> void: window_wanted.emit(PickaxeWindow.new(rules, pixel)))
	add_child(_buttons)
	_fight = FightButton.new(rules)
	add_child(_fight)
	top_part = GateIcon.new(rules.gate, self)
	top_part.pressed.connect(func() -> void: window_wanted.emit(GateWindow.new(rules, pixel)))
	_waiting = WaitingButton.new(rules)
	_waiting.pressed.connect(func() -> void: window_wanted.emit(WaitingWindow.new(rules, pixel)))
	add_child(_waiting)
	rules.fell.connect(_on_fell)
	rules.floor_cracked.connect(_on_floor_cracked)
	rules.floor_opened.connect(_on_floor_opened)
	_digger.landed.connect(_on_dropped)
	view.add_world(_wall)
	view.add_world(_front)
	_front.draw.connect(func() -> void:
		_event.draw_behind(_front, _corner())
		_effects.draw_ores(_front, rules, _wall, _corner(), _event.dark > 0.5)
		_cave.draw(_front, _corner())
		_door.draw(_front, _corner())
		_gate.draw_behind(_front, _corner())
		_boss.draw_behind(_front, _corner())
		_bits.draw(_front, _corner())
		if not _door.hides_worker() and not _boss.hides_worker():
			_digger.draw(_front, _corner() + Vector2i(0, _boss.lift()))
		_cave.draw_lifted(_front, _corner())
		_effects.draw(_front, _corner())
		_loot.draw(_front, _corner())
		_event.draw_over(_front, _corner(), view.world_size().x)
		_gate.draw_over(_front, _corner(), view.world_size().x)
		_boss.draw_over(_front, _corner(), view.world_size().x)
		if _shows_hand:
			_hand.draw(_front, _hand_place())
		elif _door.hand_place() != Vector2.INF:
			_hand.draw(_front, _door.hand_place() - Vector2(_corner()))
		elif _cave.shows_flick() and not _strikes.is_busy() and not _boss.is_active():
			var place := _cave.flick_place()
			_hand.draw_flick(_front, place.at - Vector2(_corner()), place.side))


func _fit_world(world_size: Vector2i) -> void:
	_wall.fit(world_size)
	for part: Variant in [_buttons, _fight, _waiting, _boss, top_part]:
		part.fit(pixel)
	_camera.top = _camera_goal()


func _gui_input(event: InputEvent) -> void:
	_camera.read(event)
	_finger.read(event, pixel)


func _on_tapped() -> void:
	if _boss.is_active():
		_boss.tap()
		return
	if _door.is_active():
		_tap_door()
		return
	_want(rules.tap_seconds())


func _tap_door() -> void:
	_door.tap(_finger.at / pixel + Vector2(_corner()))


func _open_vault() -> void:
	var vault := VaultWindow.new(rules, pixel)
	vault.closed.connect(_door.come_out)
	window_wanted.emit(vault)


func _on_flicked(way: Vector2i, from: Vector2) -> void:
	if _boss.is_active():
		_boss.flick(way)
		return
	if _door.is_active():
		return
	if _cave.is_active():
		_cave.flick(way)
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
	_door.pass_time(delta)
	_boss.pass_time(delta)
	_gate.pass_time(delta)
	_buttons.are_off = _boss.is_active()
	var was_on: bool = rules.arm.is_on
	_arm.pass_time(delta, _finger.state, _strikes.is_busy() or _cave.is_active() or _door.is_active() or _boss.is_active() or _gate.is_opening())
	if was_on and not rules.arm.is_on:
		_rest = minf(_rest, rules.tap_seconds())  # you take over at once
		_next = {}
	if _next.is_empty() and _rest <= JUMP_EARLY:
		if _finger.state == MineFinger.State.HOLDING:
			_want(rules.hold_seconds())
		elif _arm.wants_hit():
			_want(rules.arm.hit_seconds())
	_dig_when_ready()
	_digger.pass_time(delta)
	_bits.pass_time(delta)
	_falls.pass_time(delta)
	_loot.pass_time(delta, _digger.middle())
	_effects.pass_time(delta)
	_hand.pass_time(delta)
	_camera.pass_time(delta, _camera_goal(), _finger.state, rules.ground.floor_row(), size, pixel, _cave.is_active() or _boss.is_active())
	_wall.look_from(_corner())
	var lights: PackedVector2Array = [_digger.middle()] if _event.is_lit() else []
	lights.append_array(_cave.lights())
	_wall.light(lights, _event.dark)
	_front.queue_redraw()


func _go_to(place: Vector2i) -> void:
	_digger.go_to(rules.digger, place)
	rules.move_to(place)


## Remembers one hit on the next block. Where you touch doesn't matter: your Worker finds the way.
func _want(wait: float) -> void:
	if _cave.is_active():
		_cave.want(wait)
		return
	if _strikes.is_busy() or _door.is_active() or _boss.is_active():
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
	var picture := Art.picture(_wall.picture_at(block))
	var result: Dictionary = rules.dig(block)
	_digger.swing_at(block, stand, MineArmShow.SWING if rules.arm.is_on else MineDigger.SWING)
	_bits.hit(block, picture, (stand - block).sign(), result)
	_wall.redraw()
	_shows_hand = false
	_play("break" if result.broke else "hit")
	if not result.ore.is_empty():
		_play("hit_" + rules.ore_sound(result.ore))
		if result.broke:
			_loot.pop(result.ore, block, result.ore_count)
	_loot.pop_gold(result)
	_show_find(result)
	_show_extra(block, result)
	if rules.charges.count() > _had:
		_play("charge")
	_had = rules.charges.count()
	if result.broke:
		_shake_by(SHAKE_BREAK, SHAKE)
		_buzz(VIBRATE)


## With you under it, you pop out on top, and go on from there.
func _on_fell(fall: Dictionary) -> void:
	if not fall.carried:
		if rules.digger.x == fall.column:
			_digger.stop()
		return
	_digger.ride(_falls.height_left.bind(fall.column))
	_bits.ring(fall.from)
	_bits.shatter(rules.digger, Art.picture("blocks_under_1"))
	_play("break")
	_block = MineRules.NOWHERE
	_next = {}


## The more blocks came down, the harder it hits.
func _on_landed(count: int, is_first: bool) -> void:
	var strength := clampf(count / 8.0, 0.0, 1.0)
	_play("thud", lerpf(0.55, 1.0, strength) if is_first else 0.4)
	_shake_by(lerpf(2.0, 5.0, strength) if is_first else 1.5, lerpf(0.15, 0.4, strength) if is_first else 0.1)
	if is_first:
		_buzz(roundi(lerpf(35.0, 150.0, strength)))


func _on_picked(item: String) -> void:
	if item == Bag.GOLD:
		_play("coins", 0.4)
		return
	_play("pick")
	_bits.say(_digger.middle() + Vector2(-3.0, -12.0), "+1", FOUND_COLOR)


## When something for your book was in this block.
func _show_find(hit: Dictionary) -> void:
	if hit.broke and hit.find != "":
		_cave.lift(hit.find, hit.full)


## What the parts of your pickaxe did with this hit.
func _show_extra(block: Vector2i, result: Dictionary) -> void:
	_effects.show_hits(block, result.extra)
	var head: String = rules.pickaxe.worn(MinePickaxe.HEAD)
	if head != "":
		_play("head_" + head)
	if head == "hammer":
		_bits.ring(block)
		_shake_by(HAMMER_SHAKE, SHAKE)
	if rules.pickaxe.shows_veins() and not result.ore.is_empty() and not result.broke:
		_play("vein")
	var has_lightning := false
	for hit: Dictionary in result.extra:
		has_lightning = has_lightning or hit.from == MinePickaxe.LIGHTNING
		if hit.broke:
			_play("break", 0.5)
			_loot.pop_gold(hit)
			_show_find(hit)
			if not hit.ore.is_empty():
				_loot.pop(hit.ore, hit.cell, hit.ore_count)
	if has_lightning:
		_play("lightning")


## On the block beside you, a little under its top.
func _hand_place() -> Vector2:
	return (Vector2(MineRules.START) + Vector2(0.5, 1.4)) * BLOCK - Vector2(_corner())


func _on_floor_cracked() -> void:
	if _gate.is_opening():
		_go_to(Vector2i(MineRules.START.x, rules.digger.y))
		_gate.start_opening()
		return
	_play("crack")
	_shake_by(2.0, rules.seconds_to_next())


func _on_floor_opened(row: int) -> void:
	for column: int in MineRules.COLUMNS:
		_bits.shatter(Vector2i(column, row), Art.picture(MineWall.FLOOR_PICTURE))
	_wall.redraw()
	_digger.drop()
	_play("collapse")
	_shake_by(5.0, 0.35)
	_buzz(200)
	var note := _gate.room_note(rules.ground.room_of(row) == rules.gate.room())
	if note == "":
		note = "New: Steady arm. See Pickaxe" if rules.arm.is_new() else "Cleared! %d m" % rules.depth()
	noted.emit(note)


func _on_dropped() -> void:
	_bits.landing(rules.digger, 1.0)
	_play("thud", 0.7)
	_shake_by(3.0, 0.2)


## While you dig by yourself, all of it is calm: softer sounds, and no shaking.
func _play(sound: String, loud := 1.0) -> void:
	Sounds.play(sound, loud * (MineArmShow.LOUD if rules.arm.is_on else 1.0))


func _buzz(milliseconds: int) -> void:
	if not rules.arm.is_on:
		Input.vibrate_handheld(milliseconds)


func _shake_by(pixels: float, seconds: float) -> void:
	if not rules.arm.is_on:
		_camera.shake_by(pixels, seconds)


func _camera_goal() -> float:
	# In a long fall it stays with you.
	var ground := minf(_digger.ground_height(), _digger.feet.y + LOOKS_AHEAD)
	return ground - MineDigger.MIDDLE_UP - size.y / pixel * EYES - _boss.looks_up()


## The art pixel of the mine at the top left of the picture.
func _corner() -> Vector2i:
	return Vector2i(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2 + roundi(_cave.slide), floori(_camera.top)) + _camera.shaken()


func _cell_at(at: Vector2) -> Vector2i:
	var corner := Vector2(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera.top))
	var cell := Vector2i(((at / pixel + corner) / BLOCK).floor())
	return Vector2i(clampi(cell.x, 0, MineRules.COLUMNS - 1), cell.y)
