class_name MineDoor
extends RefCounted
## The mystery door: now and then it stands on the stone floor of a room you just cleared, and the floor waits.
## Behind it is a vault: take some gold and leave, or dig for more and risk getting nothing.

const NO_ROOM := -1

var _content: Dictionary = AreaList.content("mine").door
var _ground: MineGround
var _caves: MineCaves
## 0 is a mine without doors.
var _seed := 0
var _done_room := NO_ROOM
## You can ask for a door in this room.
var _asked_room := NO_ROOM


func _init(ground: MineGround, caves: MineCaves) -> void:
	_ground = ground
	_caves = caves


func set_seed(number: int) -> void:
	_seed = number


## If this room has a door: one in every few rooms, and never together with a side cave.
func is_in_room(room: int) -> bool:
	if room == _asked_room:
		return true
	if _seed == 0 or _ground.is_quiet(room):
		return false
	var every := int(_content.every)
	var part := room / every
	var chosen := part * every
	chosen += int(_content.first_room) if part == 0 else absi(hash(Vector3i(_seed, part, 10))) % (every - 2)
	return room == (chosen + 1 if _caves.is_in_room(chosen) else chosen)


## If the door stands there now. The floor doesn't break until you chose.
func is_here() -> bool:
	return _ground.blocks_left() == 0 and is_due()


## If a door comes when this room is empty.
func is_due() -> bool:
	return _ground.room != _done_room and not _ground.is_by_itself and is_in_room(_ground.room)


## A door in this room, for the test menu and MineArm.
func ask_here() -> void:
	_ground.is_by_itself = false
	_asked_room = _ground.room
	_done_room = NO_ROOM


## The gold you can take safely.
func safe_gold(book: Book) -> int:
	return _with_bonus(int(_content.gold) + _ground.top(), book)


## The gold when digging for more goes well.
func risky_gold(book: Book) -> int:
	return _with_bonus((int(_content.gold) + _ground.top()) * int(_content.risk_times), book)


## The chance that it goes well, such as 2 for 1 in 2.
func one_in() -> int:
	return int(_content.one_in)


func pass_by(rules: MineRules) -> void:
	_done_room = _ground.room
	rules.check_cleared()


## What you chose. Returns {gold, gem, won}. The same door always has the same luck.
func choose(is_risky: bool, rules: MineRules) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector3i(_seed, _ground.room, 11))
	var result := {"gold": safe_gold(rules.book), "gem": "", "won": true}
	if is_risky:
		result.won = luck.randi_range(1, one_in()) == 1
		result.gold = risky_gold(rules.book) if result.won else 0
		result.gem = MineOres.pick(luck, MineOres.GEMS) if result.won else ""
	_done_room = _ground.room
	if result.gold > 0:
		rules.earn(Bag.GOLD, result.gold)
	if result.gem != "":
		rules.earn(result.gem, 1)
	return result


func to_data() -> Dictionary:
	return {"room": _done_room, "asked": _asked_room}


func from_data(data: Dictionary) -> void:
	_done_room = int(data.get("room", NO_ROOM))
	_asked_room = int(data.get("asked", NO_ROOM))


func _with_bonus(gold: int, book: Book) -> int:
	return gold + gold * book.percent(Book.GOLD) / 100
