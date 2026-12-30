class_name TicketShow
extends PrizeShow
## Opening a Worker ticket. You tear it, the reel stops at someone, a beam of light climbs to how rare they are, and then
## you see them. Who it is was decided before it starts, and they are in your crew already. A tap skips to the end.

const TEARS_FOR := 0.35  # by itself, after a tap
const CLIMBS_FOR := 0.62  # each rarity
const HOLDS_FOR := 0.45
const TAP := 6  # art pixels: more than this is a swipe
const GOOD := Color("5ff2c8")

var _worker: Worker
## null when it is only for looking.
var _tickets: Tickets
var _next := Button.new()
var _moved := 0.0
var _is_held := false
var _tears_itself := false
var _rips := 0
## How far the beam climbed, as a number of the rarity.
var _step := -1


## tickets: to open the next one from here, or null.
func _init(worker: Worker, pixel: int, tickets: Tickets = null) -> void:
	super(pixel)
	_tickets = tickets
	_add_button(_next, "", _open_next)
	_add_button(Button.new(), "Done", close)
	_begin(worker)


func _begin(worker: Worker) -> void:
	_worker = worker
	_tears_itself = false
	_is_held = false
	_rips = 0
	_step = -1
	_scene.show_worker(worker)
	_scene.reel.fill(worker)
	_start(worker.rarity, 6, Part.TICKET)


static func _number_of(rarity: String) -> int:
	return Content.file("workers").rarities.keys().find(rarity)


func _open_next() -> void:
	var worker := _tickets.open() if _tickets else null
	if worker:
		_begin(worker)
	else:
		close()


func _before_buttons() -> void:
	_next.visible = _tickets != null and _tickets.can_open()
	_next.text = "" if _tickets == null else "Open the next one (%d)" % _tickets.count


# Your finger.

func _gui_input(event: InputEvent) -> void:
	super(event)
	var motion := event as InputEventMouseMotion
	if motion and _is_held:
		accept_event()
		_moved += absf(motion.relative.x)
		if _moved >= TAP * _pixel:
			tear(absf(motion.relative.x) / _scene.ticket_width())


func _pressed() -> void:
	_moved = 0.0
	_is_held = _scene.part == Part.TICKET
	if not _is_held:
		tap()


func _released() -> void:
	if _is_held and _moved < TAP * _pixel:
		tap()
	_is_held = false


## On the ticket it tears it, later it skips to who it is.
func tap() -> void:
	if _scene.part == Part.TICKET:
		_tears_itself = true
	else:
		super()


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
		_scene.burst(_scene.tear_point(), PrizeScene.LIGHT, 5, 40.0)
	if _scene.torn >= 1.0:
		Sounds.play("ticket_burst")
		Input.vibrate_handheld(80)
		_scene.burst(_scene.middle(), PrizeScene.LIGHT, 40, 70.0)
		_scene.shake(2.0)
		_scene.begin(Part.TORN)


# The show.

func _run(delta: float) -> void:
	if _scene.part == Part.BEAM:
		_climb(delta)
	elif _tears_itself:
		tear(delta / TEARS_FOR)


func _after_reel() -> void:
	_scene.zoom(3)
	_scene.flash(Color.WHITE)
	_scene.begin(Part.BEAM)


## One rarity at a time, up to theirs. It never goes a step further.
func _climb(delta: float) -> void:
	var step := mini(int(_scene.age / CLIMBS_FOR), _number_of(_worker.rarity))
	if step > _step:
		_step = step
		_scene.color = rarity_color(Content.file("workers").rarities.keys()[step])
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
	if _scene.age > (_number_of(_worker.rarity) + 1) * CLIMBS_FOR + HOLDS_FOR:
		_reveal()


func _draw_words() -> void:
	match _scene.part:
		Part.TICKET: _tell_ticket()
		Part.REEL: _text("Who will it be?", -58.0, Color.WHITE)
		Part.BEAM: _tell_beam()
		Part.PRIZE:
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
		_pen.draw_rect(Rect2(at.x + 3 - absi(row - 3), at.y + row, 2, 1), PrizeScene.LIGHT)
		_pen.draw_rect(Rect2(at.x - 3 - absi(row - 3), at.y + row, 2, 1), PrizeScene.LIGHT)


## A square for each rarity, that lights up when the beam gets there.
func _tell_beam() -> void:
	_text("How rare are they?", -58.0, Color.WHITE)
	var rarities: Array = Content.file("workers").rarities.keys()
	for number: int in rarities.size():
		var at := Vector2(roundf(_wide() / 2.0) + (number - rarities.size() / 2.0) * 16.0 + 3.0, _middle() + 62.0)
		_pen.draw_rect(Rect2(at - Vector2.ONE, Vector2(12, 12)), Color.WHITE if number == _step else EDGE)
		_pen.draw_rect(Rect2(at, Vector2(10, 10)), rarity_color(rarities[number]) if number <= _step else Color("2b3757"))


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
