class_name WorkshopBenchShow
extends RefCounted
## What lies on the Anvil or the workbench: something that slowly gets its shape, or what is ready for you to take.

const BAR_SIZE := Vector2(34, 5)
const BAR_COLOR := Color("fee761")
const GOLD_COLOR := Color(1.0, 0.85, 0.35)

var bench: WorkshopBench
## Where it lies, set by the view.
var top := Vector2.ZERO

var _name: String
var _color: Color
## How high the word is over it while nothing is going on.
var _high: float
var _hand: MineHand


## color: of what you work on, such as hot metal.
func _init(shown: WorkshopBench, bench_name: String, color: Color, high: float, hand: MineHand) -> void:
	bench = shown
	_name = bench_name
	_color = color
	_high = high
	_hand = hand


## floor_y: where it stands on.
func box(floor_y: float) -> Rect2:
	return Rect2(top - Vector2(16.0, 24.0), Vector2(32.0, floor_y - top.y + 24.0))


func draw(on: CanvasItem, time: float) -> void:
	if bench.is_busy():
		var long := roundf(lerpf(8.0, 16.0, bench.share()))
		on.draw_rect(Rect2(top + Vector2(-long / 2.0 - 1.0, -5.0), Vector2(long + 2.0, 5.0)), Color.BLACK)
		on.draw_rect(Rect2(top + Vector2(-long / 2.0, -4.0), Vector2(long, 3.0)), _color if fmod(time, 0.5) < 0.3 else _color.lightened(0.25))
	elif bench.is_ready():
		var picture := GearPicture.of(bench.making())
		var up := roundf(sin(time * 3.5) * 2.0) + 4.0
		draw_rays(on, top - Vector2(0.0, up + picture.get_height() / 2.0), 13.0, time)
		on.draw_texture(picture, (top - Vector2(picture.get_width() / 2.0, picture.get_height() + up)).round())


func draw_sign(on: CanvasItem) -> void:
	var over := top - Vector2(0.0, 40.0)
	if bench.is_busy():
		draw_bar(on, over, null, NumberText.clock(bench.ready_in()), bench.share())
	elif bench.is_ready():
		draw_word(on, over, "Take it!")
		_hand.draw(on, top + Vector2(4.0, 4.0))
	else:
		draw_word(on, top - Vector2(0.0, _high), _name)


static func draw_rays(on: CanvasItem, at: Vector2, away: float, time: float) -> void:
	for number: int in 8:
		var way := Vector2.from_angle(number * TAU / 8.0 + time * 1.2)
		on.draw_line((at + way * away).round(), (at + way * (away + 5.0 + 2.0 * sin(time * 9.0 + number))).round(), GOLD_COLOR, 1.0)


static func draw_word(on: CanvasItem, at: Vector2, text: String) -> void:
	WorkshopSparks.write(on, (at - Vector2(WorkshopSparks.width_of(text) / 2.0, 0.0)).round(), text, PixelTheme.TEXT_COLOR)


## A small text with a bar under it. picture: can be null.
static func draw_bar(on: CanvasItem, at: Vector2, picture: Texture2D, text: String, share: float) -> void:
	var wide := WorkshopSparks.width_of(text) + (picture.get_width() + 3.0 if picture else 0.0)
	var left := roundf(at.x - wide / 2.0)
	if picture:
		on.draw_texture(picture, Vector2(left, at.y - 9.0))
		left += picture.get_width() + 3.0
	WorkshopSparks.write(on, Vector2(left, at.y - 1.0), text, PixelTheme.TEXT_COLOR)
	var bar := Rect2((at + Vector2(-BAR_SIZE.x / 2.0, 2.0)).round(), BAR_SIZE)
	on.draw_rect(bar.grow(1.0), Color.BLACK)
	on.draw_rect(bar, Color("333941"))
	on.draw_rect(Rect2(bar.position, Vector2(roundf(BAR_SIZE.x * share), BAR_SIZE.y)), BAR_COLOR)
