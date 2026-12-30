class_name MineStage
extends AreaView
## Everything you see in the mine: makes all its parts, and draws them from the back to the front. MineView moves them.

const BLOCK := PixelSize.BLOCK
## Where you are on the screen, as a share of its height.
const EYES := 0.42
## The same at the bottom of a room.
const LOW_EYES := 0.68
const LOOKS_AHEAD := 3.0 * BLOCK

var _wall: MineWall
var _digger: MineDigger
var _bits: MineBits
var _front := Node2D.new()

var _finger := MineFinger.new()
var _camera := MineCamera.new()
var _falls: MineFalls
var _loot: MineLoot
var _buttons: MineButtons
var _things: ThingButtons
var _drill: DrillButton
var _blast: MineBlastShow
var _fight: FightButton
var _waiting: WaitingButton
var _skip: SkipButton
var _arm: MineArmShow
var _effects: MineEffects
var _hits: MineHitShow
var _helper: MineCrewShow
var _strikes: MineStrikes
var _cave: MineCaveShow
var _event: MineEventShow
var _deep: MineDeepShow
var _door: MineDoorShow
var _first_boss: MineBossShow
var _wall_boss: MineWallBossShow
## The one you fight.
var _boss: MineBossShow:
	get: return _wall_boss if rules.wall_boss.is_here() else _first_boss
var _gate: MineGateShow
var _deep_gate: MineDeepGateShow
var _night: MineNightShow
var _slimes: MineSlimeShow
var _water: MineWaterShow
var _hand := MineHand.new()
## The hand shows this until your first hit.
var _shows_hand := false


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_wall = MineWall.new(rules)
	_digger = MineDigger.new(rules)
	_bits = MineBits.new(rules)
	_falls = MineFalls.new(rules, _wall, _bits)
	_loot = MineLoot.new(_bits)
	_effects = MineEffects.new(_bits)
	_strikes = MineStrikes.new(rules, _digger, _bits, _loot, _effects)
	_hits = MineHitShow.new(rules, _bits, _loot, _effects)
	_helper = MineCrewShow.new(rules, _bits, _wall, _falls, _loot, _effects)
	_cave = MineCaveShow.new(rules, _digger, _wall, _bits, _loot)
	_event = MineEventShow.new(rules, _bits)
	_deep = MineDeepShow.new(rules, _bits, _loot)
	_door = MineDoorShow.new(rules, _digger, _bits)
	_gate = MineGateShow.new(rules, _digger, _bits)
	_deep_gate = MineDeepGateShow.new(rules, _digger, _bits, rules.deep_gate)
	_first_boss = MineBossShow.new(rules, _digger, _bits, _loot, _finger, _gate)
	_wall_boss = MineWallBossShow.new(rules, _digger, _bits, _loot, _finger, _deep_gate)
	_night = MineNightShow.new(rules, _bits, _loot)
	_slimes = MineSlimeShow.new(rules, _bits, _loot)
	_water = MineWaterShow.new(rules, _bits, _wall)
	_arm = MineArmShow.new(rules)
	_shows_hand = rules.broken == 0
	_buttons = MineButtons.new(rules)
	add_child(_buttons)
	_blast = MineBlastShow.new(rules, _digger, _bits, _strikes)
	_things = ThingButtons.new(rules, _buttons, _blast, _digger, _bits)
	add_child(_things)
	_drill = DrillButton.new(rules, _buttons)
	add_child(_drill)
	_fight = FightButton.new(rules)
	add_child(_fight)
	top_part = GateIcon.new(rules, self)
	_waiting = WaitingButton.new(rules)
	add_child(_waiting)
	_skip = SkipButton.new(rules)
	add_child(_skip)
	view.add_world(_wall)
	view.add_world(_front)
	_front.draw.connect(_draw_front)


func _fit_world(world_size: Vector2i) -> void:
	_wall.fit(world_size)
	for part: Variant in [_buttons, _things, _drill, _fight, _waiting, _skip, _first_boss, _wall_boss, top_part]:
		part.fit(pixel)
	_camera.top = _camera_goal()


## All that is drawn over the wall.
func _draw_front() -> void:
	_event.draw_behind(_front, _corner())
	_water.draw(_front, _corner(), view.world_size().y, _digger.middle(), maxf(_event.dark, _wall_boss.lights.gloom))
	_effects.draw_ores(_front, rules, _wall, _corner(), _event.shows_ores())
	_deep.draw_behind(_front, _corner(), _wall)
	_cave.draw(_front, _corner())
	_door.draw(_front, _corner())
	_gate.draw_behind(_front, _corner())
	_deep_gate.draw_behind(_front, _corner())
	_boss.draw_behind(_front, _corner())
	_bits.draw(_front, _corner())
	_night.draw(_front, _corner())
	_helper.draw(_front, _corner())
	if not _door.hides_worker() and not _boss.hides_worker():
		_digger.draw(_front, _corner() + Vector2i(0, _boss.lift()))
	_slimes.draw(_front, _corner())
	_cave.draw_lifted(_front, _corner())
	_effects.draw(_front, _corner())
	_blast.draw(_front, _corner())
	_loot.draw(_front, _corner())
	_deep.draw_over(_front, _corner(), view.world_size())
	_event.draw_over(_front, _corner(), view.world_size().x)
	_gate.draw_over(_front, _corner(), view.world_size().x)
	_deep_gate.draw_over(_front, _corner(), view.world_size().x)
	_first_boss.draw_over(_front, _corner(), view.world_size().x)
	_wall_boss.draw_over(_front, _corner(), view.world_size().x)
	if _shows_hand:
		_hand.draw(_front, _hand_place())
	elif _door.hand_place() != Vector2.INF:
		_hand.draw(_front, _door.hand_place() - Vector2(_corner()))
	elif _night.hand_place() != Vector2.INF:
		_hand.draw(_front, _night.hand_place() - Vector2(_corner()))
	elif _cave.shows_flick() and not _strikes.is_busy() and not _boss.is_active():
		var place := _cave.flick_place()
		_hand.draw_flick(_front, place.at - Vector2(_corner()), place.side)



## On the block beside you, a little under its top.
func _hand_place() -> Vector2:
	return (Vector2(MineRules.START) + Vector2(0.5, 1.4)) * BLOCK - Vector2(_corner())


func _camera_goal() -> float:
	# In a long fall it stays with you.
	var ground := minf(_digger.ground_height(), _digger.feet.y + LOOKS_AHEAD)
	return ground - MineDigger.MIDDLE_UP - size.y / pixel * _eyes(ground) - _boss.looks_up()


## The lower you are in your room, the lower you stand on the screen, so you still see the top of it.
func _eyes(ground: float) -> float:
	if _boss.is_active() or _cave.is_active():
		return EYES
	var blocks: MineGround = rules.ground
	var top := float(blocks.top() * BLOCK)
	var down := (ground - top) / (blocks.floor_row() * BLOCK - top)
	return lerpf(EYES, LOW_EYES, clampf(down, 0.0, 1.0))


## The art pixel of the mine at the top left of the picture.
func _corner() -> Vector2i:
	return Vector2i(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2 + roundi(_cave.slide), floori(_camera.top)) + _camera.shaken()
