class_name TicketShow
extends Control
## Opening a Worker ticket. You tear it, the reel stops at someone, a beam of light climbs to how rare they are, and then
## you see them. Who it is was decided before it starts, and they are in your crew already. A tap skips to the end.

signal closed

const Part := TicketScene.Part
const TORN_FOR := 0.35
const TEARS_FOR := 0.35  # by itself, after a tap
const ROLLS_FOR := 3.8
const STOPS_FOR := 0.7
const CLOSE_BY := 2.6  # cards before the end where it zooms in
const CLIMBS_FOR := 0.62  # each rarity
const HOLDS_FOR := 0.45
const LANDS_AT := 0.18
const COUNTS_FOR := 0.7
const BUTTONS_AT := 1.1  # after they landed
const TAP := 6  # art pixels: more than this is a swipe
const LINE := 12.0
const SIDE := 12.0
const EDGE := Color("181425")
const SOFT := Color("c0cbdc")
const GOOD := Color("5ff2c8")
const NAME := Color("feae34")
## How big the show is. dark: seconds of black before it. slow: for this long everything goes slowly.
## rain: how much keeps falling, each second.
const SHOWS: Dictionary[String, Dictionary] = {
	"common": {"rays": 6, "far": 26.0, "bits": 24, "shake": 2.0, "stars": 0, "rain": 0.0, "dark": 0.0, "slow": 0.0, "lightning": 0.0, "buzz": 40},
	"uncommon": {"rays": 8, "far": 36.0, "bits": 40, "shake": 2.0, "stars": 4, "rain": 0.0, "dark": 0.0, "slow": 0.0, "lightning": 0.0, "buzz": 80},
	"rare": {"rays": 10, "far": 60.0, "bits": 70, "shake": 3.0, "stars": 6, "rain": 6.0, "dark": 0.0, "slow": 0.0, "lightning": 0.0, "buzz": 150},
	"epic": {"rays": 12, "far": 110.0, "bits": 110, "shake": 4.0, "stars": 9, "rain": 16.0, "dark": 0.0, "slow": 0.9, "lightning": 1.6, "buzz": 300},
	"legendary": {"rays": 16, "far": 160.0, "bits": 180, "shake": 5.0, "stars": 14, "rain": 50.0, "dark": 1.5, "slow": 0.6, "lightning": 0.8, "buzz": 600},
}

var _worker: Worker
## null when it is only for looking.
var _tickets: Tickets
var _pixel := 1
var _show: Dictionary
var _color: Color
var _scene := TicketScene.new()
var _words := PixelView.new()
var _pen := Node2D.new()
var _buttons := VBoxContainer.new()
var _next := Button.new()
var _moved := 0.0
var _is_held := false
var _tears_itself := false
var _rips := 0
## How far the beam climbed, as a number of the rarity.
var _step := -1
var _has_landed := false
var _drops := 0.0
var _slow := 0.0


## tickets: to open the next one from here, or null.
func _init(worker: Worker, pixel: int, tickets: Tickets = null) -> void:
	_tickets = tickets
	_pixel = pixel
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	add_child(_scene)
	_words.make_clear()
	_words.add_world(_pen)
	_pen.draw.connect(_draw_words)
	add_child(_words)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	_buttons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8 * pixel)
	_add_button(_next, "", _open_next)
	_add_button(Button.new(), "Done", close)
	resized.connect(_fit)
	_begin(worker)


func _add_button(button: Button, text: String, does: Callable) -> void:
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(does)
	_buttons.add_child(button)


func _fit() -> void:
	_scene.cover(Vector2i(size), _pixel)
	_words.fit(Vector2i(size), _pixel)


func _begin(worker: Worker) -> void:
	_worker = worker
	_show = SHOWS[worker.rarity]
	_color = _rarity_color(worker.rarity)
	_tears_itself = false
	_is_held = false
	_rips = 0
	_step = -1
	_has_landed = false
	_slow = 0.0
	_buttons.visible = false
	_scene.torn = 0.0
	_scene.rolled = 0.0
	_scene.lightning = 0.0
	_scene.clear_bits()
	_scene.show_worker(worker)
	_scene.reel.fill(worker)
	_scene.zoom(6)
	_scene.begin(Part.TICKET)


static func _rarity_color(rarity: String) -> Color:
	return Color(Content.file("workers").rarities[rarity].color)


static func _rank(rarity: String) -> int:
	return Content.file("workers").rarities.keys().find(rarity)


func is_shown() -> bool:
	return _scene.part == Part.WORKER


func close() -> void:
	closed.emit()
	queue_free()


func _open_next() -> void:
	var worker := _tickets.open() if _tickets else null
	if worker:
		_begin(worker)
	else:
		close()


