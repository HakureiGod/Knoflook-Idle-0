class_name TicketShow
extends Control
## Opening a Worker ticket: it tears, the reel rolls, and out jumps who it is. A rarer Worker gets a bigger show. A tap
## skips to who it is, and the next one closes it. The Worker is already in your crew before it starts.

signal closed

const TEARS_AT := 1.15
const ROLLS_AT := 1.55
const STOPS_AT := 5.0
const SHOWS_AT := 5.35
const CLOSES_FROM := 0.7  # seconds after that
const FLOOR := Color("1b2236")
const FLOOR_2 := Color("1f2840")
const TILE := 16
const LINE := 12.0  # art pixels
const SOFT := Color("a5b0c9")
const GOOD := Color("5ff2c8")
const NAME := Color("feae34")
const FALLS := 140.0  # art pixels per second, each second
## How big the show is: {rays, far, bits, shakes, stars, rain: gold that keeps falling}.
const SHOWS: Dictionary[String, Dictionary] = {
	"common": {"rays": 0, "far": 0.0, "bits": 14, "shakes": 0.0, "stars": 0, "rain": 0.0},
	"uncommon": {"rays": 8, "far": 44.0, "bits": 26, "shakes": 0.0, "stars": 4, "rain": 0.0},
	"rare": {"rays": 10, "far": 80.0, "bits": 42, "shakes": 1.0, "stars": 6, "rain": 0.0},
	"epic": {"rays": 12, "far": 160.0, "bits": 70, "shakes": 2.0, "stars": 9, "rain": 0.0},
	"legendary": {"rays": 16, "far": 320.0, "bits": 120, "shakes": 3.0, "stars": 14, "rain": 40.0},
}

var _worker: Worker
var _picture: Texture2D
var _ticket := Art.picture("worker_ticket")
var _color: Color
var _show: Dictionary
var _reel := Reel.new()
var _view := PixelView.new()
var _canvas := Node2D.new()
var _age := 0.0
## {at, speed, color, size, left}
var _bits: Array[Dictionary] = []
var _rains := 0.0
var _pixel := 1


func _init(worker: Worker, pixel: int) -> void:
	_worker = worker
	_pixel = pixel
	_picture = _look_of(worker)
	_color = Color(worker.rarity_data().color)
	_show = SHOWS[worker.rarity]
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_fill_reel()
	add_child(_view)
	_view.add_world(_canvas)
	_canvas.draw.connect(_draw_all)
	resized.connect(func() -> void: _view.fit(Vector2i(size), _pixel))


## Other people by the real chances, but nobody better than your Worker close to them.
func _fill_reel() -> void:
	var rarities: Array = Content.file("workers").rarities.keys()
	for number: int in Reel.CARDS:
		var rarity := Tickets.rarity_at(randf() * 100.0)
		if absi(number - Reel.prize_place()) <= 3 and rarities.find(rarity) > rarities.find(_worker.rarity):
			rarity = _worker.rarity
		var picture := WorkerPicture.make(Content.file("workers").colors.pick_random(), randi_range(1, Crew.FACES), "stand")
		if number == Reel.prize_place():
			rarity = _worker.rarity
			picture = WorkerPicture.make(_worker.color, _worker.face, "stand")
		_reel.cards.append({"picture": picture, "color": Color(Content.file("workers").rarities[rarity].color)})


static func _look_of(worker: Worker) -> Texture2D:
	return Outline.around(WorkerPicture.make(worker.color, worker.face, "stand"), Color.BLACK)


func is_shown() -> bool:
	return _age >= SHOWS_AT


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tap()


func tap() -> void:
	if not is_shown():
		_age = SHOWS_AT
		_reveal()
	elif _age > SHOWS_AT + CLOSES_FROM:
		closed.emit()
		queue_free()


