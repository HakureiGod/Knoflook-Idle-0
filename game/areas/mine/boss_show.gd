class_name MineBossShow
extends RefCounted
## The fight with the boss on the screen, and your finger in it: a tap hits, holding is your shield, a flick to a
## side dashes and a flick towards the boss is a heavy hit.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)
signal window_wanted(window: GameWindow)
## You are in another room at once, so the view has to look there.
signal moved

const State := MineBoss.State
const LONGEST_FRAME := 0.05
## After a tap you are still hitting for this long: a new touch only becomes a shield when you hold it.
const STILL_TAPPING := 0.3
const ENDS_FOR := 1.6
const PARRY_COLOR := Color("5ff2c8")
const BLOCK_COLOR := Color("c9d3e6")
const HURT_COLOR := Color("ff6b5e")
## Two black halves open when you are suddenly somewhere else.
const CURTAIN := 0.45
const DROPS_IN := 5.0  # blocks
const LOOKS_UP := 26.0  # art pixels, to see the boss above you

var _rules: MineRules
var _boss: MineBoss
var _digger: MineDigger
var _bits: MineBits
var _finger: MineFinger
var _picture: MineBossPicture
var _signs: MineBossSigns
var _loot: MineLoot
var _name := MineBigName.new()
var _tapped_for := INF
var _over_for := 0.0
var _burst := 0
var _curtain_for := CURTAIN
var _pixel := 1


func _init(rules: MineRules, digger: MineDigger, bits: MineBits, loot: MineLoot, finger: MineFinger, gate: MineGateShow) -> void:
	_rules = rules
	_boss = _find_boss()
	_digger = digger
	_bits = bits
	_loot = loot
	_finger = finger
	_make_parts(gate)
	_boss.woke.connect(_wake)
	_boss.warned.connect(_on_warned)
	_boss.landed.connect(_on_landed)
	_boss.struck.connect(_on_struck)
	_boss.recovered.connect(func() -> void: Sounds.play("boss_warn", 0.7))
	_boss.broke_loose.connect(_on_broke_loose)
	_boss.ended.connect(_on_ended)
	_find_gate().moved.connect(_on_moved)
	if _boss.state == State.WAKING:
		_wake.call_deferred()


func _find_boss() -> MineBoss:
	return _rules.boss


func _find_gate() -> MineGate:
	return _rules.gate


func _make_parts(gate: MineGateShow) -> void:
	_picture = MineBossPicture.new(_rules, _boss, gate)
	_signs = MineBossSigns.new(_rules, _boss)


func fit(pixel: int) -> void:
	_pixel = pixel


func is_active() -> bool:
	return _boss.is_here()


func press() -> void:
	if is_active() and _tapped_for > STILL_TAPPING:
		_boss.raise_shield()


func tap() -> void:
	_tapped_for = 0.0
	_boss.lower_shield()
	_boss.ask_hit()


func flick(way: Vector2i) -> void:
	_boss.lower_shield()
	var from := _rules.digger
	if way.y == 0:
		if _boss.dash(way.x):
			_digger.dash(from, _rules.digger)
			Sounds.play("dash", 0.6)
	elif (way.y < 0) == _boss.is_above and not _boss.strike():
		_boss.ask_hit()


## is_covered: you look at a window, so the fight waits.
func pass_time(delta: float, is_covered := false) -> void:
	if is_covered and is_active() and not _boss.is_over():
		return
	_tapped_for += delta
	_name.pass_time(delta)
	_curtain_for += delta
	_picture.pass_time(delta)
	_signs.pass_time(delta)
	if not is_active():
		return
	if _finger.state in [MineFinger.State.HOLDING, MineFinger.State.LOOKING]:
		_boss.raise_shield()
	elif _finger.state != MineFinger.State.WAITING:
		_boss.lower_shield()
	_boss.run(minf(delta, LONGEST_FRAME))
	if _boss.is_over():
		_over_for += delta
		_end()


## How much higher your Worker is drawn, in art pixels.
func lift() -> int:
	return _picture.lift() if is_active() else 0


## How much higher the view is, in art pixels.
func looks_up() -> float:
	return LOOKS_UP if _boss.is_above or _boss.state == State.BREAKING_LOOSE else 0.0


func hides_worker() -> bool:
	return is_active() and _picture.is_blinking()


func draw_behind(on: CanvasItem, corner: Vector2i) -> void:
	if is_active():
		_picture.draw(on, corner)
		_signs.draw_warnings(on, corner)


func draw_over(on: CanvasItem, corner: Vector2i, width: int) -> void:
	if is_active() and not _boss.is_asleep:
		_signs.draw_shield(on, _digger.middle() - Vector2(corner) - Vector2(0, lift()))
		_signs.draw_numbers(on, width, _picture.is_hurt())
	_name.draw(on, width)
	if _curtain_for < CURTAIN:
		var height := roundf(on.get_viewport_rect().size.y / 2.0 * (1.0 - _curtain_for / CURTAIN))
		for top: float in [0.0, on.get_viewport_rect().size.y - height]:
			on.draw_rect(Rect2(0.0, top, width, height), Color.BLACK)


func _wake() -> void:
	_over_for = 0.0
	_burst = 0
	_picture.wake()
	_name.show(AreaList.content("mine").boss.name, HURT_COLOR)
	Sounds.play("boss_wake")
	Input.vibrate_handheld(500)
	shaken.emit(3.0, 1.6)
	noted.emit("Tap: hit. Hold: block. Flick: dash")