# Your finger.

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if button.pressed:
			_moved = 0.0
			_is_held = _scene.part == Part.TICKET
			if not _is_held:
				tap()
		elif _is_held:
			_is_held = false
			if _moved < TAP * _pixel:
				tap()
	var motion := event as InputEventMouseMotion
	if motion and _is_held:
		accept_event()
		_moved += absf(motion.relative.x)
		if _moved >= TAP * _pixel:
			tear(absf(motion.relative.x) / _scene.ticket_width())


## On the ticket it tears it, later it skips to who it is.
func tap() -> void:
	match _scene.part:
		Part.TICKET: _tears_itself = true
		Part.WORKER: pass
		_: _reveal()


func tear(much: float) -> void:
	if _scene.part != Part.TICKET:
		return
	_scene.torn = minf(1.0, _scene.torn + much)
	var rips := int(_scene.torn * 9.0)
	if rips > _rips:
		_rips = rips
		Sounds.play("ticket_rip", 0.8, 0.8 + 0.07 * rips)
		Input.vibrate_handheld(15)
		_scene.shake(1.0)
		_scene.burst(_scene.tear_point(), TicketScene.LIGHT, 5, 40.0)
	if _scene.torn >= 1.0:
		Sounds.play("ticket_burst")
		Input.vibrate_handheld(80)
		_scene.burst(_scene.middle(), TicketScene.LIGHT, 40, 70.0)
		_scene.shake(2.0)
		_scene.begin(Part.TORN)


# The show.

func _process(delta: float) -> void:
	if _slow > 0.0:
		_slow -= delta
		delta *= 0.3
	match _scene.part:
		Part.TICKET:
			if _tears_itself:
				tear(delta / TEARS_FOR)
		Part.TORN:
			if _scene.age >= TORN_FOR:
				_scene.zoom(1)
				_scene.flash(Color.WHITE)
				_scene.begin(Part.REEL)
		Part.REEL: _roll()
		Part.BEAM: _climb(delta)
		Part.DARK:
			if _scene.age >= float(_show.dark):
				_appear()
		Part.WORKER: _celebrate(delta)
	_scene.pass_time(delta)
	_pen.queue_redraw()


func _roll() -> void:
	var before := _scene.rolled
	_scene.rolled = clampf((_scene.age - 0.2) / ROLLS_FOR, 0.0, 1.0)
	if _scene.has_ticked:
		_scene.has_ticked = false
		Sounds.play("reel_tick", 0.35 + 0.4 * _scene.rolled, 0.8 + 0.8 * _scene.rolled)
		if _scene.rolled > 0.25:  # before that they come too fast to feel
			Input.vibrate_handheld(8)
	if Reel.left(before) > CLOSE_BY and Reel.left(_scene.rolled) <= CLOSE_BY:
		_scene.zoom(2)
	if before < 1.0 and _scene.rolled >= 1.0:
		Sounds.play("reel_stop")
		Input.vibrate_handheld(50)
		_scene.flash(Color.WHITE)
		_scene.shake(2.0)
	if _scene.age > 0.2 + ROLLS_FOR + STOPS_FOR:
		_scene.zoom(3)
		_scene.flash(Color.WHITE)
		_scene.begin(Part.BEAM)


## One rarity at a time, up to theirs. It never goes a step further.
func _climb(delta: float) -> void:
	var step := mini(int(_scene.age / CLIMBS_FOR), _rank(_worker.rarity))
	if step > _step:
		_step = step
		_scene.color = _rarity_color(Content.file("workers").rarities.keys()[step])
		_scene.burst(_scene.middle(), _scene.color, 12 + 10 * step, 50.0 + 15.0 * step)
		_scene.shake(1.0 + 0.5 * step)
		if step > 0:
			_scene.flash(_scene.color)
		Sounds.play("beam_climb", 0.8, 0.8 * pow(1.19, step))
		Sounds.play("drum_roll", 0.35 + 0.12 * step, 1.0)
		Input.vibrate_handheld(20 + 25 * step)
	_drops += delta * (20.0 + 15.0 * _step)
	while _drops >= 1.0:
		_drops -= 1.0
		_scene.rise(_scene.color)
	if _scene.age > (_rank(_worker.rarity) + 1) * CLIMBS_FOR + HOLDS_FOR:
		_reveal()


func _reveal() -> void:
	if _scene.part in [Part.DARK, Part.WORKER]:
		if _scene.part == Part.DARK:
			_appear()
		return
	_scene.zoom(3)
	_scene.clear_bits()
	if float(_show.dark) > 0.0:
		_scene.begin(Part.DARK)
		Sounds.play("heartbeat", 1.0, 1.0)
		Input.vibrate_handheld(60)
	else:
		_appear()


func _appear() -> void:
	_scene.color = _color
	_scene.rays = _show.rays
	_scene.far = _show.far
	_scene.stars = _show.stars
	_scene.begin(Part.WORKER)


