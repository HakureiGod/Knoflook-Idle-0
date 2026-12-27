class_name BuildWindow
extends GameWindow
## The empty place for the Sawmill: what it needs, and building it.

var _mill: WorkshopSawmill
var _bag: Bag
var _cost := HBoxContainer.new()
var _build := Button.new()


func _init(rules: WorkshopRules, pixel_size: int) -> void:
	super("Sawmill", pixel_size, "Close")
	_mill = rules.sawmill
	_bag = rules.bag
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(Art.picture("saw_sign"), pixel)
	lines.add_child(picture)
	add_text("It saws logs into planks, and planks into beams.")
	add_text("Sawing teaches you Crafting. %s." % _mill.faster_text())
	_cost.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(_cost)
	_build.text = "Build it"
	_build.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_build.pressed.connect(func() -> void:
		if _mill.build():
			Sounds.play("make")
			close())
	lines.add_child(_build)
	_refresh()
	_bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


func _refresh() -> void:
	StationWindow.show_needs(_cost, _mill.cost(), _bag, pixel)
	StationWindow.switch(_build, _mill.can_build())
