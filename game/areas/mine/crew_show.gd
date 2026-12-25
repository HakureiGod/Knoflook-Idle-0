class_name MineCrewShow
extends RefCounted
## Everyone who digs in your shaft besides you: the Worker with a pickaxe, and the Drill with its rider.

## They dug something up for your book.
signal found(hit: Dictionary)

## The Worker stands on the pile of the night: how high, in art pixels, or 0.
var on_pile := 0:
	set(high):
		on_pile = high
		_helper.on_pile = high

var _helper: MineHelperShow
var _drill: MineDrillShow


func _init(rules: MineRules, bits: MineBits, wall: MineWall, falls: MineFalls, loot: MineLoot, effects: MineEffects) -> void:
	_helper = MineHelperShow.new(rules, bits, wall, falls, loot, effects)
	_drill = MineDrillShow.new(rules, bits, wall, falls, loot)
	_helper.found.connect(found.emit)
	_drill.found.connect(found.emit)


func join(figure: MineCrewDigger) -> void:
	_helper.join(figure)


func show_now(shown: bool) -> void:
	_helper.show_now(shown)
	_drill.show_now(shown)


func pass_time(delta: float, is_fight: bool) -> void:
	_helper.pass_time(delta, is_fight)
	_drill.is_paused = on_pile > 0
	_drill.pass_time(delta, is_fight)


func dodge(result: Dictionary) -> void:
	_helper.dodge(result)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	_drill.draw(on, corner)
	_helper.draw(on, corner)
