class_name ForestSwing
extends RefCounted
## The beat of chopping. The axe goes up and comes down by itself. Tap while it flashes at its highest, and it comes
## down at once and harder. Good ones in a row hit harder and harder, and the last one of a row is a big swing.

signal struck(times: float, is_good: bool, is_big: bool)
## You tapped before the axe was up. This swing can't be a good one any more.
signal too_early

## Good hits in a row.
var row := 0

var _content: Dictionary
## How long each swing takes next to a plain one, over and over: the rhythm of this tree.
var beats: Array = [1.0]

var _beat := 0
var _up_for := 0.0
var _was_early := false


func _init(content: Dictionary) -> void:
	_content = content


## Starts the axe at the bottom. The row stays, so you can take it along to the next tree.
func start(rhythm := beats) -> void:
	beats = rhythm
	_beat = 0
	_lift()


func _lift() -> void:
	_up_for = 0.0
	_was_early = false


func _next() -> void:
	_beat = (_beat + 1) % beats.size()
	_lift()


## How long this swing takes.
func seconds() -> float:
	return float(_content.seconds) * float(beats[_beat])


## How far this swing is, 0 to 1.
func share() -> float:
	return _up_for / seconds()


func is_flashing() -> bool:
	return not _was_early and share() >= float(_content.flashes_from) and share() < float(_content.flashes_until)


## The next good hit is the big one.
func is_big_next() -> bool:
	return row == int(_content.row) - 1


func pass_time(delta: float) -> void:
	_up_for += delta
	if share() >= 1.0:
		row = 0
		_next()
		struck.emit(1.0, false, false)


func tap() -> void:
	if not is_flashing():
		if share() < float(_content.flashes_from) and not _was_early:
			_was_early = true
			row = 0
			too_early.emit()
		return
	row += 1
	var is_big := row >= int(_content.row)
	var times := float(_content.big) if is_big else float(_content.good) + (row - 1) * float(_content.more_each)
	if is_big:
		row = 0
	_next()
	struck.emit(times, true, is_big)
