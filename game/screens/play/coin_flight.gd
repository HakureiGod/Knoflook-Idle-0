class_name CoinFlight
extends Control
## Coins that fly from a button to your gold at the top.

const MOST := 12
const GOLD_PER_COIN := 4.0
const FLIGHT := 0.45
const NEXT_AFTER := 0.035
const SPREAD := 16.0  # art pixels
const TURNS: Array[String] = ["coin_1", "coin_2", "coin_3", "coin_2"]
const TURNS_PER_SECOND := 14.0

var pixel := 1

var _coins: Array[Dictionary] = []
var _waits := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func fly(gold: int, from: Vector2, to: Vector2) -> void:
	_waits = FLIGHT
	for number: int in clampi(ceili(gold / GOLD_PER_COIN), 1, MOST):
		var side := Vector2.from_angle(randf() * TAU) * randf_range(4.0, SPREAD) * pixel
		_coins.append({"from": from, "over": from + side * 2.0, "to": to, "age": -number * NEXT_AFTER})


## If coins are on their way and none has arrived yet.
func is_first_flying() -> bool:
	return _waits > 0.0


func _process(delta: float) -> void:
	_waits -= delta
	if _coins.is_empty():
		return
	for coin: Dictionary in _coins:
		coin.age += delta
	_coins = _coins.filter(func(coin: Dictionary) -> bool: return coin.age < FLIGHT)
	queue_redraw()


func _draw() -> void:
	for coin: Dictionary in _coins:
		if coin.age < 0.0:
			continue
		var share: float = coin.age / FLIGHT
		var first: Vector2 = coin.from.lerp(coin.over, share)
		var at := first.lerp(coin.over.lerp(coin.to, share), share)
		var picture := Art.picture(TURNS[int(coin.age * TURNS_PER_SECOND) % TURNS.size()])
		var size := picture.get_size() * pixel
		draw_texture_rect(picture, Rect2((at - size / 2.0).round(), size), false)
