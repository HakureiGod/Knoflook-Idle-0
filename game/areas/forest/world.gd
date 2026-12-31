class_name ForestWorld
extends Node3D
## The Forest in 3D: the ground, the forest around it, the trees you can chop, and you.

const SWAY := 1.6
## How close to the edge of the map the view can go, in metres.
const VIEW_EDGE := Vector2(11.0, 14.0)
const FALL_FOR := 0.85  # seconds
const LIES_FOR := 0.28
const SHAKE_FOR := 0.22
const POP_FOR := 0.3
## A willow swings back and forth after a hit.
const BENDS_FOR := 1.3
const BENDS := 1.7  # per second
const PIXEL := 1.0 / 16.0
const OUT_OF_SIGHT := Vector3(-500.0, 0.0, -500.0)
const VIEW_SPEED := 5.0

## A falling tree reached the ground, or broke into logs.
signal hit_ground(tree: int, side: int)
signal broke(tree: int, side: int)

const TOWARD := 6.0  # metres

var camera := FieldCamera.new()

var _rules: ForestRules
var _you: ForestYou
var _look: Dictionary = AreaList.content("forest").look
var _ground: Ground
var _trees: SpriteBatch
var _people: SpriteBatch
var _still: Array[Dictionary]
var _shadows: GroundShadows
var crew: ForestCrewShow
var _focus := Vector2.ZERO
## Null before you made it.
var sled: ForestSled
var camp: ForestCamp
var fire: ForestFire
var plants: ForestPlantShow
var places: ForestPlaces
var merchant: ForestMerchantShow
var animals: ForestAnimalShow
var light: ForestLight
var bridge: ForestBridgeShow
var mist: ForestMist
## For each tree: {falls_for, side, shakes_for, pops_for}. A tree that doesn't fall has a falls_for of -1.
var _moves: Array[Dictionary] = []


func _init(rules: ForestRules, you: ForestYou) -> void:
	_rules = rules
	_you = you
	light = ForestLight.new(rules)
	var marsh: Dictionary = AreaList.content("forest").marsh
	_ground = Ground.new(rules.map, _look.ground, _look.marsh_ground, int(marsh.from), float(marsh.water_low))
	_ground.set_water(ForestDay.to_vector(marsh.water), ForestDay.to_vector(marsh.deep))
	mist = ForestMist.new(_look.mist)
	add_child(_ground)
	_still = Scenery.new(rules.map, float(marsh.water_low)).items
	_add_scenery()
	_trees = SpriteBatch.new(ForestPictures.trees(), rules.trees.size(), SWAY)
	for tree: Dictionary in rules.trees:
		_trees.add(ForestPictures.of(tree.kind, "big"), Vector3(tree.foot.x, 0.0, tree.foot.y))
		_moves.append({"falls_for": -1.0, "side": 1, "shakes_for": 9.0, "pops_for": 9.0})
	add_child(_trees)
	dress()
	crew = ForestCrewShow.new(rules, light.add)
	add_child(crew)
	camp = ForestCamp.new(rules.base, rules.bag, light.add)
	add_child(camp)
	fire = ForestFire.new(light.add)
	add_child(fire)
	plants = ForestPlantShow.new(rules, light.add)
	add_child(plants)
	places = ForestPlaces.new(rules, light.add)
	add_child(places)
	bridge = ForestBridgeShow.new(rules.bridge, light.add)
	add_child(bridge)
	merchant = ForestMerchantShow.new(rules, light.add)
	add_child(merchant)
	animals = ForestAnimalShow.new(rules, light.add)
	add_child(animals)
	take_sled()
	add_child(camera)
	_focus = _kept_inside(you.at)
	_shadows = GroundShadows.new(_still)
	_show_shadows()
	_ground.set_shadows(_shadows)
	rules.felled.connect(_on_felled)
	rules.grown.connect(_on_grown)
	rules.hit.connect(_on_hit)
	for look: ShaderMaterial in _ground.looks + [_trees.look()]:
		light.add(look)


