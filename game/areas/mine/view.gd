class_name MineView
extends AreaView
## The mine on the screen: tap or hold to dig, drag to look back.

const BLOCK := PixelSize.BLOCK
## A finger that stays this long without moving starts digging, in seconds. Shorter is a tap.
const HOLD_FROM := 0.18
## While holding, you jump for a high block this long before the next hit, so it stays steady.
const JUMP_EARLY := 0.16
## Where you are on the screen, as a share of its height.
const EYES := 0.42
const FOLLOWS := 7.0  # higher follows faster
const LOOK_ABOVE := 6  # rows
const LOOK_BELOW := 4
const SHAKE := 0.12
const SHAKE_BREAK := 1.5  # art pixels
const HAMMER_SHAKE := 1.5
const VIBRATE := 12  # milliseconds
const FOUND_COLOR := Color(0.949, 0.788, 0.298)

enum Finger { UP, WAITING, HOLDING, LOOKING }

var _wall: MineWall
var _digger: MineDigger
var _bits: MineBits
var _front := Node2D.new()

var _finger := Finger.UP
var _finger_at := Vector2.ZERO
var _finger_for := 0.0
## While holding, you stay on this block until it is gone, also when the view moves.
var _held_block := MineRules.NOWHERE
var _held_at := Vector2.ZERO
## The cell you touched, while you first have to break out from under dirt. NOWHERE otherwise.
var _way_out_to := MineRules.NOWHERE
## The next hit to do: {block, wait}. {} for none.
var _next: Dictionary = {}
var _rest := 0.0  # until you can hit again
var _camera := 0.0
var _looked_away := 0.0
var _glide := FingerDrag.new()
var _shake := 0.0
var _shake_size := 0.0
var _falls: MineFalls
var _loot: MineLoot
var _buttons: MineButtons
var _effects: MineEffects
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
	_shows_hand = rules.broken == 0
	_buttons = MineButtons.new(rules)
	_buttons.bag_pressed.connect(bag_wanted.emit)
	_buttons.pickaxe_pressed.connect(func() -> void: window_wanted.emit(PickaxeWindow.new(rules, pixel)))
	add_child(_buttons)
	rules.fell.connect(_on_fell)
	rules.floor_cracked.connect(_on_floor_cracked)
	rules.floor_opened.connect(_on_floor_opened)
	_digger.landed.connect(_on_dropped)
	view.add_world(_wall)
	view.add_world(_front)
	_front.draw.connect(func() -> void:
		_draw_lit_vein()
		_bits.draw(_front, _corner())
		_digger.draw(_front, _corner())
		_effects.draw(_front, _corner())
		_loot.draw(_front, _corner())
		if _shows_hand:
			_hand.draw(_front, _hand_place()))


func _fit_world(world_size: Vector2i) -> void:
	_wall.fit(world_size)
	_buttons.fit(pixel)
	_camera = _camera_goal()


func _gui_input(event: InputEvent) -> void:
	_glide.read(event)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_finger_at = button.position
		if button.pressed:
			_finger = Finger.WAITING
			_held_block = MineRules.NOWHERE
			_finger_for = 0.0
			_pressed_at = button.position
		else:
			if _finger == Finger.WAITING:
				_want(rules.tap_seconds())
			_finger = Finger.UP
	var motion := event as InputEventMouseMotion
	if motion and _finger != Finger.UP:
		_finger_at = motion.position
		if _finger == Finger.WAITING and _finger_at.distance_to(_pressed_at) > TAP_ROOM * pixel:
			_finger = Finger.LOOKING


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_finger_for += delta
	if _finger == Finger.WAITING and _finger_for >= HOLD_FROM:
		_finger = Finger.HOLDING
	if _finger == Finger.HOLDING and _next.is_empty() and _rest <= JUMP_EARLY:
		_want(rules.hold_seconds())
	_dig_when_ready()
	_digger.pass_time(delta)
	_bits.pass_time(delta)
	_falls.pass_time(delta)
	_loot.pass_time(delta, _digger.middle())
	_effects.pass_time(delta)
	_hand.pass_time(delta)
	_move_camera(delta)
	_shake = maxf(0.0, _shake - delta)
	_wall.look_from(_corner())
	_wall.light([_digger.middle()])
	_front.queue_redraw()


