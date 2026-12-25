class_name MineDrillShow
extends RefCounted
## The Drill in the mine, with its rider: it sinks through its column, flies to the next one, and asks for coal.

## It dug up something for your book.
signal found(hit: Dictionary)

const BLOCK := PixelSize.BLOCK
const LOUD := 0.3
const HUM := 0.14
const IN := 7.0  # how deep the tip is in a new block, in art pixels
const SINKS := 24.0  # how much deeper just before it breaks
const SEAT := 7.0  # how far the rider sits in it
## Beside your Worker, when they are on the same block.
const ASIDE := 10.0
const FALLS := 420.0  # art pixels in a second
const OVER := 26.0  # art pixels over the highest column on the way
const TURNS_EVERY := 0.05  # seconds for each picture
const AWAY_UP := 420.0
const AWAY_FOR := 0.9
const CALLS_EVERY := 1.0
const SMOKE := Color(0.55, 0.55, 0.62, 0.8)
const CHEER_COLOR := Color(1.0, 0.85, 0.35)

var is_paused := false

var _rules: MineRules
var _bits: MineBits
var _wall: MineWall
var _falls: MineFalls
var _loot: MineLoot
var _drill: MineDrill
## The tip, in art pixels of the mine.
var _tip := Vector2.ZERO
var _is_placed := false
## A flight to another column: {from, top, age}, or {}.
var _flight: Dictionary = {}
var _time := 0.0
## Seconds since it stepped aside for a fight, or -1.
var _away := -1.0
var _is_shown := true
var _who: Worker
var _body: Texture2D
var _frames: Array = []
## Puffs from the engine: {at, age}.
var _smoke: Array[Dictionary] = []


