class_name MinePane
extends PixelPane
## The dirt wall of the look test. Drag up to look deeper. Digging comes in Milestone 1.

var _wall: MineWall
var _scroll := 0.0


func _init() -> void:
	super()
	_wall = MineWall.new(LookScreen.content().mine)
	view.add_world(_wall)


func _fit_world(world_size: Vector2i) -> void:
	_wall.fit(world_size)
	_pull(Vector2.ZERO)


func _pull(pixels: Vector2) -> void:
	_scroll = clampf(_scroll - pixels.y, 0.0, maxf(0.0, _wall.height() - size.y / pixel))
	_wall.top = floori(_scroll)
	view.slide(_scroll - _wall.top)
