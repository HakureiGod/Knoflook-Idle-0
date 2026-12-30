class_name TicketScene
extends PixelView
## What you see while a ticket opens: the ticket that tears, the reel, the beam with a dark shape, and the Worker.
## TicketShow tells it when. It zooms like a camera, so everything in it keeps one pixel size.

const FLOOR := Color("1b2236")
const FLOOR_2 := Color("1f2840")
const TILE := 16
const LIGHT := Color("fff3c4")
const FALLS := 140.0  # art pixels per second, each second
const CUT := 6  # the row where the ticket tears
const COLUMNS := 16
const FLASH_FOR := 0.2
const LOW := 0.4  # the middle of everything, as a part of the height

enum Part { TICKET, TORN, REEL, BEAM, DARK, WORKER }

var part := Part.TICKET
## Seconds since this part began.
var age := 0.0
## How far the ticket is torn, 0 to 1.
var torn := 0.0
var reel := Reel.new()
var rolled := 0.0
var color := Color.WHITE
var rays := 0
var far := 0.0
var stars := 0
var lightning := 0.0  # seconds left
## Another card came under the pointer.
var has_ticked := false

var _canvas := Node2D.new()
var _screen := Vector2i.ONE
var _base := 1
var _zoom := 1
var _ticket := Art.picture("worker_ticket")
var _picture: Texture2D
var _shape: Texture2D
## {at, speed, color, size, left}
var _bits: Array[Dictionary] = []
var _shake := 0.0
var _flash := 0.0
var _flash_color := Color.WHITE
var _ring := INF
var _bolts: Array[PackedVector2Array] = []
var _bolt_age := 0.0


func _init() -> void:
	super()
	add_world(_canvas)
	_canvas.draw.connect(_draw_all)


func show_worker(worker: Worker) -> void:
	var plain := WorkerPicture.make(worker.color, worker.face, "stand")
	_picture = Outline.around(plain, Color.BLACK)
	var image := plain.get_image()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				image.set_pixel(x, y, Color("0d0e1a"))
	_shape = Outline.around(ImageTexture.create_from_image(image), Color.WHITE)


func cover(screen: Vector2i, pixel_size: int) -> void:
	_screen = screen
	_base = pixel_size
	fit(_screen, _base * _zoom)


## Closer by: 1 is as big as everything else in the game.
func zoom(times: int) -> void:
	for bit: Dictionary in _bits:
		bit.at *= float(_zoom) / times
	_zoom = times
	fit(_screen, _base * _zoom)


func begin(next: Part) -> void:
	part = next
	age = 0.0


func wide() -> float:
	return float(_screen.x) / _base / _zoom


func high() -> float:
	return float(_screen.y) / _base / _zoom


func middle() -> Vector2:
	return Vector2(wide() / 2.0, high() * LOW).round()


func shake(force: float) -> void:
	_shake = maxf(_shake, force)


func flash(with: Color) -> void:
	_flash = FLASH_FOR
	_flash_color = with


func ring() -> void:
	_ring = 0.0


func clear_bits() -> void:
	_bits.clear()


func burst(at: Vector2, with: Color, count: int, force: float) -> void:
	for number: int in count:
		_bits.append({"at": at, "speed": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * force - Vector2(0.0, force * 0.4),
			"color": with.lightened(randf() * 0.5), "size": randi_range(1, 2), "left": randf_range(0.4, 1.2)})


func rain(with: Color) -> void:
	_bits.append({"at": Vector2(randf() * wide(), -2.0), "speed": Vector2(randf_range(-6.0, 6.0), 20.0), "color": with.lightened(randf() * 0.5),
		"size": randi_range(1, 2), "left": 3.0})


## Sparks that go up in the beam.
func rise(with: Color) -> void:
	_bits.append({"at": middle() + Vector2(randf_range(-14.0, 14.0), 16.0), "speed": Vector2(0.0, randf_range(-150.0, -90.0)),
		"color": with.lightened(0.4), "size": 1, "left": 0.7})