## You, with what you wear now.
func dress() -> void:
	if _people:
		_people.queue_free()
	_people = SpriteBatch.new(SpriteSheet.new(ForestPictures.you(_rules.gear, _rules.axe.picture())), 1, 0.0, true)
	_people.add(ForestPictures.pose_name("rest", true), Vector3(_you.at.x, 0.0, _you.at.y))
	add_child(_people)
	light.add(_people.look())


## Behind you, when you have one.
func take_sled() -> void:
	if sled == null and _rules.gear.has("sled"):
		sled = ForestSled.new(_you.at, light.add)
		add_child(sled)


func pass_time(delta: float) -> void:
	for number: int in _moves.size():
		_show_tree(number, delta)
	_people.move(0, Vector3(_you.at.x, _you.hop() - _rules.depth_at(_you.at), _you.at.y))
	_people.show_picture(0, ForestPictures.pose_name(_pose(), _you.faces_right))
	crew.pass_time(delta)
	camp.pass_time(delta)
	fire.pass_time(delta)
	plants.pass_time(delta)
	places.pass_time(delta)
	merchant.pass_time(delta)
	bridge.pass_time(delta)
	mist.pass_time(delta)
	animals.pass_time(delta)
	var feet := PackedVector2Array([_you.at])
	if sled:
		sled.follow(_you.at)
		feet.append(sled.at)
	for animal: Dictionary in [_rules.animals.now, _rules.golden.now]:
		if not animal.is_empty():
			feet.append(animal.at)
	if merchant.is_shown():
		feet.append(merchant.middle() + Vector2(ForestMerchantShow.PERSON_AT, 0.0))
	_ground.set_feet(feet + crew.feet())
	light.pass_time(delta, _you.at, _focus)
	_focus = _focus.lerp(_kept_inside(_you.at), 1.0 - exp(-VIEW_SPEED * delta))
	# On whole art pixels, so the ground doesn't shimmer while it moves.
	var place := _focus.snapped(FieldCamera.metres_per_pixel())
	camera.look_at_point(Vector3(place.x, 0.0, place.y))


## Where this place on the ground is in the picture, in art pixels.
func on_screen(place: Vector2, height := 0.0) -> Vector2:
	return camera.unproject_position(Vector3(place.x, height, place.y))


## A point on the way to a place that you may not see, also when it is behind the camera.
func toward(place: Vector2) -> Vector2:
	return on_screen(middle() + (place - middle()).limit_length(TOWARD))


## The place on the ground under this art pixel.
func on_ground(at: Vector2) -> Vector2:
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var hit := from - way * (from.y / way.y)
	return Vector2(hit.x, hit.z)


## If a tree is still on its way down.
func is_falling(tree: int) -> bool:
	return _moves[tree].falls_for >= 0.0


## Where you look at, in metres.
func middle() -> Vector2:
	return _focus


func _kept_inside(place: Vector2) -> Vector2:
	return place.clamp(VIEW_EDGE, Vector2(_rules.map.columns, _rules.map.rows) - VIEW_EDGE)


func _pose() -> String:
	if _you.is_picking():
		return "pick"
	if not _you.is_chopping and _you.struck_for >= ForestYou.STRIKES_FOR:
		return "rest"
	if _you.struck_for < ForestYou.STRIKES_FOR:
		return "down_1" if _you.struck_for < 0.04 else "down_2"
	if _you.swing.is_flashing():
		return "big" if _you.swing.is_big_next() else "flash"
	var share := _you.swing.share()
	return "up_1" if share < 0.3 else "up_2" if share < 0.4 else "up_3" if share < 0.5 else "top"


