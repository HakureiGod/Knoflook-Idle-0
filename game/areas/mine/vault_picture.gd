class_name VaultPicture
extends Control
## The vault behind the mystery door: your Worker, a heap of gold, and a wall that may hold more.

enum State { WAITING, DIGGING, WON, LOST, TAKEN }

const SIZE := Vector2(160, 72)  # art pixels
const BLOCK := PixelSize.BLOCK
const FLOOR := 58.0
const HEAP := Vector2(78, FLOOR)
const WALL := 128.0  # where the wall at the right starts
const WORKER_X := 30.0
const DIGS_AT := 110.0
const WALKS_FOR := 0.35
const DIG_FOR := 1.9
const SWINGS := 4
const FALL := 420.0
const SHADE := Color(0.5, 0.46, 0.5)
const LIT := Color(0.86, 0.76, 0.66)
const DUST := Color("8a6a5a")

var state := State.WAITING

var _pixel := 1
var _for := 0.0
var _time := 0.0
var _swung := 0
var _worker := {
	true: Outline.around(WorkerPicture.make("blue", 2, "right"), Color.BLACK),
	false: Outline.around(WorkerPicture.make("blue", 2, "left"), Color.BLACK)}
var _pickaxe: Texture2D
var _gem: Texture2D
## Things in the air: {picture, at, speed, floor}.
var _flying: Array[Dictionary] = []


func _init(pickaxe: MinePickaxe, pixel: int) -> void:
	_pixel = pixel
	custom_minimum_size = SIZE * pixel
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pickaxe = MinePickaxePicture.make(pickaxe.worn(MinePickaxe.HEAD), pickaxe.worn(MinePickaxe.HANDLE),
		pickaxe.worn(MinePickaxe.GEM), pickaxe.metal())


func dig() -> void:
	_go(State.DIGGING)


## gem: the item, or "".
func show_result(won: bool, gem: String) -> void:
	_go(State.WON if won else State.LOST)
	if gem != "":
		_gem = Art.picture(Content.item(gem).picture)
	for number: int in 26 if won else 18:
		if won:
			_flying.append({"picture": Art.picture(Content.item(Bag.GOLD).picture), "at": Vector2(WALL, 34.0 + randf_range(-14, 14)),
				"speed": Vector2(randf_range(-150, -25), randf_range(-150, -20)), "floor": FLOOR - 3.0 - randf_range(0, 5)})
		else:
			_flying.append({"picture": Art.picture("blocks_deep_%d" % (number % 3 + 1)), "at": _rock_place(number) + Vector2(0, randf_range(-150, -80)),
				"speed": Vector2(0, randf_range(0, 60)), "floor": _rock_place(number).y})


## Rocks lie in rows, each row on the one under it.
func _rock_place(number: int) -> Vector2:
	var row := 0
	var most := 7
	while number >= most:
		number -= most
		row += 1
		most = maxi(1, most - 1)
	return Vector2(52.0 + row * 8.0 + number * 16.0, FLOOR - 8.0 - row * 15.0)


func take() -> void:
	_go(State.TAKEN)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_for += delta
	if state == State.DIGGING:
		var swings := int((_for - WALKS_FOR) / (DIG_FOR - WALKS_FOR) * SWINGS)
		if _for > WALKS_FOR and swings >= _swung:
			_swung = swings + 1
			Sounds.play("hit")
			Sounds.play("crack", 0.4 + 0.15 * swings)
	for thing: Dictionary in _flying:
		thing.speed.y += FALL * delta
		thing.at += thing.speed * delta
		if thing.at.y >= thing.floor:
			thing.at.y = thing.floor
			thing.speed = Vector2(thing.speed.x * 0.4, -thing.speed.y * 0.3 if absf(thing.speed.y) > 60.0 else 0.0)
	queue_redraw()


func _go(to: State) -> void:
	state = to
	_for = 0.0


func _draw() -> void:
	var shaken := Vector2.ZERO
	var shakes := 2 if state == State.DIGGING and _for > WALKS_FOR else 3 if state in [State.WON, State.LOST] and _for < 0.4 else 0
	if shakes > 0:
		shaken = Vector2(randi_range(-shakes, shakes) / 2, randi_range(-shakes, shakes) / 2)
	draw_set_transform(shaken * _pixel, 0.0, Vector2(_pixel, _pixel))
	_draw_room()
	if state != State.LOST and state != State.TAKEN:
		_draw_heap()
	_draw_worker()
	for thing: Dictionary in _flying:
		_draw_thing(thing)
	if _gem and _for > 0.25:
		_draw_gem()