func ticket_width() -> float:
	return float(COLUMNS * _zoom * _base)


func tear_point() -> Vector2:
	return middle() + Vector2(torn * COLUMNS - COLUMNS / 2.0, 0.0)


func pass_time(delta: float) -> void:
	age += delta
	for bit: Dictionary in _bits:
		bit.at += bit.speed * delta
		bit.speed.y += FALLS * delta
		bit.left -= delta
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.left > 0.0)
	_ring += delta
	_flash = maxf(0.0, _flash - delta)
	_shake = maxf(0.0, _shake - delta * 8.0)
	_canvas.position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	lightning = maxf(0.0, lightning - delta)
	_bolt_age -= delta
	if lightning > 0.0 and _bolt_age <= 0.0:
		_bolt_age = 0.07
		_bolts.clear()
		for number: int in 3:
			_bolts.append(_bolt())
	_canvas.queue_redraw()


func _bolt() -> PackedVector2Array:
	var at := Vector2(randf() * wide(), 0.0)
	var till := middle() + Vector2(randf_range(-14.0, 14.0), 10.0)
	var points := PackedVector2Array([at])
	for step: int in range(1, 9):
		points.append((at.lerp(till, step / 8.0) + Vector2(randf_range(-6.0, 6.0) if step < 8 else 0.0, 0.0)).round())
	return points


func _draw_all() -> void:
	if part == Part.DARK:
		_canvas.draw_rect(Rect2(-8, -8, wide() + 16, high() + 16), Color.BLACK)
		return
	for x: int in ceili(wide() / TILE) + 1:
		for y: int in ceili(high() / TILE) + 1:
			_canvas.draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), FLOOR if (x + y) % 2 == 0 else FLOOR_2)
	match part:
		Part.TICKET: _draw_ticket()
		Part.TORN: _draw_torn()
		Part.REEL: _draw_reel()
		Part.BEAM: _draw_beam()
		Part.WORKER: _draw_worker()
	for bit: Dictionary in _bits:
		_canvas.draw_rect(Rect2(bit.at.round(), Vector2.ONE * bit.size), bit.color)
	if _flash > 0.0:
		_canvas.draw_rect(Rect2(-8, -8, wide() + 16, high() + 16), Color(_flash_color, [0.15, 0.35, 0.6, 0.85][mini(3, int(_flash / FLASH_FOR * 4.0))]))


## It drops in and hangs there. Where you tear it, light comes out.
func _draw_ticket() -> void:
	_draw_rays(Color("2b3757").lerp(Color("8a7a4a"), torn), 12.0 + 26.0 * torn, 10)
	var falls := maxf(0.0, 1.0 - age / 0.35)
	var wobble := roundf(sin(age * 40.0)) if torn == 0.0 and fposmod(age, 1.4) > 1.1 else 0.0
	var corner := (middle() - _ticket.get_size() / 2.0 + Vector2(wobble, -40.0 * falls * falls)).round()
	for x: int in COLUMNS:
		var open := maxf(0.0, torn * COLUMNS - x)
		var up := roundf(minf(5.0, open * 0.4))
		var down := roundf(minf(2.0, open * 0.15))
		if open > 0.0:
			_canvas.draw_rect(Rect2(corner + Vector2(x, CUT - up), Vector2(1, up + down)), LIGHT)
		_canvas.draw_texture_rect_region(_ticket, Rect2(corner + Vector2(x, -up), Vector2(1, CUT)), Rect2(x, 0, 1, CUT))
		_canvas.draw_texture_rect_region(_ticket, Rect2(corner + Vector2(x, CUT + down), Vector2(1, _ticket.get_height() - CUT)), Rect2(x, CUT, 1, _ticket.get_height() - CUT))


