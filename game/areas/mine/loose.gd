class_name MineLoose
extends RefCounted
## Which columns lost their support, and how long each still trembles before it falls.

## You can be sure of these: seconds for dirt beside you, over you, and in a column you are digging.
var _content: Dictionary = AreaList.content("mine")
var _ground: MineGround
var _seconds: Dictionary[int, float] = {}


func _init(ground: MineGround) -> void:
	_ground = ground


func has(column: int) -> bool:
	return _seconds.has(column)


func clear() -> void:
	_seconds.clear()


## If you are right under the dirt that hangs in this column.
func is_over(digger: Vector2i, column: int) -> bool:
	var bottom := _ground.hanging(column)
	return bottom != MineGround.NONE and digger.x == column and digger.y > bottom


## Every column with dirt over an open place starts to tremble: long when you are under it, and only a
## moment when you are digging it away yourself.
func find(digger: Vector2i, dug: Array[int]) -> void:
	for column: int in MineGround.COLUMNS:
		if _ground.hanging(column) == MineGround.NONE:
			_seconds.erase(column)
			continue
		var trembles := float(_content.tremble_seconds)
		if is_over(digger, column):
			trembles = float(_content.tremble_above_you)
		elif column in dug:
			trembles = float(_content.tremble_you_dig)
		_seconds[column] = minf(_seconds.get(column, INF), trembles)


## You just came under it, so you get the long warning.
func wait_over(digger: Vector2i) -> void:
	if is_over(digger, digger.x):
		_seconds[digger.x] = float(_content.tremble_above_you)


## You made it fall yourself, so no long warning.
func hurry(column: int) -> void:
	if has(column):
		_seconds[column] = float(_content.tremble_seconds)


func seconds_to_next() -> float:
	return INF if _seconds.is_empty() else _seconds.values().min()


## True when this column falls now. One that got support in the meantime never does.
func falls_after(column: int, seconds: float) -> bool:
	if not has(column):
		return false
	_seconds[column] -= seconds
	return _seconds[column] <= Clock.SAME_MOMENT and _seconds.erase(column)
