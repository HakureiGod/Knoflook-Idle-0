class_name ForestMerchantShow
extends Node3D
## The merchant and his cart: they roll out of the wood in the morning, stand on your camp, and roll back when it gets
## dark.

const PERSON := "forest_merchant"
const CART := "trade_cart_%d"
const FAR := 9.0  # metres: from his place to between the trees
const CART_AT := -0.55  # metres from the middle
const PERSON_AT := 1.45
const TURNS_EACH := 0.14  # seconds for one picture of the wheels
const HIDDEN := Vector3(-500.0, 0.0, -500.0)

var _rules: ForestRules
var _batch: SpriteBatch
var _time := 0.0
var _creaks_in := 0.0


## light: gives a look the light of this place.
func _init(rules: ForestRules, light: Callable) -> void:
	_rules = rules
	_batch = SpriteBatch.new(SpriteSheet.new({&"person": Art.picture(PERSON), &"cart_1": Art.picture(CART % 1), &"cart_2": Art.picture(CART % 2)}), 2)
	_batch.add(&"cart_1", HIDDEN)
	_batch.add(&"person", HIDDEN)
	add_child(_batch)
	light.call(_batch.look())


func is_shown() -> bool:
	return _rules.merchant.away_share() < 1.0


## The middle of him and his cart now.
func middle() -> Vector2:
	return ForestMerchant.place() - Vector2(FAR * _rules.merchant.away_share(), 0.0)


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 600.0)
	if not is_shown():
		_batch.move(0, HIDDEN)
		_batch.move(1, HIDDEN)
		return
	var rolls := _rules.merchant.away_share() > 0.0
	var step := floori(_time / TURNS_EACH) % 2
	var at := middle()
	_batch.show_picture(0, &"cart_2" if rolls and step == 1 else &"cart_1")
	_batch.move(0, Vector3(at.x + CART_AT, 0.0, at.y))
	_batch.move(1, Vector3(at.x + PERSON_AT, 0.12 * step if rolls else 0.0, at.y + 0.05))
	_creaks_in -= delta
	if rolls and _creaks_in <= 0.0 and is_visible_in_tree() and _rules.you_at.distance_to(at) < 16.0:
		_creaks_in = 0.55
		Sounds.play("cart", 0.25)


## On the screen, from the middle of his place.
static func box() -> Rect2:
	var cart := Art.picture(CART % 1).get_size()
	return Rect2(-cart.x / 2.0 - 9.0, -cart.y, cart.x + 26.0, cart.y)


## His name over the cart, yellow when there is something you can swap or pay.
func draw(on: CanvasItem, world: ForestWorld, effects: ForestEffects) -> void:
	if _rules.merchant.is_here():
		var at := world.on_screen(middle()) - Vector2(4.0, Art.picture(CART % 1).get_height() + 4.0)
		effects.draw_text(on, at, "Merchant", Color("ffd23f") if _rules.merchant.has_deal() else Color.WHITE)
