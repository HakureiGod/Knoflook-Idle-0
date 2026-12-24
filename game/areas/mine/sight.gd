class_name MineSight
extends RefCounted
## Which ores you can see: the ones with an open side, and the veins your amethyst lights up.

var _ground: MineGround
## Where the lit blocks were at first.
var _lit: Dictionary[Vector2i, bool] = {}


func _init(ground: MineGround) -> void:
	_ground = ground


## Lights up the whole vein of a block that was here at first.
func light_vein(origin: Vector2i) -> void:
	for cell: Vector2i in _ground.ores.vein_at(origin):
		_lit[cell] = true


func forget() -> void:
	_lit.clear()


## Blocks of lit veins that are still there: {cell: ore}.
func lit() -> Dictionary[Vector2i, String]:
	return _ores_where(func(cell: Vector2i) -> bool: return _lit.has(_ground.origin(cell)))


## Ores you see because one of their sides is open: {cell: ore}.
func uncovered() -> Dictionary[Vector2i, String]:
	return _ores_where(is_uncovered)


## Every ore of the room, for in the dark.
func all() -> Dictionary[Vector2i, String]:
	return _ores_where(func(_cell: Vector2i) -> bool: return true)


func is_uncovered(cell: Vector2i) -> bool:
	return MineWays.SIDES.any(func(side: Vector2i) -> bool: return _ground.is_open(cell + side))


func _ores_where(shows: Callable) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	for cell: Vector2i in _ground.dirt_left():
		var ore := _ground.ore_at(cell)
		if not ore.is_empty() and shows.call(cell):
			found[cell] = ore
	return found


## Things for your book that you see, because one of their sides is open: {cell: find}.
func finds(book: Book, hidden: MineFinds) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	if hidden.cell_in(_ground.room) == MineFinds.NO_CELL:
		return found
	for cell: Vector2i in _ground.dirt_left():
		var find := hidden.find_at(cell, book)
		if not find.is_empty() and is_uncovered(cell):
			found[cell] = find
	return found
