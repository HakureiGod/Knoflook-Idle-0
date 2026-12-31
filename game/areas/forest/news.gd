class_name ForestNews
extends Node
## What you hear, feel and read when you meet an animal, follow the golden deer or search a ruin. A node of the view, so
## it stops listening when the view goes.

const GOOD := Color("ffd23f")
const SOFT := Color("aab4c8")

var _view: ForestView
var _rules: ForestRules
var _you: ForestYou
var _effects: ForestEffects
## You read how it goes once each time you look at the Forest.
var _knows_animals := false


func _init(view: ForestView, rules: ForestRules, you: ForestYou, effects: ForestEffects) -> void:
	_view = view
	_rules = rules
	_you = you
	_effects = effects
	rules.animals.came.connect(_on_came)
	rules.animals.startled.connect(_on_startled)
	rules.animals.fled.connect(_say.bind("Scared! Stand still when it looks"))
	rules.animals.gave.connect(_on_gave)
	rules.golden.came.connect(_on_golden_came)
	rules.golden.ran.connect(_on_golden_ran)
	rules.golden.gave_up.connect(_say.bind("The golden deer is gone. It comes back"))
	rules.golden.arrived.connect(_on_arrived)


func _say(text: String) -> void:
	_view.noted.emit(text)


func _on_startled() -> void:
	Sounds.play("startle", 0.5)
	Input.vibrate_handheld(40)


func _on_golden_came() -> void:
	Sounds.play("golden")
	Input.vibrate_handheld(120)
	_say("A golden deer! Follow it")


func _on_golden_ran() -> void:
	Sounds.play("golden", 0.35)


## You come close to an animal for the first time.
func tell_how() -> void:
	if not _knows_animals:
		_knows_animals = true
		_view.noted.emit("Hold to sneak, let go to wait")


func _on_came() -> void:
	Sounds.play("friend", 0.3)
	_view.noted.emit("A %s! Go to it slowly" % ForestAnimals.data(_rules.animals.now.kind).name.to_lower())


func _on_gave(item: String, count: int, is_new: bool, full: String) -> void:
	var animal := _rules.animals.now
	_you.stand_still()
	Sounds.play("friend")
	Input.vibrate_handheld(70)
	_effects.drop_logs(Content.item(item).picture, func() -> Vector2: return _you.at, animal.at, 0, count)
	_effects.say(_you.at, 32.0, "+%d %s" % [count, Content.item_name(item).to_lower()], GOOD)
	if full != "":
		_tell_full(full)
	elif is_new:
		_view.noted.emit("A new friend in your book: %s" % ForestAnimals.data(animal.kind).name)


func _on_arrived(full: String) -> void:
	Sounds.play("tune_epic", 0.7)
	Input.vibrate_handheld(200)
	_effects.leaves({"leaves": ["fff6c8", "fecb3e", "ffffff"]}, _rules.golden.chest.at, 20.0, 22.0, 30)
	if full != "":
		_tell_full(full)
	else:
		_view.noted.emit("It brought you to a chest!")


func _tell_full(full: String) -> void:
	_view.noted.emit("%s is full! %s" % [Book.sets()[full].name, Book.sets()[full].text])


## You look under the stones. at: where the ruin is.
func search(id: String, at: Vector2) -> void:
	_you.search()
	var got := _rules.ruins.search(id)
	if got.is_empty():
		_effects.say(at, 38.0, "Nothing here now", SOFT)
		return
	Sounds.play("stones")
	Input.vibrate_handheld(60)
	for side: int in [-1, 1]:
		_effects.stones(at + Vector2(side * 0.6, 0.1), side, 8)
	_effects.drop_logs(Content.item(got.item).picture, func() -> Vector2: return _you.at, at + Vector2(0.0, 0.3), 0, mini(got.count, 5))
	_effects.say(at, 38.0, "+%s %s" % [NumberText.short(got.count), Content.item_name(got.item).to_lower()], GOOD)
	if got.note != "":
		var tree := _view.get_tree()
		await tree.create_timer(0.8).timeout
		if is_instance_valid(_view) and _view.is_visible_in_tree():
			Sounds.play("tune_uncommon")
			_view.window_wanted.emit(NoteWindow.new(got.note, got.full, _view.pixel))
