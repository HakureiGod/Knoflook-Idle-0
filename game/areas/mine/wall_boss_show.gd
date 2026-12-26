class_name MineWallBossShow
extends MineBossShow
## The fight with the boss in the back wall. Your finger does the same as in the first one: a tap hits the hand that is
## near you, or the face when it is close, and a flick up is a heavy hit.

const UP_TO_FACE := 34.0  # art pixels
const GLASS := Color("b4f6ff")
const GLASS_COLORS: Dictionary[Color, Color] = {Color8(104, 107, 114): GLASS, Color8(53, 54, 88): Color("3a98d6")}

const WINS_FOR := 4.0

static var _glass: Texture2D

var lights: MineWallBossLights

var _golem: MineWallBoss
var _wall_picture: MineWallBossPicture
var _stones_out := 0
var _hands_were_out := true


func _find_boss() -> MineBoss:
	_golem = _rules.wall_boss
	_golem.dropped.connect(_on_dropped)
	_golem.shattered.connect(_on_shattered)
	_golem.missed.connect(_on_missed)
	return _golem


func _find_gate() -> MineGate:
	return _rules.deep_gate


func _make_parts(gate: MineGateShow) -> void:
	_wall_picture = MineWallBossPicture.new(_rules, _boss, gate)
	_picture = _wall_picture
	lights = MineWallBossLights.new(_golem, _digger)
	_wall_picture.lights = lights
	(gate as MineDeepGateShow).lights = lights
	_signs = MineWallBossSigns.new(_rules, _boss)


func flick(way: Vector2i) -> void:
	if way.y == 0:
		super(way)
		return
	_boss.lower_shield()
	if not _boss.strike():
		_boss.ask_hit()


func hides_worker() -> bool:
	return super() or lights.is_black()


func looks_up() -> float:
	return UP_TO_FACE if is_active() else 0.0


func pass_time(delta: float, is_covered := false) -> void:
	super(delta, is_covered)
	if not is_covered:
		_show_lights(delta)
	if _boss.state == State.WAKING and not _boss.is_asleep and _stones_out < MineWallBossPicture.STONES.size():
		if _picture.awake_for >= _stones_out * MineWallBossPicture.STONES_TAKE / MineWallBossPicture.STONES.size():
			_stones_out += 1
			Sounds.play("hit_stone")
			Input.vibrate_handheld(40)
			shaken.emit(2.0, 0.2)
	if _wall_picture.hands_are_out() != _hands_were_out:
		_hands_were_out = not _hands_were_out
		if _hands_were_out and is_active():
			Sounds.play("collapse")
			Sounds.play("boss_wake")
			Input.vibrate_handheld(300)
			shaken.emit(5.0, 0.5)
			for side: Vector2 in MineWallBossPicture.SHOULDERS:
				_bits.shatter(Vector2i(floori((side.x + MineWallBossPicture.MIDDLE) / PixelSize.BLOCK), _rules.ground.floor_row() - 3), MineDeepGateShow.stone())


func _wake() -> void:
	_over_for = 0.0
	_burst = 0
	_stones_out = 0
	_picture.wake()
	_name.show(_boss.content().name, HURT_COLOR)
	Sounds.play("boss_wake")
	Sounds.play("rumble")
	Input.vibrate_handheld(400)
	noted.emit("Tap: hit the hand near you")


func _on_warned(kind: String) -> void:
	match kind:
		MineWallBoss.BEAM, MineWallBoss.SPIKES:
			Sounds.play("glow")
		MineWallBoss.MIRROR:
			Sounds.play("glow")
			_name.show("Which is real?", GLASS)
		MineWallBoss.SWEEP:
			Sounds.play("boss_warn")
			Sounds.play("rumble", 0.5)
		MineWallBoss.FIST, MineWallBoss.TWO_FISTS:
			Sounds.play("boss_warn")


func _on_landed(attack: Dictionary) -> void:
	_picture.land(attack)
	match attack.kind:
		MineWallBoss.FIST, MineWallBoss.TWO_FISTS, MineWallBoss.MIRROR:
			Sounds.play("boss_slam")
			shaken.emit(5.0, 0.3)
			Input.vibrate_handheld(60)
		MineWallBoss.SWEEP:
			Sounds.play("boss_punch", 0.4)
		MineWallBoss.BEAM:
			Sounds.play("lightning")
			shaken.emit(2.0, 0.2)
		MineWallBoss.SPIKES:
			Sounds.play("hit_gem")
			Sounds.play("boss_punch", 0.7)
			shaken.emit(3.0, 0.2)
		MineWallBoss.SHARDS:
			Sounds.play("hit_gem")
	for column: int in attack.columns:
		_bits.landing(Vector2i(column, _rules.ground.floor_row() - 1), 0.5)
	_tell(attack)


