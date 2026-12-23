class_name ForestPane
extends PixelPane
## The small 3D forest clearing of the look test. Drag to look around.

var _clearing: Clearing


func _init() -> void:
	super()
	_clearing = Clearing.new(LookScreen.content().clearing)
	view.add_world(_clearing)


func _fit_world(world_size: Vector2i) -> void:
	_clearing.fit(world_size)


func _pull(pixels: Vector2) -> void:
	_clearing.drag(pixels)
