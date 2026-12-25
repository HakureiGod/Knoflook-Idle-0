class_name ThingButtons
extends VBoxContainer
## Right over your bag: your dynamite and your ore magnets, with how many you have. Each is only there when you have one.

const EDGE := 4  # art pixels to the side of the screen
const OFF := Color(0.55, 0.55, 0.6)
const GLOW := Color(1.0, 0.8, 0.3)
const GLOWS_EVERY := 1.0  # seconds

## In a fight, a side cave and other special moments they are away.
var are_off := false

var _rules: MineRules
var _over: Control
var _pixel := 1
var _time := 0.0
var _dynamite := TabButton.new("", Content.item(MineThings.DYNAMITE).picture)
var _magnet := TabButton.new("", Content.item(MineThings.MAGNET).picture)


## over: the buttons they stand on.
func _init(rules: MineRules, over: Control, blast: MineBlastShow, digger: MineDigger, bits: MineBits) -> void:
	_rules = rules
	_over = over
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for button: TabButton in [_magnet, _dynamite]:
		button.visible = false
		add_child(button)
	_dynamite.outline_picture()
	_dynamite.pressed.connect(blast.throw)
	_magnet.pressed.connect(_use_magnet.bind(digger, bits))


func fit(pixel: int) -> void:
	_pixel = pixel
	add_theme_constant_override("separation", 2 * pixel)
	for button: TabButton in [_magnet, _dynamite]:
		button.fit(pixel)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, GLOWS_EVERY)
	var things := _rules.things
	_dynamite.visible = not are_off and things.count(MineThings.DYNAMITE) > 0
	_dynamite.text = str(things.count(MineThings.DYNAMITE))
	_switch(_dynamite, things.can_use(MineThings.DYNAMITE))
	var is_on := things.is_magnet_on()
	_magnet.visible = not are_off and (things.count(MineThings.MAGNET) > 0 or is_on or things.is_magnet_waiting())
	_magnet.text = "x2" if is_on else "Next" if things.is_magnet_waiting() else str(things.count(MineThings.MAGNET))
	_switch(_magnet, things.can_use(MineThings.MAGNET))
	if is_on:
		_magnet.modulate = Color.WHITE.lerp(GLOW, 0.5 - 0.5 * cos(_time / GLOWS_EVERY * TAU))
	size = Vector2.ZERO
	position = Vector2(EDGE * _pixel, _over.position.y - size.y - 2 * _pixel).round()


func _use_magnet(digger: MineDigger, bits: MineBits) -> void:
	if not _rules.things.use_magnet():
		return
	Sounds.play("bonus")
	bits.ring(_rules.digger)
	bits.shout(digger.middle() + Vector2(0.0, -26.0), "All ore x2!" if _rules.things.is_magnet_on() else "Next room: ore x2!", GLOW)


func _switch(button: TabButton, on: bool) -> void:
	button.disabled = not on
	button.modulate = Color.WHITE if on else OFF