func _celebrate(delta: float) -> void:
	var since := _scene.age - LANDS_AT
	if since >= 0.0 and not _has_landed:
		_has_landed = true
		Sounds.play("worker_land")
		Sounds.play("tune_" + _worker.rarity, 0.9, 1.0)
		Input.vibrate_handheld(int(_show.buzz))
		_scene.flash(_color.lightened(0.6))
		_scene.shake(_show.shake)
		_scene.ring()
		_scene.burst(_scene.middle(), _color, int(_show.bits), 50.0 + float(_show.bits) * 0.5)
		_scene.lightning = _show.lightning
		if _scene.lightning > 0.0:
			Sounds.play("lightning")
		_slow = _show.slow
	_drops += float(_show.rain) * delta
	while _drops >= 1.0:
		_drops -= 1.0
		_scene.rain(_color)
	if since > BUTTONS_AT and not _buttons.visible:
		_next.visible = _tickets != null and _tickets.can_open()
		_next.text = "" if _tickets == null else "Open the next one (%d)" % _tickets.count
		_buttons.visible = true


# The words, over all of it and always the size of other texts.

func _wide() -> float:
	return size.x / _pixel


func _middle() -> float:
	return roundf(size.y / _pixel * TicketScene.LOW)


func _draw_words() -> void:
	match _scene.part:
		Part.TICKET: _tell_ticket()
		Part.REEL: _text("Who will it be?", -58.0, Color.WHITE)
		Part.BEAM: _tell_beam()
		Part.WORKER:
			if _has_landed:
				_tell_worker(_scene.age - LANDS_AT)


func _tell_ticket() -> void:
	_text("Worker ticket", -62.0, Color.WHITE, true)
	if _scene.torn > 0.0 or _scene.age < 0.5:
		return
	_text("Swipe to tear it", 62.0, Color.WHITE)
	# A small hand that shows the way.
	var at := Vector2(roundf(_wide() / 2.0 - 40.0 + fposmod(_scene.age * 60.0, 80.0)), _middle() + 74.0)
	for row: int in 7:
		_pen.draw_rect(Rect2(at.x + 3 - absi(row - 3), at.y + row, 2, 1), TicketScene.LIGHT)
		_pen.draw_rect(Rect2(at.x - 3 - absi(row - 3), at.y + row, 2, 1), TicketScene.LIGHT)


## A square for each rarity, that lights up when the beam gets there.
func _tell_beam() -> void:
	_text("How rare are they?", -58.0, Color.WHITE)
	var rarities: Array = Content.file("workers").rarities.keys()
	for number: int in rarities.size():
		var at := Vector2(roundf(_wide() / 2.0) + (number - rarities.size() / 2.0) * 16.0 + 3.0, _middle() + 62.0)
		_pen.draw_rect(Rect2(at - Vector2.ONE, Vector2(12, 12)), Color.WHITE if number == _step else EDGE)
		_pen.draw_rect(Rect2(at, Vector2(10, 10)), _rarity_color(rarities[number]) if number <= _step else Color("2b3757"))


func _tell_worker(since: float) -> void:
	_text("%s Worker" % _worker.rarity_data().name, -58.0, _color.lightened(0.15), true)
	var counted := clampf((since - 0.25) / COUNTS_FOR, 0.0, 1.0)
	var y := _text(_worker.name, 50.0, NAME)
	y = _text("Level %d" % maxi(1, roundi(_worker.level() * counted)), y, Color.WHITE)
	if _worker.rarity_times() > 1.0:
		y = _text("%d%% faster and stronger" % roundi((_worker.rarity_times() - 1.0) * 100.0 * counted), y, _color)
	if since > 0.6:
		y = _text(_worker.trait_data().name, y + 4.0, Color.WHITE)
		y = _text(_worker.trait_text(), y, SOFT)
	if since > 0.9 and _tickets and _tickets.album.is_first(_worker):
		y = _text("New in your album", y + 4.0, GOOD)
		if _tickets.album.is_full(_worker.rarity):
			_text("Row full: all Workers learn %d%% faster" % Album.bonus(_worker.rarity), y, GOOD)


## In the middle, this far under the middle of the show. Too long goes on the next line. Returns where the next one goes.
func _text(text: String, under: float, color: Color, is_title := false) -> float:
	var font: Font = PixelTheme.TITLE_FONT if is_title else PixelTheme.TEXT_FONT
	var letters := PixelTheme.TITLE_SIZE if is_title else PixelTheme.TEXT_SIZE
	var line := ""
	for word: String in text.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > _wide() - SIDE * 2.0:
			_line(font, letters, line, under, color)
			under += LINE
			longer = word
		line = longer
	_line(font, letters, line, under, color)
	return under + LINE


func _line(font: Font, letters: int, text: String, under: float, color: Color) -> void:
	var at := Vector2(roundf((_wide() - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x) / 2.0), _middle() + under)
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_pen.draw_string(font, at + way, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, EDGE)
	_pen.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, color)
