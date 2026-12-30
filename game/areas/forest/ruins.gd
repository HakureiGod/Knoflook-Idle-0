class_name ForestRuins
extends RefCounted
## Old ruins between the trees. There is something under the stones now and then, and there are six old notes.

const NOTES := "notes"

var _content: Dictionary = AreaList.content("forest").ruins
var _rules: ForestRules
var _luck := RandomNumberGenerator.new()
## Seconds until there is something again, for the ones you searched.
var _fills_in: Dictionary[String, float] = {}


func _init(rules: ForestRules) -> void:
	_rules = rules
	_luck.randomize()


func has_find(id: String) -> bool:
	return _fills_in.get(id, 0.0) <= 0.0


## Under the stones: {item, count, note: or "", full: the set it made full, or ""}, or {} when there is nothing.
## The first time in each ruin there is always a note.
func search(id: String) -> Dictionary:
	if not has_find(id):
		return {}
	var is_first := not _fills_in.has(id)
	_fills_in[id] = float(_content.fills_seconds)
	var prizes: Array = _content.prizes
	var prize: Dictionary = prizes[_luck.rand_weighted(PackedFloat32Array(prizes.map(func(one: Dictionary) -> float: return one.chance)))]
	var count := _rules.book.more(Book.GOLD, int(prize.count)) if prize.item == Bag.GOLD else int(prize.count)
	_rules.earn(prize.item, count)
	var note := next_note() if is_first or _luck.randf() < float(_content.note_chance) else ""
	return {"item": prize.item, "count": count, "note": note, "full": _rules.book.add(note) if note != "" else ""}


## The notes tell a story, so they come in order.
func next_note() -> String:
	for note: String in Book.sets()[NOTES].finds:
		if not _rules.book.has(note):
			return note
	return ""


func fill() -> void:
	for id: String in _fills_in:
		_fills_in[id] = 0.0


func run(seconds: float) -> void:
	for id: String in _fills_in:
		_fills_in[id] = maxf(0.0, _fills_in[id] - seconds)


func to_data() -> Dictionary:
	return Dictionary(_fills_in.duplicate())


func from_data(saved: Dictionary) -> void:
	_fills_in.clear()
	for id: String in saved:
		if ForestPlaces.is_ruin(id):
			_fills_in[id] = float(saved[id])
