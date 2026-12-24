class_name MineHelperShow
extends RefCounted
## The Worker who digs with you, on the screen.

## They dug something up for your book.
signal found(hit: Dictionary)

const LOUD := 0.3
const DODGE := 46.0  # art pixels up
const CHEERS_FROM := 5  # blocks in one power move
const CHEERS: Array[String] = ["Wow!", "Nice one!", "Boom!", "Great!"]
const CHEER_COLOR := Color(1.0, 0.85, 0.35)
const AWAY_FOR := 0.5
const COMES_FROM := 9.0  # blocks up

var _rules: MineRules
var _bits: MineBits
var _wall: MineWall
var _falls: MineFalls
var _loot: MineLoot
var _figure: MineCrewDigger
var _hops := 0
## Seconds since they stepped aside for a fight, or -1.
var _away := -1.0
var _is_shown := true


func _init(rules: MineRules, bits: MineBits, wall: MineWall, falls: MineFalls, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_wall = wall
	_falls = falls
	_loot = loot
	rules.helper.moved.connect(func(from: Vector2i, to: Vector2i) -> void:
		if _figure:
			_figure.leap_to(from, to))
	rules.helper.struck.connect(_on_struck)
	rules.fell.connect(func(fall: Dictionary) -> void:
		if _figure and fall.column == _rules.helper.column and not fall.rows.is_empty():
			_figure.ride(_falls.height_left.bind(fall.column)))
	rules.floor_opened.connect(func(_row: int) -> void:
		if _figure:
			_figure.drop())


## They come along with you out of the side cave.
func join(figure: MineCrewDigger) -> void:
	_figure = figure
	figure.leave_cave()
	figure.leap_to(_rules.digger, _rules.helper.cell())


## You look at the mine again, or not any more.
func show_now(shown: bool) -> void:
	_is_shown = shown
	if shown and _figure:
		_figure.settle_now()


## is_fight: they step aside for the boss.
func pass_time(delta: float, is_fight: bool) -> void:
	_rules.helper.is_on = true
	if _figure == null:
		if not _rules.helper.is_here() or _rules.caves.is_inside():
			return
		_figure = MineCrewDigger.new(_rules, _rules.helper.worker())
	if is_fight:
		if _away < 0.0:
			_away = 0.0
			_figure.hop(500.0, 1.4)
		_away += delta
	elif _away >= 0.0:
		_away = -1.0
		_figure.drop_in(COMES_FROM)
	_figure.pass_time(delta)
	if _hops > 0 and _figure.is_there():
		_hops -= 1
		_figure.hop(12.0, 0.26)


## A power move: they jump up in time, and cheer when it was a big one.
func dodge(result: Dictionary) -> void:
	if _figure == null:
		return
	_figure.hop(DODGE, 0.45)
	if result.count >= CHEERS_FROM:
		_hops = 2
		_bits.shout(_figure.middle() + Vector2(0.0, -34.0), CHEERS.pick_random(), CHEER_COLOR)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if _figure and _away < AWAY_FOR:
		_figure.draw(on, corner)


func _on_struck(hit: Dictionary) -> void:
	if _figure == null or not _is_shown:
		return
	_figure.swing_at(hit.cell, hit.stand, MineArmShow.SWING)
	_bits.hit(hit.cell, Art.picture("blocks_under_1"), Vector2i.UP, hit)
	_wall.redraw()
	Sounds.play("break" if hit.broke else "hit", LOUD)
	if hit.ore != "":
		Sounds.play("hit_" + _rules.ore_sound(hit.ore), LOUD)
	if not hit.broke:
		return
	_loot.pop_gold(hit)
	if hit.ore != "":
		_loot.pop(hit.ore, hit.cell, hit.ore_count)
		if hit.ore_count > 1:
			_bits.say(_figure.middle() + Vector2(-6.0, -16.0), "+%d" % hit.ore_count, CHEER_COLOR)
	if hit.find != "":
		found.emit(hit)