func _process(delta: float) -> void:
	var before := _age
	_age += delta
	if before < TEARS_AT and _age >= TEARS_AT:
		Sounds.play("pick")
		_burst(_middle(), Color.WHITE, 26, 90.0)
	if before < STOPS_AT and _age >= STOPS_AT:
		Sounds.play("hit_metal", 0.6)
	if before < SHOWS_AT and _age >= SHOWS_AT:
		_reveal()
	for bit: Dictionary in _bits:
		bit.at += bit.speed * delta
		bit.speed.y += FALLS * delta
		bit.left -= delta
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit.left > 0.0)
	if is_shown():
		_rains += _show.rain * delta
		while _rains >= 1.0:
			_rains -= 1.0
			_bits.append({"at": Vector2(randf() * _wide(), -4.0), "speed": Vector2(randf_range(-6.0, 6.0), 30.0), "color": _color.lightened(randf() * 0.5), "size": randi_range(1, 2), "left": 3.0})
	var shakes: float = _show.shakes if is_shown() and _age < SHOWS_AT + 0.35 else 0.0
	_canvas.position = Vector2(randf_range(-shakes, shakes), randf_range(-shakes, shakes)).round()
	_canvas.queue_redraw()


func _reveal() -> void:
	Sounds.play("make" if _worker.rarity == "common" else "bonus")
	if _show.shakes > 0.0:
		Sounds.play("glow" if _worker.rarity == "rare" else "chest")
		Input.vibrate_handheld(roundi(120.0 * _show.shakes))
	_burst(_middle(), _color, _show.bits, 60.0 + _show.bits)


func _burst(at: Vector2, color: Color, count: int, force: float) -> void:
	for number: int in count:
		_bits.append({"at": at, "speed": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * force - Vector2(0.0, force * 0.4),
			"color": color.lightened(randf() * 0.5), "size": randi_range(1, 2), "left": randf_range(0.4, 1.2)})


func _wide() -> float:
	return size.x / _pixel


func _middle() -> Vector2:
	return Vector2(_wide() / 2.0, size.y / _pixel * 0.4).round()


func _draw_all() -> void:
	for x: int in ceili(_wide() / TILE) + 1:
		for y: int in ceili(size.y / _pixel / TILE) + 1:
			_canvas.draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), FLOOR if (x + y) % 2 == 0 else FLOOR_2)
	if is_shown():
		_draw_worker(_age - SHOWS_AT)
	else:
		_draw_ticket()
		if _age >= TEARS_AT + 0.1:
			_text("Who will it be?", -30.0, Color.WHITE)
			if _reel.draw(_canvas, _middle(), _wide() - 20.0, clampf((_age - TEARS_AT - 0.1) / 0.25, 0.0, 1.0), (_age - ROLLS_AT) / (STOPS_AT - ROLLS_AT)):
				Sounds.play("pick", 0.25)
			if _age >= STOPS_AT and int((_age - STOPS_AT) * 14.0) % 2 == 0:
				_canvas.draw_rect(Rect2(_middle() - Vector2(17, 17), Vector2(34, 34)), Color.WHITE, false, 2.0)
	for bit: Dictionary in _bits:
		_canvas.draw_rect(Rect2(bit.at.round(), Vector2.ONE * bit.size), bit.color)
	_flash(_age - TEARS_AT, Color.WHITE)
	_flash(_age - SHOWS_AT, _color.lightened(0.6))


## It drops in, shakes, and tears in two.
func _draw_ticket() -> void:
	var half := _ticket.get_size() / Vector2(2.0, 1.0)
	var corner := _middle() - _ticket.get_size() / 2.0
	if _age < TEARS_AT:
		_text("Worker ticket", -40.0, Color.WHITE, true)
		_rays(Color("2b3757"), 60.0 * clampf(_age - 0.3, 0.0, 1.0), 10)
		var falls := 1.0 - minf(1.0, _age / 0.4)
		var shakes: float = [-1.0, 1.0, 0.0, 2.0, -2.0][int(_age * 25.0) % 5] if _age > 0.7 else 0.0
		_canvas.draw_texture(_ticket, (corner + Vector2(shakes, -60.0 * falls * falls)).round())
		return
	var since := _age - TEARS_AT
	var away := Vector2(since * 90.0, since * since * 230.0 - since * 60.0)
	_canvas.draw_texture_rect_region(_ticket, Rect2((corner + Vector2(-away.x, away.y)).round(), half), Rect2(Vector2.ZERO, half))
	_canvas.draw_texture_rect_region(_ticket, Rect2((corner + Vector2(half.x + away.x, away.y)).round(), half), Rect2(Vector2(half.x, 0.0), half))