func _draw_room() -> void:
	for column: int in range(-1, 6):
		for row: int in 3:
			draw_texture(Art.picture("background_%d" % (absi(hash(Vector2i(column, row))) % 3 + 1)), Vector2(column, row) * BLOCK, SHADE)
	# Flat rings of light around the gold.
	for ring: int in 3:
		draw_circle(Vector2(66, 44), 58.0 - ring * 16.0 + roundf(sin(_time * 7.0 + ring)), Color(1.0, 0.6, 0.25, 0.08))
	for column: int in 5:
		draw_texture(Art.picture("blocks_top_%d" % (column % 3 + 1)), Vector2(column * BLOCK, FLOOR), LIT)
	var is_broken := state == State.WON
	for row: int in 2:
		var at := Vector2(WALL, FLOOR - (row + 1) * BLOCK)
		if not is_broken:
			draw_texture(Art.picture("blocks_under_%d" % (row + 1)), at, LIT)
			var cracks := 0 if state == State.WAITING else mini(3, _swung)
			if cracks > 0:
				draw_texture(MineCracks.picture(cracks, row + 1), at)


## Coins in rows, like a hill.
func _draw_heap() -> void:
	var coin := Art.picture(Content.item(Bag.GOLD).picture)
	for row: int in 5:
		for number: int in 6 - row:
			var at := HEAP + Vector2((number - (5 - row) / 2.0) * 7.0, -3.0 - row * 4.0)
			draw_texture(coin, (at - coin.get_size() / 2.0).round())
	for number: int in 3:
		var beat := int(_time * 7.0 + number * 2.3) % 6
		if beat < 3:
			var sparkle := Art.picture("sparkle_%d" % (beat + 1))
			var place := absi(hash(Vector2i(number, int(_time + number * 0.38))))
			draw_texture(sparkle, (HEAP + Vector2(place % 36 - 18, -(place / 100 % 20) - 3) - sparkle.get_size() / 2.0).round())


func _draw_worker() -> void:
	var x := WORKER_X
	var turn := deg_to_rad(15.0)
	var up := 0.0
	match state:
		State.DIGGING:
			var share := minf(1.0, _for / WALKS_FOR)
			x = lerpf(WORKER_X, DIGS_AT, share)
			up = absf(sin(share * TAU * 1.5)) * 3.0
			if share >= 1.0:
				var swing := fmod((_for - WALKS_FOR) / (DIG_FOR - WALKS_FOR) * SWINGS, 1.0)
				turn = deg_to_rad(lerpf(95.0, -50.0, minf(1.0, swing * 1.3)))
		State.WON:
			x = DIGS_AT - 8.0
			up = absf(sin(_for * 9.0)) * 7.0
		State.LOST:
			x = lerpf(DIGS_AT, WORKER_X - 12.0, minf(1.0, _for / 0.3))
			up = absf(sin(minf(1.0, _for / 0.3) * PI)) * 10.0
		State.TAKEN:
			up = absf(sin(_for * 9.0)) * 5.0
	var body: Texture2D = _worker[state != State.LOST]
	var feet := Vector2(x, FLOOR - up).round()
	draw_texture(body, feet - Vector2(floorf(body.get_width() / 2.0), body.get_height() - 1.0))
	draw_set_transform((feet + Vector2(7.0, -8.0)) * _pixel, turn, Vector2(_pixel, _pixel))
	draw_texture(_pickaxe, Vector2(-floorf(_pickaxe.get_width() / 2.0), -_pickaxe.get_height()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_pixel, _pixel))


## Falling rocks are a piece of a block, coins are whole.
func _draw_thing(thing: Dictionary) -> void:
	var picture: Texture2D = thing.picture
	if picture.get_width() < BLOCK:
		draw_texture(picture, (thing.at - picture.get_size() / 2.0).round())
		return
	var at: Vector2 = (thing.at - Vector2(8, 8)).round()
	draw_rect(Rect2(at - Vector2.ONE, Vector2(18, 18)), Color.BLACK)
	draw_texture_rect_region(picture, Rect2(at, Vector2(16, 16)), Rect2(8, 8, 16, 16), LIT)
	draw_rect(Rect2(at, Vector2(16, 1)), DUST)


func _draw_gem() -> void:
	var share := minf(1.0, (_for - 0.25) / 0.3)
	var at := Vector2(DIGS_AT - 8.0, lerpf(34.0, 18.0, share))
	for number: int in 8:
		var way := Vector2.from_angle(number * TAU / 8.0 + _time * 1.5)
		draw_line((at + way * 10.0).round(), (at + way * 15.0).round(), Color("ffd75e"), 1.0)
	draw_texture(_gem, (at - _gem.get_size() / 2.0).round())
