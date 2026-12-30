class_name PixelView
extends TextureRect
## Draws a 2D or 3D world small and shows it enlarged, so every art pixel is a sharp square.
## From Knoflook Nights' RetroScreen. Texts and buttons stay outside it.

var _viewport := SubViewport.new()
var _pixel := 1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	texture = _viewport.get_texture()


func add_world(world: Node) -> void:
	_viewport.add_child(world)


## Where the world draws nothing you see what is behind it.
func make_clear() -> void:
	_viewport.transparent_bg = true


## A hidden world isn't drawn and stands still.
func set_active(active: bool) -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	_viewport.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


## The size of the world's picture in art pixels.
func world_size() -> Vector2i:
	return _viewport.size


## Covers a screen of this size, in real pixels.
func fit(screen: Vector2i, pixel: int) -> void:
	_pixel = pixel
	# One extra row for slide(). Even sizes keep a 3D camera's middle between two pixels.
	_viewport.size = Vector2i((Vector2(screen) / pixel / 2.0).ceil()) * 2 + Vector2i(0, 2)
	size = Vector2(_viewport.size * pixel)
	slide(0.0)


## Moves the picture up by a part of an art pixel (0 to 1), so slow scrolling is smooth.
func slide(part: float) -> void:
	position = Vector2(0.0, -roundf(part * _pixel))
