class_name MineCaveShow
extends RefCounted
## The side caves on the screen: the glowing crack, walking in, and everything you do in there. Holding or
## tapping anywhere does the next thing; when all is done you walk out again. A flick back takes you out sooner.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)
## The Workers are free: who joins you?
signal choice_wanted
## This one comes along out of the cave.
signal joined(figure: MineCrewDigger)

enum State { OUT, ARRIVING, INSIDE, LEAVING }

const BLOCK := PixelSize.BLOCK
## What your Worker holds up.
const LIFTED: Array[String] = [MineCaves.FIND, MineCaves.HANDLE]
## What stays in its place in the back.
const STANDS: Array[String] = [MineCaves.CHEST, MineCaves.CAMP, MineCaves.FORGE, MineCaves.DRILL]
const SLIDES := 6.0  # higher slides faster
const REST := 0.75  # seconds after you took something
const LOOKS_FOR := 0.5  # seconds before you start on the first thing
const LIFT_FOR := 1.6
const NAME_COLOR := Color(1.0, 0.85, 0.35)
const GLOW := Color("ffd75e")
const GLOW_EDGE := Color("c8641e")
const COINS := 6
## The crack from its top to its bottom: how far it goes into the wall, in art pixels.
const CRACK: Array[Vector2] = [
	Vector2(1, 3), Vector2(6, 8), Vector2(2, 13), Vector2(8, 18), Vector2(4, 23), Vector2(9, 29)]
const SIDE_CRACKS: Array[Vector2] = [Vector2(6, 8), Vector2(11, 6), Vector2(8, 18), Vector2(12, 21)]

var slide := 0.0  # how far the view moved into the cave, in art pixels
var state := State.OUT

var _rules: MineRules
var _digger: MineDigger
var _wall: MineWall
var _bits: MineBits
var _loot: MineLoot
## How long to rest after the next thing. Below 0: you don't touch the screen.
var _wanted := -1.0
var _rest := 0.0
var _time := 0.0
## What stands in this cave, also after you took it: {kind, at}.
var _stands: Dictionary = {}
var _lifted: Texture2D
var _lifted_for := LIFT_FOR
var _told_room := -1
var _trapped: MineTrappedShow
var _games: MineCaveGamesShow
var _has_asked := false
## The window to choose is open.
var is_choosing := false