## Remembers one hit on the block under your finger, and walks there.
func _want(wait: float) -> void:
	var block := _held_block
	var is_same := _finger == Finger.HOLDING and _finger_at.distance_to(_held_at) < TAP_ROOM * pixel
	if is_same and not rules.can_dig(block):
		var following: Vector2i = rules.next_after(block)
		if following == MineRules.NOWHERE and block.x != rules.digger.x:
			# Done here: on to the one behind it.
			var behind := block + Vector2i(signi(block.x - rules.digger.x), 0)
			following = behind if rules.can_dig(behind) else rules.next_after(behind)
		_held_block = following
		if following != MineRules.NOWHERE and not rules.can_dig(following):
			return  # it is still falling into its place
		block = following
	if not is_same or not rules.can_dig(block):
		var touched := _cell_at(_finger_at)
		block = rules.meant_by(touched)
		_held_at = _finger_at
		var breaks_out: bool = block.x == rules.digger.x and block.y < rules.digger.y and block != touched
		_way_out_to = touched if breaks_out else MineRules.NOWHERE
	_held_block = block
	if block == MineRules.NOWHERE:
		return
	_next = {"block": block, "wait": wait}
	_looked_away = 0.0


func _dig_when_ready() -> void:
	if _next.is_empty() or not _digger.is_there():
		return
	var block: Vector2i = _next.block
	if _falls.is_in_the_air(block):
		return
	if not rules.can_dig(block):
		_next = {}
		return
	var stand: Vector2i = rules.stand_for(block)
	if stand != rules.digger:
		_digger.go_to(rules.digger, stand)
		rules.move_to(stand)
		return
	if _rest > 0.0:
		return
	_rest = _next.wait
	_next = {}
	var picture := Art.picture(_wall.picture_at(block))
	var result: Dictionary = rules.dig(block)
	_digger.swing_at(block, stand)
	_bits.hit(block, picture, (stand - block).sign(), result)
	_wall.redraw()
	_shows_hand = false
	Sounds.play("break" if result.broke else "hit")
	if not result.ore.is_empty():
		# The only sign that there is something in it.
		Sounds.play("hit_" + rules.ore_sound(result.ore))
		if result.broke:
			_loot.pop(result.ore, block)
	_show_extra(block, result)
	if result.broke:
		_shake_by(SHAKE_BREAK, SHAKE)
		Input.vibrate_handheld(VIBRATE)


## With you under it, you pop out on top, and go on in the same direction as before.
func _on_fell(fall: Dictionary) -> void:
	if not fall.carried:
		if rules.digger.x == fall.column:
			_digger.stop()
		return
	_digger.ride(_falls.height_left.bind(fall.column))
	_bits.ring(fall.from)
	_bits.shatter(rules.digger, Art.picture("blocks_under_1"))
	Sounds.play("break")
	var is_going_on := _way_out_to != MineRules.NOWHERE
	if _held_block != MineRules.NOWHERE:
		_held_block = rules.meant_by(_way_out_to if is_going_on else rules.digger + _held_block - fall.from)
	if not _next.is_empty() or (is_going_on and _finger == Finger.UP):
		_next = {} if _held_block == MineRules.NOWHERE else {"block": _held_block, "wait": rules.hold_seconds()}
	_way_out_to = MineRules.NOWHERE


## The more blocks came down, the harder it hits.
func _on_landed(count: int, is_first: bool) -> void:
	var strength := clampf(count / 8.0, 0.0, 1.0)
	Sounds.play("thud", lerpf(0.55, 1.0, strength) if is_first else 0.4)
	_shake_by(lerpf(2.0, 5.0, strength) if is_first else 1.5, lerpf(0.15, 0.4, strength) if is_first else 0.1)
	if is_first:
		Input.vibrate_handheld(roundi(lerpf(35.0, 150.0, strength)))


