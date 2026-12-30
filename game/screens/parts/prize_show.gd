class_name PrizeShow
extends Control
## What opening a Worker ticket and a boss chest have in common: the reel, a prize that lands with a show as big as it is
## good, and the words and buttons over it. The prize is known before it starts. A tap skips to it.

signal closed

const Part := PrizeScene.Part
const TORN_FOR := 0.35
const ROLLS_FOR := 3.8
const STOPS_FOR := 0.7
const CLOSE_BY := 2.6  # cards before the end where it zooms in
const LANDS_AT := 0.18
const COUNTS_FOR := 0.7
const BUTTONS_AT := 1.1  # after it landed
const LINE := 12.0
const SIDE := 12.0
const EDGE := Color("181425")
const SOFT := Color("c0cbdc")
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

var _pixel := 1
var _rank := ""
var _show: Dictionary
var _color: Color
var _scene := PrizeScene.new()
var _words := PixelView.new()
var _pen := Node2D.new()
var _buttons := VBoxContainer.new()
var _has_landed := false
var _drops := 0.0
var _slow := 0.0


func _init(pixel: int) -> void:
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
	resized.connect(_fit)


func _add_button(button: Button, text: String, does: Callable) -> void:
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(does)
	_buttons.add_child(button)


func _fit() -> void:
	_scene.cover(Vector2i(size), _pixel)
	_words.fit(Vector2i(size), _pixel)


## rank: how good the prize is, as a rarity.
func _start(rank: String, zoom: int, part: PrizeScene.Part) -> void:
	_rank = rank
	_show = SHOWS[rank]
	_color = rarity_color(rank)
	_has_landed = false
	_slow = 0.0
	_buttons.visible = false
	_scene.torn = 0.0
	_scene.rolled = 0.0
	_scene.lightning = 0.0
	_scene.clear_bits()
	_scene.zoom(zoom)
	_scene.begin(part)


static func rarity_color(rarity: String) -> Color:
	return Color(Content.file("workers").rarities[rarity].color)


func is_shown() -> bool:
	return _scene.part == Part.PRIZE


func close() -> void:
	closed.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if button.pressed:
			_pressed()
		else:
			_released()


func _pressed() -> void:
	tap()


func _released() -> void:
	pass


## Skips to the prize.
func tap() -> void:
	if not is_shown():
		_reveal()


func _process(delta: float) -> void:
	if _slow > 0.0:
		_slow -= delta
		delta *= 0.3
	match _scene.part:
		Part.TORN:
			if _scene.age >= TORN_FOR:
				_scene.zoom(1)
				_scene.flash(Color.WHITE)
				_scene.begin(Part.REEL)
		Part.REEL: _roll()
		Part.DARK:
			if _scene.age >= float(_show.dark):
				_appear()
		Part.PRIZE: _celebrate(delta)
		_: _run(delta)
	_scene.pass_time(delta)
	_pen.queue_redraw()


## The parts only one kind of show has.
func _run(_delta: float) -> void:
	pass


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
		_after_reel()


func _reveal() -> void:
	if _scene.part in [Part.DARK, Part.PRIZE]:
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
	_scene.begin(Part.PRIZE)


func _celebrate(delta: float) -> void:
	var since := _scene.age - LANDS_AT
	if since >= 0.0 and not _has_landed:
		_has_landed = true
		Sounds.play("worker_land")
		Sounds.play("tune_" + _rank, 0.9, 1.0)
		Input.vibrate_handheld(int(_show.buzz))
		_scene.flash(_color.lightened(0.6))
		_scene.shake(_show.shake)
		_scene.ring()
		_scene.burst(_scene.middle(), _color, int(_show.bits), 50.0 + float(_show.bits) * 0.5)
		_scene.lightning = _show.lightning
		if _scene.lightning > 0.0:
			Sounds.play("lightning")
		_slow = _show.slow
		_on_landed()
	_drops += float(_show.rain) * delta
	while _drops >= 1.0:
		_drops -= 1.0
		_scene.rain(_color)
	if since > BUTTONS_AT and not _buttons.visible:
		_before_buttons()
		_buttons.visible = true


## The reel stopped a moment ago.
func _after_reel() -> void:
	pass


func _on_landed() -> void:
	pass


func _before_buttons() -> void:
	pass


# The words, over all of it and always the size of other texts.

func _draw_words() -> void:
	pass


func _wide() -> float:
	return size.x / _pixel


func _middle() -> float:
	return roundf(size.y / _pixel * PrizeScene.LOW)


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
