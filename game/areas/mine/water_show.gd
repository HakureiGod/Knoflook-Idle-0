class_name MineWaterShow
extends RefCounted
## Water in The Caverns: drops that fall down the shaft, and puddles on the dirt. Only to look at.

const BLOCK := PixelSize.BLOCK
const DROPS_EVERY := Vector2(0.12, 0.5)  # seconds
const MOST_DROPS := 14
const GRAVITY := 260.0
const FASTEST := 230.0
const SPLASH_LIFE := 0.3
## One in this many blocks has a puddle on top.
const PUDDLE_IN := 3
const DROP := Color(0.55, 0.78, 0.95, 0.8)
const SHINE := Color("bfe6ff")
const WATER := Color("4f8fbd")
const DEEP := Color("2f6188")
## Far from your lantern the puddles are this dark.
const DARK := 0.45
const LIGHT := 80.0  # art pixels
const DRIP_ONE_IN := 6
const LOUD := 0.16

var _rules: MineRules
var _bits: MineBits
var _wall: MineWall
var _next := 0.0
var _time := 0.0
var _drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _is_shown := true


func _init(rules: MineRules, bits: MineBits, wall: MineWall) -> void:
	_rules = rules
	_bits = bits
	_wall = wall


func show_now(shown: bool) -> void:
	_is_shown = shown


## top: the first art pixel you see, bottom: the last.
func pass_time(delta: float, top: float, bottom: float) -> void:
	_time = fmod(_time + delta, 600.0)
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(DROPS_EVERY.x, DROPS_EVERY.y)
		var from := maxf(top, float(MineLook.first_cold_row() * BLOCK)) - randf_range(0.0, 20.0)
		if from < bottom and _drops.size() < MOST_DROPS and MineLook.is_cold(floori(bottom / BLOCK)):
			_drops.append({"at": Vector2(randi_range(4, MineRules.COLUMNS * BLOCK - 4), from), "speed": 40.0})
	for drop: Dictionary in _drops:
		drop.speed = minf(FASTEST, drop.speed + GRAVITY * delta)
		drop.at.y += drop.speed * delta
		if not _bits.is_free(drop.at) and drop.at.y > top:
			_splashes.append({"at": Vector2(drop.at.x, floorf(drop.at.y / BLOCK) * BLOCK), "age": 0.0})
			drop.at.y = INF
			if _is_shown and randi() % DRIP_ONE_IN == 0:
				Sounds.play("drip", LOUD)
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return drop.at.y < bottom + BLOCK)
	for splash: Dictionary in _splashes:
		splash.age += delta
	_splashes = _splashes.filter(func(splash: Dictionary) -> bool: return splash.age < SPLASH_LIFE)


## lantern: where your light is. dark: 1 when all light is gone.
func draw(on: CanvasItem, corner: Vector2i, height: int, lantern: Vector2, dark: float) -> void:
	for drop: Dictionary in _drops:
		on.draw_rect(Rect2((drop.at - Vector2(corner) - Vector2(0.0, 3.0)).round(), Vector2(1, 3)), DROP)
	for splash: Dictionary in _splashes:
		var far := roundf(2.0 + splash.age / SPLASH_LIFE * 4.0)
		var up := roundf(sin(splash.age / SPLASH_LIFE * PI) * 4.0)
		for side: float in [-far, far]:
			on.draw_rect(Rect2((splash.at - Vector2(corner) + Vector2(side, -1.0 - up)).round(), Vector2.ONE), DROP)
	for row: int in range(maxi(MineLook.first_cold_row(), corner.y / BLOCK), (corner.y + height) / BLOCK + 1):
		for column: int in MineRules.COLUMNS:
			var cell := Vector2i(column, row)
			if has_puddle(cell):
				_draw_puddle(on, cell, corner, lantern, dark)


## On whole blocks with nothing on top.
func has_puddle(cell: Vector2i) -> bool:
	var ground := _rules.ground
	return ground.is_open(cell + Vector2i.UP) and ground.stage(cell) == 0 and MineLook.is_cold(cell.y) \
		and absi(hash(ground.origin(cell) + Vector2i(77, 5))) % PUDDLE_IN == 0


func _draw_puddle(on: CanvasItem, cell: Vector2i, corner: Vector2i, lantern: Vector2, dark: float) -> void:
	var shape := absi(hash(_rules.ground.origin(cell)))
	var wide := 14.0 + shape % 9
	var at := (Vector2(cell * BLOCK - corner) + _wall.offset_of(cell) + Vector2(4.0 + shape / 9 % int(24.0 - wide + 1.0), 0.0)).round()
	var far := Vector2(cell * BLOCK + Vector2i(16, 0)).distance_to(lantern) / LIGHT
	var light := lerpf(1.0, DARK, clampf(ceilf(far * 4.0) / 4.0 - 0.25, 0.0, 1.0)) * lerpf(1.0, 0.4, dark)
	on.draw_rect(Rect2(at + Vector2(-1.0, 0.0), Vector2(wide + 2.0, 2.0)), _shade(WATER, light))
	on.draw_rect(Rect2(at + Vector2(1.0, 2.0), Vector2(wide - 2.0, 1.0)), _shade(DEEP, light))
	# The light on it wanders slowly from side to side.
	var length := roundf(wide * 0.4)
	var move := roundf((0.5 + 0.5 * sin(_time * 1.3 + shape % 7)) * (wide - length))
	on.draw_rect(Rect2(at + Vector2(move, 0.0), Vector2(length, 1.0)), _shade(SHINE, light))


func _shade(color: Color, light: float) -> Color:
	return Color(color.r * light, color.g * light, color.b * light)
