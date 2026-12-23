class_name PixelPane
extends Control
## A part of the screen with a world in sharp art pixels, that you can drag and tap.

## A finger that moves less than this between down and up is a tap, in art pixels.
const TAP_ROOM := 4.0

var view := PixelView.new()
var pixel := 1

var _drag := FingerDrag.new()
var _pressed_at := Vector2.ZERO


func _init() -> void:
	clip_contents = true
	add_child(view)
	resized.connect(func() -> void: fit(pixel))


## Shows the world again for this size of the pane and of its art pixels.
func fit(pixel_size: int) -> void:
	pixel = pixel_size
	if size.x >= 1.0 and size.y >= 1.0:
		view.fit(Vector2i(size), pixel)
		_fit_world(view.world_size())


## The world's picture has this size now, in art pixels. Override it.
func _fit_world(_world_size: Vector2i) -> void:
	pass


## The finger moved this many art pixels. Override it.
func _pull(_pixels: Vector2) -> void:
	pass


## A tap at this art pixel of the picture. Override it.
func _tap(_at: Vector2i) -> void:
	pass


func _gui_input(event: InputEvent) -> void:
	_drag.read(event)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_pressed_at = button.position
		elif button.position.distance_to(_pressed_at) < TAP_ROOM * pixel:
			_tap(Vector2i(button.position / pixel))


func _process(delta: float) -> void:
	var moved := _drag.take(delta)
	if moved != Vector2.ZERO:
		_pull(moved / pixel)
