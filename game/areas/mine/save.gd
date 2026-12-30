class_name MineSave
extends RefCounted
## The mine's part of the save file.

## Before 0.3.6 every room had 5 rows, and the first gate was in the room of row 100.
const FIRST_ROOM_ROWS := 5
const FIRST_GATE_ROW := 100


static func to_data(rules: MineRules) -> Dictionary:
	var data := {"broken": rules.broken, "seed": rules.seed_number, "pickaxe": rules.pickaxe.to_data(),
		"charges": rules.charges.to_data(), "caves": rules.caves.to_data(), "events": rules.events.to_data(),
		"door": rules.door.to_data(), "gate": rules.gate.to_data(), "deep_gate": rules.deep_gate.to_data(), "arm": rules.arm.to_data(),
		"things": rules.things.to_data(), "drill": rules.drill.to_data(), "slimes": rules.slimes.beaten}
	data.merge(rules.gate.place_to_data())
	data.room_rows = int(AreaList.content("mine").room_rows)
	return data


## In a save with rooms of another length, all floors lay somewhere else. You start in a fresh room about as deep as
## you were, on the same side of the gates. Everything that was tied to a room is forgotten.
static func _with_other_rooms(rules: MineRules, data: Dictionary) -> Dictionary:
	var was := int(data.get("room_rows", FIRST_ROOM_ROWS)) + 1
	var now := int(AreaList.content("mine").room_rows) + 1
	if was == now or not data.has("room"):
		return data
	var gate := rules.gate.room()
	var deep := rules.deep_gate.room()
	var old := int(data.room)
	var old_gate := FIRST_GATE_ROW / was
	var room := roundi(float(old * was) / now)
	if old == old_gate:
		room = gate
	elif old < old_gate:
		room = mini(room, gate - 1)
	elif old == int(rules.deep_gate.depth()) / was:
		room = deep
	elif old * was <= rules.deep_gate.depth():
		room = clampi(room, gate + 1, deep - 1)
	var changed := data.duplicate(true)
	changed.merge({"room": room, "rows": {}, "added": [], "digger": [MineRules.START.x, room * now - 1], "room_rows": now - 1}, true)
	if not changed.get("caves", {}).get("inside", {}).is_empty():
		# The cave you were in comes back later.
		var arm: Dictionary = changed.get("arm", {})
		arm.caves = int(arm.get("caves", 0)) + 1
		changed.arm = arm
	for part: String in ["caves", "events"]:
		for key: String in ["room", "asked", "inside", "skipped"]:
			changed.get(part, {}).erase(key)
	changed.door = {}
	changed.things = {}
	return changed


static func from_data(rules: MineRules, data: Dictionary) -> void:
	var ground := rules.ground
	data = _with_other_rooms(rules, data)
	rules.broken = int(data.get("broken", 0))
	# Before there were parts, only the sharpness was saved.
	rules.pickaxe.from_data(data.get("pickaxe", {"sharpened": data.get("sharpened", 0)}))
	rules.caves.from_data(data.get("caves", {}))
	rules.events.from_data(data.get("events", {}))
	# Before 0.1.18, only the room of the last door was saved.
	var door: Variant = data.get("door", {})
	rules.door.from_data(door if door is Dictionary else {"room": door})
	rules.arm.from_data(data.get("arm", {}))
	rules.things.from_data(data.get("things", {}))
	rules.drill.from_data(data.get("drill", {}))
	rules.slimes.beaten = int(data.get("slimes", 0))
	if data.has("seed"):
		rules.set_seed(int(data.seed))
	# A save from before there were rooms: a fresh room, about as deep as you were.
	var room := int(data.get("room", ground.room_of(maxi(0, int(data.get("deepest", 0))))))
	# Before 0.2.11 you could dig on past the second gate. Then you start in its room, a fresh one.
	var is_too_deep := room > rules.deep_gate.room()
	if is_too_deep:
		room = rules.deep_gate.room()
		data = data.merged({"rows": {}, "added": [], "by_itself": false, "waits": false, "digger": [MineRules.START.x, -1]}, true)
		rules.caves.forget()
	ground.go_to_room(room)
	rules.deep_gate.was_deeper = is_too_deep
	ground.is_by_itself = data.get("by_itself", false)
	rules.gate.from_data(data.get("gate", {}))
	rules.deep_gate.from_data(data.get("deep_gate", {}))
	# Before 0.2.13 the gates kept this.
	if data.get("waits", data.get("gate", {}).get("waits", false) or data.get("deep_gate", {}).get("waits", false)):
		rules.gate_here().make_waiting_room()
	rules.charges.from_data(int(data.get("charges", 0)))  # after the gate, that can give you more of them
	if data.has("room"):
		ground.added_from_data(data.get("added", []))
		# A save from before there were ores: the same room, but fresh.
		ground.from_data(data.rows if data.has("seed") else {})
	var at: Array = data.get("digger", [MineRules.START.x, MineRules.START.y])
	var digger := Vector2i(int(at[0]), int(at[1]))
	if not rules.is_open_cell(digger) or digger.y < ground.top() - 1:
		digger = Vector2i(MineRules.START.x, ground.top() - 1)
	rules.arrive(digger)
	rules.check_cleared()
