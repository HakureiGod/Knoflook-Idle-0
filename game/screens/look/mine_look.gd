class_name MineLook
extends LookScreen
## The dirt wall of the look test. Drag up to look deeper.

var _wall: MineWall
var _scroll := 0.0


func _make_world() -> Node:
	_wall = MineWall.new(content().mine)
	return _wall


func _fit() -> void:
	super()
	_wall.fit(view.world_size())
	_pull(Vector2.ZERO)


func _set_look(settings: Dictionary) -> void:
	_wall.set_look(settings)


func _pull(pixels: Vector2) -> void:
	_scroll = clampf(_scroll - pixels.y, 0.0, maxf(0.0, _wall.height() - size.y / pixel))
	_wall.top = floori(_scroll)
	view.slide(_scroll - _wall.top)
