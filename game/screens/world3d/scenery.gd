class_name Scenery
extends RefCounted
## Decides which pictures stand where: the things drawn on the map without the trees you can chop, and thick forest all round it.
## From Knoflook Nights.

const FOREST_WIDTH := 20.0
const FOREST_STEP := 1.5
const TREE := "oak_tree"
const BUSH := "bush"
const TREE_SHARE := 0.8
## These bend in the wind.
const BENDING: Array[String] = ["oak_tree", "bush", "grass", "willow_tree", "reed"]

## Each: {picture: String, foot: Vector3}
var items: Array[Dictionary] = []

var _luck := RandomNumberGenerator.new()


## low: how far the water lies under the land, for what stands in it.
func _init(map: GroundMap, low := 0.0) -> void:
	_luck.seed = 11
	for row: int in map.rows:
		for column: int in map.columns:
			var letter := map.thing_at(column, row)
			if not letter.is_empty() and letter not in GroundMap.CHOPPED:
				_add(GroundMap.THINGS[letter], column + 0.5, row + 0.6, 0.15, -low if map.is_wet(column, row) else 0.0)
	_add_forest(map)


func _add_forest(map: GroundMap) -> void:
	var inside := Rect2(0.0, 0.0, map.columns, map.rows)
	var z := -FOREST_WIDTH
	while z < map.rows + FOREST_WIDTH:
		var x := -FOREST_WIDTH
		while x < map.columns + FOREST_WIDTH:
			if not inside.grow(0.4).has_point(Vector2(x, z)):
				_add(TREE if _luck.randf() < TREE_SHARE else BUSH, x, z, 0.4)
			x += FOREST_STEP
		z += FOREST_STEP


func _add(picture: String, x: float, z: float, loose: float, y := 0.0) -> void:
	items.append({"picture": picture, "foot": Vector3(
		x + _luck.randf_range(-loose, loose), y, z + _luck.randf_range(-loose, loose))})
