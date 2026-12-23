class_name MushroomCellarRules
extends AreaRules
## The fake area of Milestone 0. Mushrooms grow in a few spots; a Worker walks to a ripe one and picks it.
## You can pick them yourself too.

const ITEM := "mushroom"
const NOTHING := -1

## Seconds each spot still has to grow. 0 is ripe.
var growing: PackedFloat64Array = []
## Where the Worker is, and the spot they are going to.
var worker_at := 0
var worker_goal := NOTHING
var worker_left := 0.0
var picked := 0

var _content: Dictionary = AreaList.content("mushroom_cellar")


func _init() -> void:
	for spot: int in int(_content.spots):
		growing.append(grow_seconds() * (spot + 1) / _content.spots)


func grow_seconds() -> float:
	return _content.grow_seconds


func worker_seconds() -> float:
	return _content.worker_seconds


func is_ripe(spot: int) -> bool:
	return growing[spot] <= 0.0


## You pick one yourself. False when it isn't ripe.
func pick(spot: int) -> bool:
	if not is_open() or not is_ripe(spot):
		return false
	earn(ITEM, 1)
	picked += 1
	growing[spot] = grow_seconds()
	if worker_goal == spot:
		worker_goal = NOTHING  # you were faster
	return true


func status() -> String:
	return "%s picked" % NumberText.short(picked)


func begin() -> void:
	if worker_goal != NOTHING:
		return
	for step: int in growing.size():
		var spot := (worker_at + step) % growing.size()
		if is_ripe(spot):
			worker_goal = spot
			worker_left = worker_seconds()
			return


func seconds_to_next() -> float:
	var next := worker_left if worker_goal != NOTHING else INF
	for left: float in growing:
		if left > 0.0:
			next = minf(next, left)
	return next


func run(seconds: float) -> void:
	for spot: int in growing.size():
		if growing[spot] > 0.0:
			growing[spot] -= seconds
			if growing[spot] <= Clock.SAME_MOMENT:
				growing[spot] = 0.0
	if worker_goal == NOTHING:
		return
	worker_left -= seconds
	if worker_left <= Clock.SAME_MOMENT:
		worker_at = worker_goal
		pick(worker_goal)


func to_data() -> Dictionary:
	return {"picked": picked, "growing": Array(growing), "worker_at": worker_at,
		"worker_goal": worker_goal, "worker_left": worker_left}


func from_data(data: Dictionary) -> void:
	picked = int(data.get("picked", 0))
	var saved: Array = data.get("growing", [])
	for spot: int in mini(saved.size(), growing.size()):
		growing[spot] = clampf(saved[spot], 0.0, grow_seconds())
	worker_at = clampi(int(data.get("worker_at", 0)), 0, growing.size() - 1)
	worker_goal = clampi(int(data.get("worker_goal", NOTHING)), NOTHING, growing.size() - 1)
	worker_left = clampf(data.get("worker_left", 0.0), 0.0, worker_seconds())
