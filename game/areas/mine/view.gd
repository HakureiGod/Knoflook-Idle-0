class_name MineView
extends AreaView
## The mine on the screen: touch to dig, flick to move, drag slowly to look around.

const BLOCK := PixelSize.BLOCK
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

var _wall: MineWall
var _digger: MineDigger
var _bits: MineBits
var _front := Node2D.new()

var _finger := MineFinger.new()
## While holding, you stay on this block until it is gone, also when the view moves.
var _held_block := MineRules.NOWHERE
var _held_at := Vector2.ZERO
## The cell you touched, while you first have to break out from under dirt. NOWHERE otherwise.
var _way_out_to := MineRules.NOWHERE
## The block you touched, while you dig down to it from the top. NOWHERE otherwise.
var _goal := MineRules.NOWHERE
## The flick you still have to follow, while you ride on falling dirt or break out from under it.
var _flick := Vector2i.ZERO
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
	_finger.tapped.connect(func() -> void: _want(rules.tap_seconds()))
	_finger.flicked.connect(_on_flicked)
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
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_held_block = MineRules.NOWHERE
		_goal = MineRules.NOWHERE
		_flick = Vector2i.ZERO
	_finger.read(event, TAP_ROOM * pixel, pixel)


func _on_flicked(way: Vector2i) -> void:
	_flick = way
	_next = {}
	_looked_away = 0.0


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_finger.pass_time(delta)
	_follow_flick()
	if _finger.state == MineFinger.State.HOLDING and _next.is_empty() and _rest <= JUMP_EARLY:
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


## Goes where you flicked to. Under dirt you first break out, and go on from the top.
func _follow_flick() -> void:
	if _flick == Vector2i.ZERO or _digger.is_riding():
		return
	var place: Vector2i = rules.place_for(_flick)
	var is_under: bool = rules.ground.is_under_dirt(rules.digger)
	if place != MineRules.NOWHERE and (not is_under or not rules.path(rules.digger, place).is_empty()):
		_go_to(place)
	elif is_under:
		return  # it falls in a moment, and you come out on top
	else:
		_digger.hop()
	_flick = Vector2i.ZERO


func _go_to(place: Vector2i) -> void:
	_digger.go_to(rules.digger, place)
	rules.move_to(place)


## Remembers one hit on the block under your finger, and walks there. In the open air you only go there.
func _want(wait: float) -> void:
	var block := _held_block
	var is_same := (_finger.state == MineFinger.State.HOLDING
		and _finger.at.distance_to(_held_at) < TAP_ROOM * pixel)
	if is_same and not rules.can_dig(block):
		block = _go_on_after(block)
		_held_block = block
		if _finger.state == MineFinger.State.DONE or (
				block != MineRules.NOWHERE and not rules.can_dig(block)):
			return  # you are done, or it is still falling into its place
	if not is_same or not rules.can_dig(block):
		block = _choose(_cell_at(_finger.at), is_same)
	_held_block = block
	if block == MineRules.NOWHERE:
		return
	_next = {"block": block, "wait": wait}
	_looked_away = 0.0


## What you dig for a touch on this cell. While you go on holding, you never leave without digging.
func _choose(touched: Vector2i, goes_on: bool) -> Vector2i:
	_held_at = _finger.at
	_goal = MineRules.NOWHERE
	_way_out_to = MineRules.NOWHERE
	var is_under: bool = rules.ground.is_under_dirt(rules.digger)
	if not goes_on and rules.place_in_air(touched) != MineRules.NOWHERE:
		_looked_away = 0.0
		_finger.finish()
		if is_under:
			_flick = Vector2i(signi(touched.x - rules.digger.x), -1)
		else:
			_go_to(rules.place_in_air(touched))
		return MineRules.NOWHERE
	var block: Vector2i = rules.meant_by(touched)
	if is_under and block.x == rules.digger.x and block.y < rules.digger.y and block != touched:
		_way_out_to = touched
	elif touched.y < rules.digger.y and block.x == touched.x and block.y < touched.y:
		_goal = touched
	return block


## The block you go on with while you hold, after this one is gone.
func _go_on_after(block: Vector2i) -> Vector2i:
	if _goal != MineRules.NOWHERE:
		if not rules.is_open_cell(_goal):
			return rules.top_of(_goal.x) + Vector2i.DOWN
		_finger.finish()
		return MineRules.NOWHERE
	var under_you: Vector2i = rules.digger + Vector2i.DOWN
	if block.x == under_you.x and block.y < under_you.y and rules.can_dig(under_you) and not rules.is_under(block.x):
		return under_you  # on down, wherever the view is by now
	var following: Vector2i = rules.next_after(block)
	if following == MineRules.NOWHERE and block.x != rules.digger.x:
		# Done here: on to the one behind it.
		var behind := block + Vector2i(signi(block.x - rules.digger.x), 0)
		following = behind if rules.can_dig(behind) else rules.next_after(behind)
	return following


func _dig_when_ready() -> void:
	if _next.is_empty() or _digger.is_riding():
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
	if _goal.x == fall.column and _goal.y + fall.by in fall.rows:
		_goal.y += fall.by
	if not fall.carried:
		if rules.digger.x == fall.column:
			_digger.stop()
		return
	_digger.ride(_falls.height_left.bind(fall.column))
	_bits.ring(fall.from)
	_bits.shatter(rules.digger, Art.picture("blocks_under_1"))
	Sounds.play("break")
	var is_going_on := _way_out_to != MineRules.NOWHERE
	if _held_block != MineRules.NOWHERE and _goal == MineRules.NOWHERE:
		_held_block = rules.meant_by(_way_out_to if is_going_on else rules.digger + _held_block - fall.from)
	if not _next.is_empty() or (is_going_on and _finger.state == MineFinger.State.UP):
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
	if _finger.state == MineFinger.State.LOOKING or (_finger.state == MineFinger.State.UP and _looked_away != 0.0):
		_looked_away -= moved.y / pixel
	else:
		_glide.stop()
	var goal := _camera_goal()
	var highest := -LOOK_ABOVE * BLOCK - goal
	var lowest: float = maxf(0.0, (rules.ground.floor_row() + LOOK_BELOW) * BLOCK - size.y / pixel * 0.7 - goal)
	_looked_away = clampf(_looked_away, minf(0.0, highest), lowest)
	goal += _looked_away
	if _finger.state == MineFinger.State.LOOKING:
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