func _draw_worker(since: float) -> void:
	var grows := clampf(since * 3.0, 0.0, 1.0)
	_rays(_color.darkened(0.6), _show.far * grows, _show.rays)
	_rays(_color.darkened(0.38), _show.far * 0.4 * grows, _show.rays)
	var hop := absf(sin(minf(since * 2.2, 1.0) * PI)) * 24.0 if since < 0.46 else absf(sin(since * 5.0)) * 3.0
	_canvas.draw_texture(_picture, (_middle() - _picture.get_size() / 2.0 - Vector2(0.0, hop)).round())
	for number: int in int(_show.stars):
		var turn := fposmod(since * 1.1 + number * 0.37, 1.0)
		var star := Art.picture("sparkle_%d" % (1 + mini(2, int(turn * 3.0))))
		_canvas.draw_texture(star, (_middle() + Vector2(cos(number * 2.4) * 30.0, sin(number * 2.4) * 25.0) - star.get_size() / 2.0).round())
	_text("%s Worker" % _worker.rarity_data().name, -46.0, _color.lightened(0.15), true)
	var y := 38.0
	if since > 0.3:
		_text(_worker.name, y, NAME)
		_text("Level %d" % _worker.level(), y + LINE, Color.WHITE)
	if since > 0.55:
		y = _text(_worker.trait_data().name, y + LINE * 2.5, Color.WHITE)
		y = _text(_worker.trait_text(), y, SOFT)
		if _worker.rarity_times() > 1.0:
			y = _text("%d%% faster and stronger" % roundi((_worker.rarity_times() - 1.0) * 100.0), y, _color)
		if since > 0.9:
			_text("Joins your crew!", y + LINE * 0.5, GOOD)
	if since > 1.4:
		_text("Tap to go on", size.y / _pixel * 0.55, SOFT)


func _rays(color: Color, far: float, count: int) -> void:
	if far < 4.0:
		return
	for number: int in count:
		var angle := TAU * number / count + _age * 0.45
		var half := PI / count * 0.5
		_canvas.draw_colored_polygon(PackedVector2Array([_middle(), _middle() + Vector2.from_angle(angle - half) * far, _middle() + Vector2.from_angle(angle + half) * far]), color)


func _flash(since: float, color: Color) -> void:
	if since >= 0.0 and since < 0.16:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size / _pixel), Color(color, [0.4, 0.28, 0.16, 0.07][int(since / 0.04)]))


## In the middle, this far under the middle of the show. Too long goes on the next line. Returns where the next one goes.
func _text(text: String, under: float, color: Color, is_title := false) -> float:
	var font: Font = PixelTheme.TITLE_FONT if is_title else PixelTheme.TEXT_FONT
	var letters := PixelTheme.TITLE_SIZE if is_title else PixelTheme.TEXT_SIZE
	var line := ""
	for word: String in text.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > _wide() - 24.0:
			_line(font, letters, line, under, color)
			under += LINE
			longer = word
		line = longer
	_line(font, letters, line, under, color)
	return under + LINE


func _line(font: Font, letters: int, text: String, under: float, color: Color) -> void:
	var at := Vector2(roundf((_wide() - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x) / 2.0), _middle().y + under)
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_canvas.draw_string(font, at + way, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Reel.EDGE)
	_canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, color)