func _draw_torn() -> void:
	_draw_rays(LIGHT, 20.0 + age * 200.0, 12)
	var corner := (middle() - _ticket.get_size() / 2.0).round()
	var away := roundf(5.0 + age * 130.0)
	var top := Vector2(_ticket.get_width(), CUT)
	_canvas.draw_texture_rect_region(_ticket, Rect2(corner - Vector2(roundf(age * 30.0), away), top), Rect2(Vector2.ZERO, top))
	var rest := Vector2(_ticket.get_width(), _ticket.get_height() - CUT)
	_canvas.draw_texture_rect_region(_ticket, Rect2(corner + Vector2(roundf(age * 30.0), CUT + away), rest), Rect2(Vector2(0, CUT), rest))


func _draw_reel() -> void:
	if reel.draw(_canvas, middle(), wide() - 12.0, clampf(age / 0.2, 0.0, 1.0), rolled):
		has_ticked = true
	if rolled >= 1.0 and int(age * 14.0) % 2 == 0:
		_canvas.draw_rect(Rect2(middle() - Vector2(17, 17), Vector2(34, 34)), Color.WHITE, false, 2.0)


## The light comes from behind, so you only see their shape.
func _draw_beam() -> void:
	_canvas.draw_rect(Rect2(-8, -8, wide() + 16, high() + 16), Color(0.0, 0.0, 0.05, 0.6))
	var bottom := middle().y + 14.0
	for step: Array in [[20.0, 0.62], [14.0, 0.4], [7.0, 0.12]]:
		var half: float = step[0] + (1.0 if int(age * 12.0) % 2 == 0 else 0.0)
		_canvas.draw_rect(Rect2(middle().x - half, -8.0, half * 2.0, bottom + 8.0), color.darkened(step[1]))
		_canvas.draw_rect(Rect2(middle().x - half - 3.0, bottom - 1.0, half * 2.0 + 6.0, 3.0), color.darkened(step[1]))
	_canvas.draw_texture(_shape, (middle() - _shape.get_size() / 2.0).round())


func _draw_worker() -> void:
	var grows := clampf((age - TicketShow.LANDS_AT) * 4.0, 0.0, 1.0)
	_draw_rays(color.darkened(0.6), far * grows, rays)
	_draw_rays(color.darkened(0.38), far * 0.4 * grows, rays)
	if _ring < 0.5:
		_canvas.draw_arc(middle() + Vector2(0, 8), 6.0 + _ring * 160.0, 0.0, TAU, 40, color.lightened(0.5), 3.0 if _ring < 0.2 else 1.0)
	for bolt: PackedVector2Array in _bolts if lightning > 0.0 else [] as Array[PackedVector2Array]:
		_canvas.draw_polyline(bolt, color.lightened(0.3), 3.0)
		_canvas.draw_polyline(bolt, Color.WHITE, 1.0)
	var since := age - TicketShow.LANDS_AT
	var hop := -since / TicketShow.LANDS_AT * 50.0 if since < 0.0 else absf(sin(since * 5.0)) * 3.0 if since > 0.5 else absf(sin(since * TAU)) * 8.0
	_canvas.draw_texture(_picture, (middle() - _picture.get_size() / 2.0 - Vector2(0.0, hop)).round())
	for number: int in stars if since > 0.0 else 0:
		var turn := fposmod(since * 1.1 + number * 0.37, 1.0)
		var star := Art.picture("sparkle_%d" % (1 + mini(2, int(turn * 3.0))))
		_canvas.draw_texture(star, (middle() + Vector2(cos(number * 2.4) * 22.0, sin(number * 2.4) * 17.0) - star.get_size() / 2.0).round())


func _draw_rays(with: Color, length: float, count: int) -> void:
	if length < 4.0:
		return
	for number: int in count:
		var angle := TAU * number / count + age * 0.45
		var half := PI / count * 0.5
		_canvas.draw_colored_polygon(PackedVector2Array([middle(), middle() + Vector2.from_angle(angle - half) * length,
			middle() + Vector2.from_angle(angle + half) * length]), with)
