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
const TALENT_COLOR := Color("ffb347")
## These hits come from the Worker themself, and the others fly or shake through the ground.
const FAR: Array[String] = ["whole_row", "rock_throw", "quake"]
const ROCK := 7.0  # art pixels
const ROCK_LIGHT := Color(2.2, 2.1, 2.0)  # brighter than the wall behind it
const ROCK_FLIES := 0.2  # seconds
const ROCK_OVER := 30.0  # art pixels up
const AWAY_FOR := 0.5
const COMES_FROM := 9.0  # blocks up

var _rules: MineRules
var _bits: MineBits
var _wall: MineWall
var _falls: MineFalls
var _loot: MineLoot
var _effects: MineEffects
var _figure: MineCrewDigger
var _hops := 0
## They stand on their pile of ore from the night: how high, in art pixels, or 0.
var on_pile := 0
## Thrown rocks in the air: {from, to, age}.
var _rocks: Array[Dictionary] = []
## Seconds since they stepped aside for a fight, or -1.
var _away := -1.0
var _is_shown := true


func _init(rules: MineRules, bits: MineBits, wall: MineWall, falls: MineFalls, loot: MineLoot,
		effects: MineEffects) -> void:
	_rules = rules
	_bits = bits
	_wall = wall
	_falls = falls
	_loot = loot
	_effects = effects
	rules.helper.moved.connect(func(from: Vector2i, to: Vector2i) -> void:
		if _figure:
			_figure.leap_to(from, to))
	rules.helper.struck.connect(_on_struck)
	rules.helper.leveled.connect(_on_leveled)
	rules.helper.found_gem.connect(func(gem: String, at: Vector2i) -> void:
		if _figure and _is_shown:
			Sounds.play("find", 0.6)
			_bits.ring(at)
			_loot.pop(gem, at))
	rules.fell.connect(func(fall: Dictionary) -> void:
		if _figure and fall.column == _rules.helper.column and not fall.rows.is_empty():
			_figure.ride(_falls.height_left.bind(fall.column)))
	rules.floor_opened.connect(func(_row: int) -> void:
		if _figure:
			_figure.drop())


## They come along with you out of the side cave.
func join(figure: MineCrewDigger) -> void:
	_figure = figure
	figure.worker = _rules.helper.worker()
	figure.leave_cave()
	figure.leap_to(_rules.digger, _rules.helper.cell())


## You look at the mine again, or not any more.
func show_now(shown: bool) -> void:
	_is_shown = shown
	if shown and _figure:
		_figure.settle_now()


## is_fight: they step aside for the boss.
func pass_time(delta: float, is_fight: bool) -> void:
	_rules.helper.is_on = on_pile == 0
	if _figure and _figure.worker != _rules.helper.worker():
		_figure = null  # somebody else digs now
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
	if on_pile > 0 and not _figure.waves:
		_figure.settle_now()
	_figure.waves = on_pile > 0
	_figure.holds_pickaxe = on_pile == 0
	_figure.pass_time(delta)
	for rock: Dictionary in _rocks:
		rock.age += delta
	_rocks = _rocks.filter(func(rock: Dictionary) -> bool: return rock.age < ROCK_FLIES)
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
		_figure.draw(on, corner + Vector2i(0, on_pile))
	for rock: Dictionary in _rocks:
		var share: float = rock.age / ROCK_FLIES
		var at: Vector2 = rock.from.lerp(rock.to, share) - Vector2(corner) - Vector2(0.0, sin(share * PI) * ROCK_OVER)
		var place := Rect2((at - Vector2.ONE * ROCK / 2.0).round(), Vector2.ONE * ROCK)
		on.draw_rect(place.grow(1.0), Color.BLACK)
		on.draw_texture_rect_region(Art.picture("blocks_under_1"), place, Rect2(Vector2(10, 12), place.size), ROCK_LIGHT)


func _on_struck(hit: Dictionary) -> void:
	if _figure == null or not _is_shown:
		return
	if hit.talent == "":
		_figure.swing_at(hit.cell, hit.stand, MineArmShow.SWING)
	else:
		_show_talent(hit)
	_bits.hit(hit.cell, MineLook.at("blocks_under_1", hit.cell.y), Vector2i.UP, hit, Color.WHITE if hit.talent == "" else TALENT_COLOR)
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


func _show_talent(hit: Dictionary) -> void:
	var middle := (Vector2(hit.cell) + Vector2(0.5, 0.5)) * PixelSize.BLOCK
	match hit.talent:
		"rock_throw":
			_rocks.append({"from": _figure.middle(), "to": middle, "age": 0.0})
		"whole_row":
			# Straight along the row, also when they are still jumping there.
			_effects.add_beam(Vector2((hit.stand.x + 0.5) * PixelSize.BLOCK, middle.y), middle, TALENT_COLOR)
		"quake":
			_bits.landing(hit.cell + Vector2i.UP, 0.5)
		_:
			_bits.ring(hit.cell)
	if hit.talent not in FAR:
		Sounds.play("thud", LOUD)


## A small cheer: they hop in a ring of light, and you see what got better.
func _on_leveled(level: int) -> void:
	if _figure == null or not _is_shown:
		return
	Sounds.play("bonus", 0.45)
	_hops = maxi(_hops, 1)
	_bits.ring(Vector2i(_rules.helper.cell()))
	var over := _figure.middle() + Vector2(0.0, -34.0)
	_bits.shout(over, "Level %d!" % level, CHEER_COLOR)
	_bits.shout(over + Vector2(0.0, 10.0), _what_grew(level), Color.WHITE)


func _what_grew(level: int) -> String:
	var content := Content.file("workers")
	if Worker.is_speed_level(level):
		return "+%d%% speed" % roundi(content.level_speed * 100.0)
	return "+%d%% strength" % roundi(content.level_damage * 100.0)