## Down through the floor above, or into a room far away.
func _on_moved(is_down: bool) -> void:
	if is_down:
		_digger.drop()
		for column: int in MineRules.COLUMNS:
			_bits.shatter(Vector2i(column, _rules.ground.top() - 1), Art.picture(MineWall.FLOOR_PICTURE))
		Sounds.play("collapse")
	else:
		_digger.drop_in(DROPS_IN)
		_curtain_for = 0.0
	moved.emit()


func _on_warned(kind: String) -> void:
	Sounds.play("boss_breath" if kind == MineBoss.SLAM else "boss_warn")
	if kind == MineBoss.ROCKS:
		Sounds.play("rumble", 0.6)
		shaken.emit(2.0, 0.8)


## It tears itself out of the floor and goes up.
func _on_broke_loose() -> void:
	_picture.break_loose()
	_name.show("Above you!", HURT_COLOR)
	Sounds.play("boss_wake")
	Sounds.play("boss_slam")
	Input.vibrate_handheld(500)
	shaken.emit(5.0, 1.4)
	for column: int in MineRules.COLUMNS:
		_bits.shatter(Vector2i(column, _rules.ground.floor_row() - 1), Art.picture("boss_block"))
	_picture.jump(30.0, 0.6)
	noted.emit("Flick up for a heavy hit")


func _on_landed(attack: Dictionary) -> void:
	_picture.land(attack)
	var is_slam: bool = attack.kind == MineBoss.SLAM
	Sounds.play("boss_slam" if is_slam else "boss_punch", 0.6 if attack.kind == MineBoss.WAVE else 1.0)
	shaken.emit(6.0 if is_slam else 2.0 if attack.kind == MineBoss.WAVE else 3.0, 0.3)
	for column: int in attack.columns:
		var cell := Vector2i(column, _rules.ground.floor_row() - 1)
		_bits.landing(cell, 0.5)
		if attack.kind == MineBoss.ROCKS:
			_bits.shatter(cell, Art.picture("boss_block"))
			if attack.ore != "":
				_loot.pop(attack.ore, cell)
	_tell(attack)


## What it did to you.
func _tell(attack: Dictionary) -> void:
	var at := _digger.middle() + Vector2(0.0, -24.0)
	match attack.outcome:
		MineBoss.PARRIED:
			Sounds.play("parry")
			Input.vibrate_handheld(80)
			_bits.shout(at, "Parry!", PARRY_COLOR)
			_bits.ring(_rules.digger)
			_signs.parry(attack.crystal)
			if attack.crystal:
				Sounds.play("charge")
		MineBoss.BLOCKED:
			Sounds.play("block")
			Input.vibrate_handheld(40)
			_bits.shout(at, "Blocked" if attack.hearts == 0 else "Blocked, -1 heart", BLOCK_COLOR)
		MineBoss.SAVED:
			Sounds.play("block")
			Sounds.play("hit_metal")
			Input.vibrate_handheld(80)
			_bits.shout(at, "Your helmet stops it!", BLOCK_COLOR)
			_bits.ring(_rules.digger)
		MineBoss.HURT:
			Sounds.play("hurt")
			Input.vibrate_handheld(200)
			_bits.shout(at, "-%d heart%s" % [attack.hearts, "" if attack.hearts == 1 else "s"], HURT_COLOR)


func _on_struck(hit: Dictionary) -> void:
	var way := Vector2i.UP if _boss.is_above else Vector2i.DOWN
	var block := Vector2i(_rules.digger.x, _picture.row())
	_picture.strike(hit.is_strong)
	_digger.swing_at(_rules.digger + way, _rules.digger)
	var color := PARRY_COLOR if hit.is_strong else MineCaveShow.NAME_COLOR if _boss.is_stunned() else Color.WHITE
	_bits.hit(block, Art.picture("boss_block"), -way, {"broke": hit.is_strong, "damage": hit.damage}, color)
	Sounds.play("smash" if hit.is_strong else "hit")
	Sounds.play("hit_stone", 0.5)
	if hit.is_strong:
		_bits.ring(block)
		shaken.emit(4.0, 0.2)
		Input.vibrate_handheld(60)


func _on_ended(is_won: bool) -> void:
	_over_for = 0.0
	_burst = 0
	if is_won:
		Sounds.play("boss_down")
		Input.vibrate_handheld(600)
		shaken.emit(5.0, ENDS_FOR)
	else:
		_picture.knock_out()


func _end() -> void:
	if _boss.state == State.WON:
		while _burst < MineRules.COLUMNS and _over_for > 0.2 * (_burst + 1):
			_bits.shatter(Vector2i(_burst if _burst % 2 == 0 else MineRules.COLUMNS - _burst, _picture.row() - (0 if _boss.is_above else 1)), Art.picture("boss_block"))
			Sounds.play("break")
			_burst += 1
		if _over_for >= ENDS_FOR and _burst == MineRules.COLUMNS:
			_burst += 1
			var chest := ChestWindow.new(_rules, _rules.gate, _pixel, AreaList.content("mine").boss.name)
			chest.closed.connect(_boss.leave)
			window_wanted.emit(chest)
	elif _over_for >= ENDS_FOR and _burst == 0:
		_burst = 1
		_show_lost()


func _show_lost() -> void:
	var window := BossWindow.new(_boss, _find_gate().is_beaten(), _pixel)
	window.closed.connect(func() -> void:
		if window.tries_again:
			_boss.start()
		else:
			_boss.leave())
	window_wanted.emit(window)