func _init(rules: MineRules, bits: MineBits, wall: MineWall, falls: MineFalls, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_wall = wall
	_falls = falls
	_loot = loot
	_drill = rules.drill
	_drill.moved.connect(_on_moved)
	_drill.struck.connect(_on_struck)
	_drill.stopped.connect(func() -> void:
		if _is_shown:
			Sounds.play("thud", LOUD)
			_bits.shout(_tip - Vector2(0.0, 58.0), "No coal!", MineBossSigns.DANGER))
	_drill.leveled.connect(func(who: Worker) -> void:
		if _is_shown:
			Sounds.play("bonus", 0.45)
			_bits.shout(_tip - Vector2(0.0, 58.0), "Level %d!" % who.level(), CHEER_COLOR))
	if rules.crew:
		rules.crew.dressed.connect(func(_worker: Worker) -> void: _who = null)
	if rules.gear:
		rules.gear.changed.connect(func() -> void: _who = null)


func show_now(shown: bool) -> void:
	_is_shown = shown
	_is_placed = false
	_flight = {}


func pass_time(delta: float, is_fight: bool) -> void:
	_drill.is_on = not is_paused
	var who := _drill.rider()
	if who == null:
		_is_placed = false
		return
	if who != _who:
		_who = who
		_body = Outline.around(WorkerPicture.make(who.color, who.face, "stand", who.armour()), Color.BLACK)
		_frames = DrillPicture.frames(_rules.gear.metal_of("bit"))
	_time = fmod(_time + delta, 60.0)
	if is_fight:
		_away = 0.0 if _away < 0.0 else _away + delta
		return
	if _away >= 0.0:
		_away = -1.0
		_tip.y -= AWAY_UP
	_go(delta)
	for puff: Dictionary in _smoke:
		puff.age += delta
	_smoke = _smoke.filter(func(puff: Dictionary) -> bool: return puff.age < 0.8)
	if _drill.works() and randf() < delta * 5.0:
		_smoke.append({"at": _tip - Vector2(randf_range(-8.0, 8.0), 20.0), "age": 0.0})


func _go(delta: float) -> void:
	var goal := _goal()
	if not _is_placed:
		_tip = goal
		_is_placed = true
	if not _flight.is_empty():
		_flight.age += delta
		var share := minf(1.0, _flight.age / float(AreaList.content("mine").drill.moves_seconds))
		var from: Vector2 = _flight.from
		# Up, across and down, in one round way.
		var up := lerpf(from.y, goal.y, share) - sin(share * PI) * maxf(0.0, lerpf(from.y, goal.y, 0.5) - float(_flight.top))
		_tip = Vector2(lerpf(from.x, goal.x, smoothstep(0.1, 0.9, share)), up)
		if share >= 1.0:
			_flight = {}
			_bits.landing(_drill.cell(), 0.6)
			if _is_shown:
				Sounds.play("thud", LOUD)
		return
	_tip.x = goal.x
	_tip.y = move_toward(_tip.y, goal.y, (FALLS if goal.y > _tip.y + 4.0 or goal.y < _tip.y else 60.0) * delta)


## Where the tip should be: deeper in its block the more it dug.
func _goal() -> Vector2:
	var cell := _drill.cell()
	var block := cell + Vector2i.DOWN
	var deep := 0.0
	if _rules.ground.is_dirt(block):
		deep = IN + SINKS * (1.0 - float(_rules.ground.hits_left(block)) / _rules.ground.whole_hits(_rules.ground.origin(block)))
	var aside := 0.0
	if _rules.helper.is_here() and _rules.helper.cell() == cell:
		aside = ASIDE if cell.x < MineRules.COLUMNS / 2 else -ASIDE
	return Vector2((cell.x + 0.5) * BLOCK + aside, block.y * BLOCK + deep - _falls.height_left(cell.x))


func _on_moved(from: Vector2i, to: Vector2i) -> void:
	var highest := mini(from.y, to.y)
	for column: int in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
		highest = mini(highest, _rules.top_of(column).y)
	_flight = {"from": _tip, "top": (highest + 1) * BLOCK - OVER, "age": 0.0}
	if _is_shown:
		Sounds.play("dash", LOUD)


func _on_struck(hit: Dictionary) -> void:
	if not _is_shown:
		return
	Sounds.play("drill", HUM)
	_wall.redraw()
	if not hit.broke:
		_bits.trickle(hit.cell + Vector2i.UP, MineLook.at("blocks_under_1", hit.cell.y))
		return
	_bits.hit(hit.cell, MineLook.at("blocks_under_1", hit.cell.y), Vector2i.UP, hit, Color("b8bfd1"))
	Sounds.play("break", LOUD)
	_loot.pop_gold(hit)
	if hit.ore != "":
		_loot.pop(hit.ore, hit.cell, hit.ore_count)
	if hit.find != "":
		found.emit(hit)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if not _is_placed or _away > AWAY_FOR:
		return
	var runs := _drill.works()
	var up := 0.0 if _away < 0.0 else AWAY_UP * pow(_away / AWAY_FOR, 2.0)
	var picture: Texture2D = _frames[int(_time / TURNS_EVERY) % _frames.size() if runs or not _flight.is_empty() else 0]
	var at := (_tip - Vector2(corner) - Vector2(picture.get_width() / 2.0, picture.get_height() + up)).round()
	if runs and _flight.is_empty():
		at.x += int(_time / 0.06) % 2
	var bob := roundf(sin(_time * (24.0 if runs else 2.5)) * 0.6)
	on.draw_texture(_body, Vector2(at.x + floorf((picture.get_width() - _body.get_width()) / 2.0), at.y + SEAT + bob - _body.get_height()))
	on.draw_texture(picture, at)
	for puff: Dictionary in _smoke:
		var wide := roundf(2.0 + puff.age * 4.0)
		on.draw_rect(Rect2((puff.at - Vector2(corner) - Vector2(wide / 2.0, puff.age * 22.0)).round(), Vector2(wide, wide)), Color(SMOKE, SMOKE.a * (1.0 - puff.age / 0.8)))
	if not _drill.has_coal() and fmod(_time, CALLS_EVERY) < CALLS_EVERY * 0.7:
		var coal := Art.picture(Content.item(MineDrill.COAL).picture)
		on.draw_texture(coal, (at + Vector2(picture.get_width() / 2.0 - coal.get_width() / 2.0, -_body.get_height() - 8.0)).round())
