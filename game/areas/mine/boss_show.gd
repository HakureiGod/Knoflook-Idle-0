class_name MineBossShow
extends RefCounted
## The fight with the boss on the screen, and your finger in it: a tap hits, holding is your shield, a flick to a
## side dashes and a flick down is a heavy hit.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)
signal window_wanted(window: GameWindow)

const State := MineBoss.State
const LONGEST_FRAME := 0.05
## After a tap you are still hitting for this long: a new touch only becomes a shield when you hold it.
const STILL_TAPPING := 0.3
const ENDS_FOR := 1.6
const PARRY_COLOR := Color("5ff2c8")
const BLOCK_COLOR := Color("c9d3e6")
const HURT_COLOR := Color("ff6b5e")

var _rules: MineRules
var _boss: MineBoss
var _digger: MineDigger
var _bits: MineBits
var _finger: MineFinger
var _picture: MineBossPicture
var _name := MineBigName.new()
var _tapped_for := INF
var _over_for := 0.0
var _burst := 0
var _pixel := 1


func _init(rules: MineRules, digger: MineDigger, bits: MineBits, finger: MineFinger) -> void:
	_rules = rules
	_boss = rules.boss
	_digger = digger
	_bits = bits
	_finger = finger
	_picture = MineBossPicture.new(rules)
	_boss.warned.connect(_on_warned)
	_boss.landed.connect(_on_landed)
	_boss.struck.connect(_on_struck)
	_boss.recovered.connect(func() -> void: Sounds.play("boss_warn", 0.7))
	_boss.ended.connect(_on_ended)
	if _boss.state == State.WAKING:
		_wake.call_deferred()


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
	elif way.y > 0 and not _boss.strike():
		_boss.ask_hit()


func pass_time(delta: float) -> void:
	_tapped_for += delta
	_name.pass_time(delta)
	_picture.pass_time(delta)
	if not is_active():
		return
	if _finger.state in [MineFinger.State.HOLDING, MineFinger.State.LOOKING]:
		_boss.raise_shield()
	elif _finger.state != MineFinger.State.WAITING:
		_boss.lower_shield()
	_boss.run(minf(delta, LONGEST_FRAME))
	if _boss.state in [State.LOST, State.WON]:
		_over_for += delta
		_end()


## How much higher your Worker is drawn, in art pixels.
func lift() -> int:
	return _picture.lift()


func hides_worker() -> bool:
	return is_active() and _picture.is_blinking()


func draw_behind(on: CanvasItem, corner: Vector2i) -> void:
	if is_active():
		_picture.draw(on, corner)


func draw_over(on: CanvasItem, corner: Vector2i, width: int) -> void:
	if is_active():
		_picture.draw_shield(on, _digger.middle() - Vector2(corner) - Vector2(0, lift()))
		_picture.draw_numbers(on, width)
	_name.draw(on, width)


func _wake() -> void:
	_over_for = 0.0
	_burst = 0
	_picture.wake()
	_name.show(AreaList.content("mine").boss.name, HURT_COLOR)
	Sounds.play("boss_wake")
	Input.vibrate_handheld(500)
	shaken.emit(3.0, 1.6)
	noted.emit("Tap: hit. Hold: block. Flick: dash")


func _on_warned(kind: String) -> void:
	_picture.warn()
	Sounds.play("boss_warn" if kind == MineBoss.PUNCH else "boss_breath")


func _on_landed(attack: Dictionary) -> void:
	_picture.land(attack)
	var at := _digger.middle() + Vector2(0.0, -24.0)
	Sounds.play("boss_punch" if attack.kind == MineBoss.PUNCH else "boss_slam")
	shaken.emit(3.0 if attack.kind == MineBoss.PUNCH else 6.0, 0.3)
	for column: int in attack.columns:
		_bits.landing(Vector2i(column, _rules.ground.floor_row() - 1), 0.5)
	match attack.outcome:
		MineBoss.PARRIED:
			Sounds.play("parry")
			Input.vibrate_handheld(80)
			_bits.shout(at, "Parry!", PARRY_COLOR)
			_bits.ring(_rules.digger)
		MineBoss.BLOCKED:
			Sounds.play("block")
			Input.vibrate_handheld(40)
			_bits.shout(at, "Blocked" if attack.hearts == 0 else "Blocked, -1 heart", BLOCK_COLOR)
		MineBoss.HURT:
			Sounds.play("hurt")
			Input.vibrate_handheld(200)
			_bits.shout(at, "-%d heart%s" % [attack.hearts, "" if attack.hearts == 1 else "s"], HURT_COLOR)


func _on_struck(hit: Dictionary) -> void:
	var block := _rules.digger + Vector2i.DOWN
	_picture.strike()
	_digger.swing_at(block, _rules.digger)
	var color := PARRY_COLOR if hit.is_strong else MineCaveShow.NAME_COLOR if _boss.is_stunned() else Color.WHITE
	_bits.hit(block, Art.picture("boss_block"), Vector2i.UP, {"broke": hit.is_strong, "damage": hit.damage}, color)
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
			_bits.shatter(Vector2i(_burst if _burst % 2 == 0 else MineRules.COLUMNS - _burst, _rules.ground.floor_row() - 1), Art.picture("boss_block"))
			Sounds.play("break")
			_burst += 1
		if _over_for >= ENDS_FOR:
			_name.show("You won!", MineCaveShow.NAME_COLOR)
			Sounds.play("bonus")
			_boss.leave()
	elif _over_for >= ENDS_FOR and _burst == 0:
		_burst = 1
		var window := BossWindow.new(_boss, _pixel)
		window.closed.connect(func() -> void:
			if window.tries_again:
				_boss.start()
				_wake()
			else:
				_boss.leave())
		window_wanted.emit(window)