func _show_tree(number: int, delta: float) -> void:
	var tree := _rules.trees[number]
	var move := _moves[number]
	move.shakes_for += delta
	move.pops_for += delta
	var picture: String = ["big", "stump", "young", "big"][tree.stage]
	var place := Vector3(tree.foot.x, 0.0, tree.foot.y)
	if tree.stage == ForestRules.Stage.GONE:
		_trees.move(number, OUT_OF_SIGHT)
		return
	if move.falls_for >= 0.0:
		var before: float = move.falls_for
		move.falls_for += delta
		if before < FALL_FOR and move.falls_for >= FALL_FOR:
			hit_ground.emit(number, move.side)
		if move.falls_for >= FALL_FOR + LIES_FOR:
			move.falls_for = -1.0
			_show_shadows()
			broke.emit(number, move.side)
		else:
			var share := minf(1.0, move.falls_for / FALL_FOR)  # slowly at first
			var step := mini(ForestPictures.FALLS.size() - 1, floori(pow(share, 2.4) * ForestPictures.FALLS.size()))
			picture = ForestPictures.falling(step, move.side)
	elif tree.stage == ForestRules.Stage.BIG and _rules.tree_data(number).has("beats") and move.shakes_for < BENDS_FOR:
		var bend: float = cos(move.shakes_for * TAU * BENDS) * (1.0 - move.shakes_for / BENDS_FOR)
		var far := ceili((absf(bend) - 0.12) * ForestPictures.BENT.size())
		if far > 0:
			picture = ForestPictures.bent_name(far, move.side if bend > 0.0 else -move.side)
	elif move.shakes_for < SHAKE_FOR and tree.stage == ForestRules.Stage.BIG:
		var share: float = move.shakes_for / SHAKE_FOR
		place.x += roundf(sin(share * PI * 3.0) * 2.0 * (1.0 - share)) * PIXEL
		if share < 0.45 and not _rules.is_fallen(number):
			picture = ForestPictures.falling(0, move.side)
	if move.pops_for < POP_FOR:
		place.y = sin(move.pops_for / POP_FOR * PI) * 0.18
	_trees.move(number, place)
	_trees.show_picture(number, ForestPictures.of(tree.kind, picture))


func _on_hit(what: Dictionary) -> void:
	_moves[what.tree].shakes_for = 0.0
	# It leans away from whoever hit it.
	_moves[what.tree].side = 1 if _rules.trees[what.tree].foot.x >= what.from.x else -1


func _on_felled(tree: int, _logs: int) -> void:
	if _rules.is_fallen(tree):
		_show_shadows()
		broke.emit(tree, 0)
		return
	_moves[tree].falls_for = 0.0


func _on_grown(tree: int) -> void:
	_moves[tree].pops_for = 0.0
	if is_inside_tree():
		_show_shadows()


func _show_shadows() -> void:
	var items: Array[Dictionary] = []
	for number: int in _rules.trees.size():
		var tree := _rules.trees[number]
		if tree.stage == ForestRules.Stage.GONE or _rules.is_fallen(number):
			continue
		var stage: int = ForestRules.Stage.BIG if is_falling(number) else tree.stage
		items.append({"picture": ["oak_tree", "oak_tree_stump", "oak_tree_young"][stage], "foot": Vector3(tree.foot.x, 0.0, tree.foot.y)})
	_shadows.show_also(items)


func _add_scenery() -> void:
	var sheet := ForestPictures.scenery(_look)
	var luck := RandomNumberGenerator.new()
	luck.seed = 4
	for bends: bool in [true, false]:
		var standing := _still.filter(func(item: Dictionary) -> bool: return (item.picture in Scenery.BENDING) == bends)
		var batch := SpriteBatch.new(sheet, standing.size(), SWAY if bends else 0.0)
		for item: Dictionary in standing:
			var picture := StringName(item.picture)
			if not sheet.has(picture):  # it comes in more than one green
				var is_marsh: bool = item.foot.x >= float(AreaList.content("forest").marsh.from)
				picture = StringName("%s_%d" % [item.picture, luck.randi() % _look.leaves.size() + (_look.leaves.size() if is_marsh else 0)])
			batch.add(picture, item.foot)
		add_child(batch)
		light.add(batch.look())
