class_name Album
extends RefCounted
## Every kind of Worker you ever had, by rarity and trait. A full row lets all Workers learn faster.
## The numbers are in content/workers.json.

var _crew: Crew
## {"rarity/trait": {name, color, face} of the first one}.
var _had: Dictionary = {}


func _init(crew: Crew) -> void:
	_crew = crew
	crew.joined.connect(add)


static func key(rarity: String, trait_id: String) -> String:
	return "%s/%s" % [rarity, trait_id]


func add(worker: Worker) -> void:
	var place := key(worker.rarity, worker.trait_id)
	if not _had.has(place):
		_had[place] = _look_of(worker)
	_teach()


static func _look_of(worker: Worker) -> Dictionary:
	return {"name": worker.name, "color": worker.color, "face": worker.face}


func has(rarity: String, trait_id: String) -> bool:
	return _had.has(key(rarity, trait_id))


## The first one you had: {name, color, face}, or {}.
func first(rarity: String, trait_id: String) -> Dictionary:
	return _had.get(key(rarity, trait_id), {})


## This Worker is the one in the album.
func is_first(worker: Worker) -> bool:
	return first(worker.rarity, worker.trait_id) == _look_of(worker)


func count(rarity: String) -> int:
	return Crew.traits_for(rarity).filter(func(id: String) -> bool: return has(rarity, id)).size()


func is_full(rarity: String) -> bool:
	return count(rarity) == Crew.traits_for(rarity).size()


## How much faster Workers learn with this row full, in percent.
static func bonus(rarity: String) -> int:
	return int(Content.file("workers").rarities[rarity].album)


## Of all full rows together.
func percent() -> int:
	var sum := 0
	for rarity: String in Content.file("workers").rarities:
		sum += bonus(rarity) if is_full(rarity) else 0
	return sum


## How many you have and how many there are.
func progress() -> Vector2i:
	var sum := Vector2i.ZERO
	for rarity: String in Content.file("workers").rarities:
		sum += Vector2i(count(rarity), Crew.traits_for(rarity).size())
	return sum


func _teach() -> void:
	for worker: Worker in _crew.workers:
		worker.learns_more = percent()


func to_data() -> Dictionary:
	return _had.duplicate(true)


## Load the crew first: whoever you have already is in it too.
func from_data(data: Dictionary) -> void:
	_had = {}
	for place: String in data:
		var look: Dictionary = data[place]
		_had[place] = {"name": look.get("name", ""), "color": look.get("color", "red"), "face": int(look.get("face", 1))}
	for worker: Worker in _crew.workers:
		add(worker)