func _on_struck(hit: Dictionary) -> void:
	_picture.strike(hit.is_strong)
	var at := _wall_picture.face_place() if hit.is_face else _wall_picture.hand_place(hit.hand)
	var side := signi(roundi((at.x - _digger.middle().x) / 24.0))
	_digger.swing_at(_rules.digger + (Vector2i(side, 0) if side != 0 and not hit.is_face else Vector2i.UP), _rules.digger)
	var color := PARRY_COLOR if hit.is_strong else MineCaveShow.NAME_COLOR if hit.is_face else Color.WHITE
	var cell := Vector2i(clampi(floori(at.x / PixelSize.BLOCK), 0, MineRules.COLUMNS - 1), floori(at.y / PixelSize.BLOCK))
	_bits.hit(cell, MineDeepGateShow.stone(), Vector2i.ZERO, {"broke": hit.is_strong, "damage": hit.damage}, color)
	Sounds.play("smash" if hit.is_strong else "hit")
	Sounds.play("hit_stone", 0.5)
	if hit.is_strong:
		_bits.ring(cell)
		shaken.emit(4.0, 0.2)
		Input.vibrate_handheld(60)


## A hand falls apart, and the face comes close.
func _on_dropped(hand: int) -> void:
	Sounds.play("break")
	Sounds.play("collapse", 0.7)
	Input.vibrate_handheld(150)
	shaken.emit(4.0, 0.4)
	_bits.shout(_wall_picture.hand_place(hand) - Vector2(0, 26), "Now hit its face!", MineCaveShow.NAME_COLOR)


func _on_shattered(place: int) -> void:
	Sounds.play("hit_gem")
	Sounds.play("break")
	Input.vibrate_handheld(80)
	var cell := Vector2i(place * MineWallBoss.PLACE, _rules.ground.floor_row() - 3)
	for number: int in 2:
		_bits.shatter(cell + Vector2i(number, 0), glass())
	_bits.shout(_digger.middle() - Vector2(0, 40), "Only a mirror!", GLASS)


func _on_missed() -> void:
	_digger.swing_at(_rules.digger + Vector2i.UP, _rules.digger)
	Sounds.play("dash", 0.4)


## It sucks in air, and the lights go out.
func _on_broke_loose() -> void:
	_picture.break_loose()
	Sounds.play("boss_wake")
	Input.vibrate_handheld(200)


func _show_lights(delta: float) -> void:
	if lights.is_blowing() and lights.loose_for < MineWallBossLights.BLOWS and fmod(lights.loose_for, 0.45) < delta:
		Sounds.play("boss_breath", 0.8)
		shaken.emit(1.0, 0.3)
	if _golem.state == State.BREAKING_LOOSE:
		if lights.is_now(MineWallBossLights.BLOWS):
			Sounds.play("boss_slam")
			Sounds.play("collapse")
			Input.vibrate_handheld(500)
			shaken.emit(6.0, 0.5)
		elif lights.is_now(MineWallBossLights.EYES):
			Sounds.play("glow")
			_name.show("Lights out", GLASS)
		elif lights.is_now(MineWallBossLights.LANTERN):
			Sounds.play("fuse", 0.6)
			noted.emit("You get 3 hearts back")
	elif _golem.state == State.WON:
		if lights.is_now(MineWallBossLights.BURSTS):
			Sounds.play("hit_gem")
			Sounds.play("lightning", 0.6)
			for number: int in 2:
				_bits.shatter(Vector2i((_wall_picture.hand_place(number) / PixelSize.BLOCK).floor()), glass())
		for number: int in MineWallBossPicture.STONES.size():
			if lights.is_now(MineWallBossLights.FALLS + 0.35 + number * MineWallBossLights.FALLS_EVERY):
				Sounds.play("thud", 0.7)
				Input.vibrate_handheld(50)
				shaken.emit(3.0, 0.2)
		if lights.is_now(MineWallBossLights.CHEST):
			Sounds.play("make")


func _end() -> void:
	if _boss.state == State.LOST:
		super()
	elif _over_for >= WINS_FOR and _burst == 0:
		_burst = 1
		var chest := ChestWindow.new(_rules, _rules.deep_gate, _pixel, _boss.content().name)
		chest.closed.connect(_boss.leave)
		window_wanted.emit(chest)


## A block of its crystal.
static func glass() -> Texture2D:
	if _glass == null:
		_glass = MineLook.recolored(Art.picture("boss_block"), GLASS_COLORS)
	return _glass
