class_name Reel
extends RefCounted
## A row of cards behind a small window that rolls past and stops at the prize. The prize is known before it rolls.
## Nothing close to it ever looks better, so it never seems as if you just missed something.

const PITCH := 34  # art pixels from one card to the next
const CARDS := 34
## The prize is this many cards from the end.
const AFTER := 4
const NEAR := 3  # you see these beside it when it stops
const HIGH := 40
const WIDEST := 160
const EDGE := Color("181425")
const FRAME := Color("ead4aa")
const INSIDE := Color("262b44")
const CARD := Color("8b9bb4")
const SLOWS := 3.2

## Each {picture, color}.
var cards: Array[Dictionary] = []
var _last := -1


static func prize_place() -> int:
	return CARDS - AFTER


## How many cards still have to come at this share.
static func left(share: float) -> float:
	return pow(1.0 - clampf(share, 0.0, 1.0), SLOWS) * prize_place()


## All prizes by their chances, but none that is better than yours close to it. Each {item, chance, rank}.
func fill_prizes(prizes: Array[Dictionary], prize: Dictionary) -> void:
	cards.clear()
	_last = -1
	var ranks: Array = Content.file("workers").rarities.keys()
	var luck := RandomNumberGenerator.new()
	for number: int in CARDS:
		var from := prizes
		if absi(number - prize_place()) <= NEAR:
			from = prizes.filter(func(other: Dictionary) -> bool: return ranks.find(other.rank) <= ranks.find(prize.rank))
		var card := prize
		if number != prize_place():
			card = from[luck.rand_weighted(PackedFloat32Array(from.map(func(other: Dictionary) -> float: return other.chance)))]
		cards.append({"picture": ChestShow.picture_of(card), "color": PrizeShow.rarity_color(card.rank)})


## Anyone could be on the cards, and this Worker where it stops. All cards have the same colour.
func fill(worker: Worker) -> void:
	cards.clear()
	_last = -1
	for number: int in CARDS:
		var is_prize := number == prize_place()
		cards.append({"color": CARD, "picture": WorkerPicture.make(worker.color if is_prize else Content.file("workers").colors.pick_random(),
			worker.face if is_prize else randi_range(1, Crew.FACES), "stand")})


## Draws it with its middle here. open: 0 to 1, it opens from the middle. share: 0 to 1, how far it rolled.
## Returns true when another card comes under the pointer.
func draw(on: CanvasItem, middle: Vector2, wide: float, open: float, share: float) -> bool:
	var width := roundf(minf(wide, WIDEST) * open / 2.0) * 2.0
	if width < 8.0:
		return false
	var at := Rect2(middle.x - width / 2.0, roundf(middle.y - HIGH / 2.0), width, HIGH)
	on.draw_rect(Rect2(at.position + Vector2(1, -1), at.size + Vector2(-2, 2)), EDGE)
	on.draw_rect(Rect2(at.position + Vector2(-1, 1), at.size + Vector2(2, -2)), EDGE)
	on.draw_rect(at, FRAME)
	on.draw_rect(at.grow(-2.0), EDGE)
	var inside := at.grow(-3.0)
	on.draw_rect(inside, INSIDE)
	if open < 1.0:
		return false
	var rolled := prize_place() - left(share)
	for number: int in cards.size():
		_draw_card(on, cards[number], roundf(middle.x + (number - rolled) * PITCH), inside)
	for row: int in 5:
		on.draw_rect(Rect2(middle.x - 4.0 + row, at.position.y - 3.0 + row, 9 - 2 * row, 1), Color.WHITE)
		on.draw_rect(Rect2(middle.x - 4.0 + row, at.end.y + 2.0 - row, 9 - 2 * row, 1), Color.WHITE)
	var now := roundi(rolled)
	var is_next := now != _last
	_last = now
	return is_next


func _draw_card(on: CanvasItem, card: Dictionary, x: float, inside: Rect2) -> void:
	var place := Rect2(x - 16.0, inside.position.y + 1.0, 32.0, inside.size.y - 2.0).intersection(inside)
	if place.size.x <= 0.0:
		return
	var color: Color = card.color
	on.draw_rect(place, color.darkened(0.62))
	on.draw_rect(Rect2(place.position.x, place.end.y - 3.0, place.size.x, 3.0), color)
	var picture: Texture2D = card.picture
	var whole := Rect2((Vector2(x, inside.get_center().y - 2.0) - picture.get_size() / 2.0).round(), picture.get_size())
	var seen := whole.intersection(inside)
	if seen.size.x > 0.0:
		on.draw_texture_rect_region(picture, seen, Rect2(seen.position - whole.position, seen.size))