func _on_picked(_ore: String) -> void:
	Sounds.play("pick")
	_bits.say(_digger.middle() + Vector2(-3.0, -12.0), "+1", FOUND_COLOR)


## What the parts of your pickaxe did with this hit.
func _show_extra(block: Vector2i, result: Dictionary) -> void:
	_effects.show_hits(block, result.extra)
	var head: String = rules.pickaxe.worn(MinePickaxe.HEAD)
	if head != "":
		Sounds.play("head_" + head)
	if head == "hammer":
		_bits.ring(block)
		_shake_by(HAMMER_SHAKE, SHAKE)
	if rules.pickaxe.shows_veins() and not result.ore.is_empty() and not result.broke:
		Sounds.play("vein")
	var has_lightning := false
	for hit: Dictionary in result.extra:
		has_lightning = has_lightning or hit.from == MinePickaxe.LIGHTNING
		if hit.broke:
			Sounds.play("break", 0.5)
			if not hit.ore.is_empty():
				_loot.pop(hit.ore, hit.cell)
	if has_lightning:
		Sounds.play("lightning")


func _draw_lit_vein() -> void:
	var lit: Dictionary[Vector2i, String] = rules.lit_blocks()
	for cell: Vector2i in lit:
		_effects.draw_vein_block(_front, Vector2(cell * BLOCK - _corner()) + _wall.offset_of(cell), lit[cell])


## On the block beside you, a little under its top.
func _hand_place() -> Vector2:
	return (Vector2(MineRules.START) + Vector2(0.5, 1.4)) * BLOCK - Vector2(_corner())


func _on_floor_cracked() -> void:
	Sounds.play("crack")
	_shake_by(2.0, rules.seconds_to_next())


func _on_floor_opened(row: int) -> void:
	for column: int in MineRules.COLUMNS:
		_bits.shatter(Vector2i(column, row), Art.picture(MineWall.FLOOR_PICTURE))
	_wall.redraw()
	_digger.drop()
	Sounds.play("collapse")
	_shake_by(5.0, 0.35)
	Input.vibrate_handheld(200)
	noted.emit("Cleared! %d m" % rules.depth())


func _on_dropped() -> void:
	_bits.landing(rules.digger, 1.0)
	Sounds.play("thud", 0.7)
	_shake_by(3.0, 0.2)


func _shake_by(pixels: float, seconds: float) -> void:
	_shake_size = maxf(pixels, _shake_size if _shake > 0.0 else 0.0)
	_shake = maxf(seconds, _shake)


## Follows you down, unless you are looking around.
func _move_camera(delta: float) -> void:
	var moved := _glide.take(delta)
	if _finger == Finger.LOOKING or (_finger == Finger.UP and _looked_away != 0.0):
		_looked_away -= moved.y / pixel
	else:
		_glide.stop()
	var goal := _camera_goal()
	var highest := -LOOK_ABOVE * BLOCK - goal
	var lowest: float = maxf(0.0, (rules.ground.floor_row() + LOOK_BELOW) * BLOCK - size.y / pixel * 0.7 - goal)
	_looked_away = clampf(_looked_away, minf(0.0, highest), lowest)
	goal += _looked_away
	if _finger == Finger.LOOKING:
		_camera = goal
	else:
		_camera = lerpf(_camera, goal, 1.0 - exp(-FOLLOWS * delta))


func _camera_goal() -> float:
	return _digger.ground_height() - MineDigger.MIDDLE_UP - size.y / pixel * EYES


## The art pixel of the mine at the top left of the picture.
func _corner() -> Vector2i:
	var shaken := Vector2i.ZERO
	if _shake > 0.0:
		var most := ceili(_shake_size * minf(1.0, _shake / 0.12))
		shaken = Vector2i(randi_range(-most, most) / 2, randi_range(-most, most))
	return Vector2i(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera)) + shaken


func _cell_at(at: Vector2) -> Vector2i:
	var corner := Vector2(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera))
	var cell := Vector2i(((at / pixel + corner) / BLOCK).floor())
	return Vector2i(clampi(cell.x, 0, MineRules.COLUMNS - 1), cell.y)
