class_name ForestLook
extends LookScreen
## The small 3D forest clearing of the look test. Drag to look around.

var _clearing: Clearing


func _make_world() -> Node:
	_clearing = Clearing.new(content().clearing)
	return _clearing


func _fit() -> void:
	super()
	_clearing.fit(view.world_size())


func _set_look(settings: Dictionary) -> void:
	_clearing.set_look(settings)


func _pull(pixels: Vector2) -> void:
	_clearing.drag(pixels)
