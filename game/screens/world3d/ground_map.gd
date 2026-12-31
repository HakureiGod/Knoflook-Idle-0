class_name GroundMap
extends RefCounted
## A place as squares: what the ground is, what stands on it, and where you can walk.
## One square is one metre in the 3D world, 16 pixels in the art. From Knoflook Nights.

const GRASS := "."
const LIGHT_GRASS := ","
const WATER := "~"
## Water you can wade through.
const SHALLOW := "-"
## Water with a bridge over it.
const BRIDGE := "="
const WET: Array[String] = [WATER, SHALLOW, BRIDGE]

## What each letter in "things" stands for: the pictures it can use.
const THINGS: Dictionary[String, String] = {
	"o": "oak_tree", "u": "bush", "g": "grass", "r": "forest_rock", "c": "forest_rock_cracked",
	"s": "oak_stump", "k": "small_rock", "T": "oak_tree", "D": "oak_tree",
	"w": "willow_tree", "W": "willow_tree", "V": "willow_tree", "e": "reed", "l": "lily",
}
## Trees you can chop. The others are the edge of the forest.
const CHOPPED: Array[String] = ["T", "D", "W", "V"]
## You can't walk through these.
const SOLID: Array[String] = ["o", "u", "r", "c", "s", "T", "D", "w", "W", "V"]

var columns: int = 0
var rows: int = 0
var errors: PackedStringArray = []

var _ground: PackedStringArray = []
var _things: PackedStringArray = []


## data: {"ground": rows of letters, "things": rows of letters}.
func _init(data: Dictionary) -> void:
	_ground = PackedStringArray(data.get("ground", []))
	_things = PackedStringArray(data.get("things", []))
	rows = _ground.size()
	columns = _ground[0].length() if rows > 0 else 0
	if columns == 0:
		errors.append("there is no ground")
	if _things.size() != rows:
		errors.append("there are %d rows of things for %d rows of ground" % [_things.size(), rows])
	for row: String in _ground + _things:
		if row.length() != columns:
			errors.append("row '%s' has %d squares instead of %d" % [row, row.length(), columns])


## The ground at a square. Outside the map everything is grass (the forest around it).
func ground_at(column: int, row: int) -> String:
	return _ground[row][column] if is_inside(column, row) else GRASS


## The letter of what stands on a square, or "" for nothing.
func thing_at(column: int, row: int) -> String:
	var letter := _things[row][column] if is_inside(column, row) else ""
	return letter if THINGS.has(letter) else ""


func is_inside(column: int, row: int) -> bool:
	return column >= 0 and row >= 0 and column < columns and row < rows


func can_walk(column: int, row: int) -> bool:
	return (is_inside(column, row) and ground_at(column, row) != WATER
		and thing_at(column, row) not in SOLID)


## If this square is drawn as water.
func is_wet(column: int, row: int) -> bool:
	return ground_at(column, row) in WET


## For every square, how many squares it is from the shore (0 on land and in shallow water), row by row.
func shore_distance() -> PackedInt32Array:
	var distance := PackedInt32Array()
	distance.resize(columns * rows)
	distance.fill(-1)
	var queue: Array[Vector2i] = []
	for row: int in rows:
		for column: int in columns:
			if ground_at(column, row) not in [WATER, BRIDGE]:
				distance[row * columns + column] = 0
				queue.append(Vector2i(column, row))
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var other := cell + side
			if is_inside(other.x, other.y) and distance[other.y * columns + other.x] < 0:
				distance[other.y * columns + other.x] = distance[cell.y * columns + cell.x] + 1
				queue.append(other)
	return distance
