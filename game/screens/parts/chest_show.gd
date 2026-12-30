class_name ChestShow
extends PrizeShow
## Opening the chest of a boss. You hit it until it bursts open, the reel stops at a prize, and that jumps out with
## everything else. The prize was decided before it starts.

## You see the prize. Fill in the rest now.
signal landed

const TAPS := 4

## The other items in it.
var rest: Array[String] = []
var title := "Boss chest"

var _prize: Dictionary
var _taps := 0


## prize: one of prizes, see ChestPrizes.
func _init(prize: Dictionary, prizes: Array[Dictionary], pixel: int) -> void:
	super(pixel)
	_prize = prize
	_add_button(Button.new(), "Go on", close)
	_scene.is_chest = true
	_scene.show_picture(picture_of(prize))
	_scene.reel.fill_prizes(prizes, prize)
	_start(prize.rank, 3, Part.TICKET)


## A heap of it, with this many in each row.
static func picture_of(prize: Dictionary) -> Texture2D:
	var one := Art.picture("worker_ticket" if prize.item == Tickets.ITEM else Content.item(prize.item).picture)
	var rows: Array = prize.get("heap", [1])
	if rows.size() == 1 and int(rows[0]) == 1:
		return one
	var edged := Outline.around(one, EDGE).get_image()
	var step := edged.get_size() - Vector2i(1, edged.get_height() / 3)
	var most := int(rows.max())
	var heap := Image.create_empty(step.x * most + 1, step.y * (rows.size() - 1) + edged.get_height(), false, Image.FORMAT_RGBA8)
	for row: int in rows.size():
		for number: int in int(rows[row]):
			var at := Vector2i(step.x * (most - int(rows[row])) / 2 + step.x * number, step.y * row)
			heap.blend_rect(edged, Rect2i(Vector2i.ZERO, edged.get_size()), at)
	return ImageTexture.create_from_image(heap)


func _pressed() -> void:
	if _scene.part != Part.TICKET:
		tap()
		return
	_taps += 1
	_scene.torn = float(_taps) / TAPS
	Sounds.play("hit_metal", 0.6, 0.7 + 0.12 * _taps)
	Sounds.play("worker_land", 0.4 + 0.1 * _taps, 0.9 + 0.1 * _taps)
	Input.vibrate_handheld(20 + 15 * _taps)
	_scene.shake(1.0 + 0.7 * _taps)
	_scene.hit()
	_scene.burst(_scene.middle(), PrizeScene.LIGHT, 6 * _taps, 50.0 + 10.0 * _taps)
	if _taps >= TAPS:
		Sounds.play("chest")
		Sounds.play("ticket_burst")
		Input.vibrate_handheld(120)
		_scene.flash(Color.WHITE)
		_scene.burst(_scene.middle(), Color("feae34"), 60, 90.0)
		_scene.begin(Part.TORN)


func _after_reel() -> void:
	_reveal()


func _on_landed() -> void:
	landed.emit()
	if _prize.item == Bag.GOLD:
		Sounds.play("coins")
	for time: int in 2:
		for item: String in rest:
			_scene.throw(picture_of({"item": item}))


func _draw_words() -> void:
	match _scene.part:
		Part.TICKET:
			_text(title, -62.0, Color.WHITE, true)
			_text("Tap it open", 62.0, Color.WHITE)
		Part.REEL: _text("What is your prize?", -58.0, Color.WHITE)
		Part.PRIZE:
			if _has_landed:
				_tell_prize(_scene.age - LANDS_AT)


func _tell_prize(since: float) -> void:
	_text(_prize.name, -58.0, _color.lightened(0.15), true)
	if _prize.item == Tickets.ITEM:
		_text("Open it in your Barracks", 50.0, Color.WHITE)
		return
	var counted := clampf((since - 0.25) / COUNTS_FOR, 0.0, 1.0)
	var y := _text("+%s %s" % [NumberText.short(maxi(1, roundi(_prize.count * counted))), Content.item_name(_prize.item).to_lower()], 50.0, NAME)
	if since > 0.9:
		_text("And the rest of the chest", y + 4.0, SOFT)