func _init(rules: MineRules, digger: MineDigger, wall: MineWall, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_digger = digger
	_wall = wall
	_bits = bits
	_loot = loot
	_trapped = MineTrappedShow.new(rules, bits)
	_games = MineCaveGamesShow.new(rules, bits, loot)
	_games.noted.connect(noted.emit)
	_games.found.connect(lift)
	_games.nest_cleared.connect(func() -> void:
		_rest = REST
		_wanted = 0.0)  # the chest opens by itself
	rules.caves.held.connect(func(gave: bool) -> void:
		noted.emit("The crack gives you a crystal" if gave else "Flick to the cave, or skip it")
		if gave:
			Sounds.play("charge"))
	if rules.caves.is_inside():  # you closed the game in here
		_look_around()
		_digger.enter_cave(Vector2(_middle_of(3), _floor()))
		state = State.INSIDE
		slide = _slide_goal()


func is_active() -> bool:
	return state != State.OUT or _rules.caves.is_inside()


func want(rest: float) -> void:
	_wanted = -1.0 if _games.is_on() else rest


## Your finger, in art pixels of the mine.
func tap(at: Vector2) -> void:
	if _games.is_on() and state == State.INSIDE:
		_games.tap(at)
	else:
		want(_rules.tap_seconds())


## Flicking back to the shaft takes you out.
func flick(way: Vector2i) -> void:
	if state == State.INSIDE and way.x == -_rules.caves.side():
		_leave()
	else:
		want(_rules.tap_seconds())


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_lifted_for += delta
	_rest = maxf(0.0, _rest - delta)
	slide = lerpf(slide, _slide_goal(), 1.0 - exp(-SLIDES * delta))
	if absf(slide - _slide_goal()) < 0.5:
		slide = _slide_goal()
	_trapped.pass_time(delta)
	_games.pass_time(delta, state == State.INSIDE)
	match state:
		State.OUT:
			if _rules.caves.is_inside() and not _digger.is_moving():
				_arrive()
			else:
				_tell()
				if not _rules.caves.crack().is_empty() and _rules.helper.is_near_trapped():
					_trapped.call_from_wall(delta)
		State.ARRIVING:
			if not _digger.is_walking():
				state = State.INSIDE
				_rest = LOOKS_FOR
		State.INSIDE:
			if _trapped.is_done():
				_leave()
			elif _trapped.can_choose() and not _has_asked:
				_ask_choice()
			elif _wanted >= 0.0 and _rest <= 0.0 and not _digger.is_walking():
				_go_on()
		State.LEAVING:
			if not _digger.is_walking():
				state = State.OUT
				_rules.caves.leave(_rules)
				_digger.leave_cave()
				var along := _trapped.leave()
				if along:
					joined.emit(along)
				_wall.redraw()


## The Workers you can choose from now.
func trapped() -> Array[Worker]:
	var who: Array[Worker] = []
	who.assign(_rules.caves.next().who.map(Worker.from_data))
	return who


func choose(number: int) -> void:
	_trapped.choose(number)


## Holds something for your book over your head, and says what it is. full: the set it finished, or "".
func lift(find: String, full: String) -> void:
	_hold_up(Art.picture(find), Book.find_name(find))
	if full != "":
		Sounds.play("bonus")
		noted.emit("%s complete! %s" % [Book.sets()[full].name, Book.sets()[full].text])


func _hold_up(picture: Texture2D, name: String) -> void:
	_lifted = picture
	_lifted_for = 0.0
	Sounds.play("find")
	_bits.shout(_digger.middle() + Vector2(0.0, 42.0), name, NAME_COLOR)
	noted.emit("Found: %s" % name)


## Lanterns that burn in the cave.
func lights() -> PackedVector2Array:
	if _stands.get("kind", "") not in [MineCaves.CAMP, MineCaves.FORGE, MineCaves.DRILL] or not is_active():
		return []
	return [Vector2(_middle_of(6), _floor() - 18.0)]


## If the hand should show how to open it: your first cave, or one that the floor waits for.
func shows_flick() -> bool:
	return (_rules.caves.opened == 0 or _rules.caves.holds_floor()) and _rules.charges.count() > 0 and not _rules.caves.crack().is_empty()


## Where that flick starts, and its side: {at, side}.
func flick_place() -> Dictionary:
	var crack := _rules.caves.crack()
	return {"at": Vector2(MineRules.COLUMNS / 2.0 * BLOCK - crack.side * 25.0, (crack.row + 0.4) * BLOCK), "side": crack.side}


func draw(on: CanvasItem, corner: Vector2i) -> void:
	_draw_crack(on, corner)
	if is_active():
		_draw_stands(on, corner)
		_trapped.draw(on, corner)
		_games.draw(on, corner)
		for spot: Dictionary in _rules.caves.spots():
			if spot.kind in LIFTED:
				_draw_standing(on, Art.picture(spot.find) if spot.kind == MineCaves.FIND else MineGatePicture.handle(), _middle(spot.at) - corner.x, corner.y, roundf(sin(_time * 4.0) * 1.5) - 3.0)
				_sparkle(on, Vector2(_middle(spot.at), _floor() - 10.0) - Vector2(corner), 9.0)


## Over your Worker.
func draw_lifted(on: CanvasItem, corner: Vector2i) -> void:
	if _lifted_for >= LIFT_FOR:
		return
	var rise := 14.0 * (1.0 - pow(1.0 - minf(1.0, _lifted_for / 0.25), 3.0))
	var at := (_digger.middle() - Vector2(corner) - Vector2(0.0, 12.0 + rise)).round()
	for number: int in 8:
		var way := Vector2.from_angle(number * TAU / 8.0 + _time * 1.5)
		on.draw_line((at + way * 12.0).round(), (at + way * (17.0 + 3.0 * sin(_time * 12.0 + number))).round(), GLOW, 1.0)
	on.draw_texture(_lifted, (at - _lifted.get_size() / 2.0).round())
	_sparkle(on, at, 12.0)


## A new crack makes a hollow sound. The first one says what to do.
func _tell() -> void:
	var room := _rules.ground.room
	if room == _told_room or _rules.caves.crack().is_empty():
		return
	_told_room = room
	Sounds.play("hollow")
	if _rules.helper.is_near_trapped():
		noted.emit("Someone calls behind the wall!")
	elif _rules.caves.opened == 0:
		noted.emit("A crack! Flick to that side")


func _ask_choice() -> void:
	if not is_choosing:
		_has_asked = true
		is_choosing = true
		choice_wanted.emit()


func _look_around() -> void:
	_trapped.enter()
	_games.enter()
	_has_asked = false
	var last: Dictionary = _rules.caves.spots()[-1] if not _rules.caves.spots().is_empty() else {}
	_stands = {"kind": last.kind, "at": last.at} if last.get("kind", "") in STANDS else {}


func _arrive() -> void:
	state = State.ARRIVING
	_wanted = -1.0
	_look_around()
	var entrance: Vector2i = _rules.caves.cells()[0]
	for number: int in 2:
		_bits.shatter(entrance, MineLook.at("blocks_under_1", entrance.y))
	Sounds.play("collapse", 0.7)
	shaken.emit(4.0, 0.25)
	_wall.redraw()
	_digger.enter_cave(_digger.feet)
	_digger.walk(_middle_of(2), _floor())


func _go_on() -> void:
	var spot := _rules.caves.next()
	if spot.is_empty():
		if not _trapped.is_here():
			_leave()
		return
	if spot.kind == MineCaves.TRAPPED:
		_wanted = -1.0
		if _trapped.can_choose():
			_ask_choice()
		return
	var before := 0 if spot.kind in LIFTED else _rules.caves.side()
	var stand := Vector2i(spot.at.x - before, _rules.caves.row())
	if absf(_digger.feet.x - _middle(stand)) > 1.0:
		_digger.walk(_middle(stand), _floor())
		return
	_rest = _wanted if spot.kind in [MineCaves.VEIN, MineCaves.ROCK] else REST
	_wanted = -1.0
	var result := _rules.caves.do_next(_rules)
	match spot.kind:
		MineCaves.VEIN, MineCaves.ROCK:
			_show_hit(result, stand)
		MineCaves.CHEST:
			_show_chest(result)
		MineCaves.CAMP:
			Sounds.play("charge")
			_bits.shout(_digger.middle() + Vector2(0.0, -20.0), "Crystals full!", MineStrikes.COLOR)
		MineCaves.FIND:
			lift(result.find, result.full)
		MineCaves.FORGE:
			_stands = {}
			_hold_up(Art.picture("anvil"), "Old anvil")
			Sounds.play("bonus")
			Input.vibrate_handheld(150)
			_bits.ring(result.at)
			noted.emit("Your Workshop is open!")
		MineCaves.DRILL:
			_stands = {}
			_hold_up(Art.picture("drill_1"), "Broken Drill")
			Sounds.play("bonus")
			Input.vibrate_handheld(150)
			_bits.ring(result.at)
			noted.emit("Repair it on the Anvil!")
		MineCaves.HANDLE:
			_hold_up(MineGatePicture.handle(), "Old gate handle")
			Sounds.play("bonus")
			Input.vibrate_handheld(150)
			_bits.ring(_rules.caves.cells()[2])


func _show_hit(result: Dictionary, stand: Vector2i) -> void:
	_digger.swing_at(result.at, stand)
	_bits.hit(result.at, MineLook.at("blocks_%s_1" % ("deep" if result.ore == "" else "under"), result.at.y), (stand - result.at).sign(),
		{"broke": result.done, "damage": _rules.power()})
	Sounds.play("break" if result.done else "hit")
	if result.ore != "":
		Sounds.play("hit_" + _rules.ore_sound(result.ore))
	if result.done:
		shaken.emit(1.5, 0.12)
		for number: int in result.count:
			_loot.pop(result.ore, result.at)
	_wall.redraw()


func _show_chest(result: Dictionary) -> void:
	Sounds.play("chest")
	Input.vibrate_handheld(60)
	shaken.emit(2.0, 0.15)
	_bits.ring(result.at)
	for item: String in result.gives:
		for number: int in (COINS if item == Bag.GOLD else int(result.gives[item])):
			_loot.pop(item, result.at)
	_bits.shout(Vector2(_middle(result.at), _floor() - 34.0), "+%d gold" % result.gives[Bag.GOLD], NAME_COLOR)


func _leave() -> void:
	state = State.LEAVING
	_wanted = -1.0
	_digger.walk(_middle_of(0), _floor())
	_trapped.walk_out()


func _slide_goal() -> float:
	if state != State.ARRIVING and state != State.INSIDE:
		return 0.0
	return _middle_of(MineCaves.MIDDLE) - MineRules.COLUMNS * BLOCK / 2.0


func _floor() -> float:
	return (_rules.caves.row() + 1) * BLOCK


## The middle of a cell, or of the cell this many steps from the shaft, in art pixels of the mine.
func _middle(cell: Vector2i) -> float:
	return (cell.x + 0.5) * BLOCK


func _middle_of(step: int) -> float:
	var edge := MineRules.COLUMNS - 1 if _rules.caves.side() > 0 else 0
	return (edge + step * _rules.caves.side() + 0.5) * BLOCK


func _draw_stands(on: CanvasItem, corner: Vector2i) -> void:
	if _stands.is_empty():
		return
	var x := _middle(_stands.at) - corner.x
	if _stands.kind == MineCaves.CHEST:
		var is_closed := not _rules.caves.next().is_empty()
		_draw_standing(on, Art.picture("chest_closed" if is_closed else "chest_open"), x, corner.y, 0.0)
		if is_closed:
			_sparkle(on, Vector2(x, _floor() - corner.y - 9.0), 11.0)
		return
	if _stands.kind in [MineCaves.FORGE, MineCaves.DRILL]:
		_draw_standing(on, Art.picture("anvil" if _stands.kind == MineCaves.FORGE else "drill_1"), x, corner.y, 0.0)
		_draw_standing(on, Art.picture("old_lantern"), _middle_of(6) - corner.x, corner.y, 0.0)
		_sparkle(on, Vector2(x, _floor() - corner.y - 9.0), 14.0)
		return
	_draw_standing(on, Art.picture("camp_tent"), x, corner.y, 0.0)
	_draw_standing(on, Art.picture("camp_crate"), _middle_of(6) - corner.x, corner.y, 0.0)
	_draw_standing(on, Art.picture("old_lantern"), _middle_of(6) - corner.x, corner.y, -12.0)


func _draw_standing(on: CanvasItem, picture: Texture2D, x: float, top: int, up: float) -> void:
	on.draw_texture(picture, Vector2(x - picture.get_width() / 2.0, _floor() - top - picture.get_height() + 1.0 + up).round())


func _sparkle(on: CanvasItem, at: Vector2, away: float) -> void:
	for number: int in 3:
		var beat := int(_time * 7.0 + number * 2.3) % 6
		if beat < 3:
			var picture := Art.picture("sparkle_%d" % (beat + 1))
			var way := Vector2.from_angle(number * 2.2 + floorf(_time * 7.0 / 6.0 + number * 0.38))
			on.draw_texture(picture, (at + way * away - picture.get_size() / 2.0).round())


## Light from the cave shines through the crack, and flickers.
func _draw_crack(on: CanvasItem, corner: Vector2i) -> void:
	var crack := _rules.caves.crack()
	if crack.is_empty():
		return
	var start := Vector2(MineRules.COLUMNS * BLOCK if crack.side > 0 else 0, crack.row * BLOCK) - Vector2(corner)
	var flip := Vector2(crack.side, 1.0)
	var is_bright := fmod(_time, 1.1) < 0.7
	for look: Array in [[Color.BLACK, 6.0], [GLOW_EDGE, 4.0], [GLOW if is_bright else GLOW_EDGE.lightened(0.2), 2.0]]:
		for number: int in CRACK.size() - 1:
			on.draw_line(start + CRACK[number] * flip, start + CRACK[number + 1] * flip, look[0], look[1])
		for number: int in range(0, SIDE_CRACKS.size(), 2):
			on.draw_line(start + SIDE_CRACKS[number] * flip, start + SIDE_CRACKS[number + 1] * flip, look[0], look[1] - 1.0)
	for number: int in 3:  # rays into the shaft
		var length := roundf(5.0 + 3.0 * sin(_time * 5.0 + number * 2.0))
		var from := start + Vector2(-2.0, 7.0 + number * 9.0) * flip
		on.draw_line(from, from - Vector2(length * crack.side, 0.0), GLOW if is_bright else GLOW_EDGE, 1.0)
	_sparkle(on, start + Vector2(-4.0, 16.0) * flip, 9.0)
