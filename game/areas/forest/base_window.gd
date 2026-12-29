class_name BaseWindow
extends GameWindow
## One of your buildings: what it does now, what the next level does, and building it. In the Barracks also who can come
## and live there.

const NOW_COLOR := Color("5ff2c8")

var _rules: ForestRules
var _id: String
var _picture := TextureRect.new()
var _level: Label
var _now: Label
var _next: Label
var _cost := HFlowContainer.new()
var _build := Button.new()
var _people := VBoxContainer.new()


func _init(rules: ForestRules, id: String, pixel_size: int) -> void:
	super(Base.data(id).name, pixel_size, "Close")
	_rules = rules
	_id = id
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lines.add_child(_picture)
	_level = add_text("")
	_level.add_theme_color_override("font_color", HEAD_COLOR)
	add_text(Base.data(id).text)
	_now = add_text("")
	_now.add_theme_color_override("font_color", NOW_COLOR)
	lines.add_child(_people)
	_next = add_text("")
	_cost.alignment = FlowContainer.ALIGNMENT_CENTER
	lines.add_child(_cost)
	_build.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_build.pressed.connect(func() -> void:
		if _rules.base.build(_id):
			Sounds.play("make")
			close())
	lines.add_child(_build)
	_refresh()
	_rules.bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


## What this level does, in one text.
static func does(id: String, level: int) -> String:
	var data: Dictionary = Base.data(id).levels[level - 1]
	if id == Base.BARRACKS:
		return "Room for %d Workers" % data.rooms
	return "Work goes on for %d hours while you are away. %d events can wait in the mine. Workers can go on to %s logs" % [data.hours, data.waiting, NumberText.short(int(data.limit))]


func _refresh() -> void:
	var base := _rules.base
	var level := base.level(_id)
	var is_busy := base.is_building(_id)
	_picture.texture = PixelTheme.enlarged(Art.picture("%s_%d" % [_id, maxi(1, level)]), pixel)
	_level.text = "Level %d" % level if level > 0 else "Not built yet"
	_now.visible = level > 0
	_now.text = does(_id, level) if level > 0 else ""
	_next.visible = not base.is_highest(_id)
	_next.text = "" if base.is_highest(_id) else "%s: %s" % ["Next level" if level > 0 else "Level 1", _small(does(_id, level + 1))]
	_cost.visible = _next.visible
	StationWindow.show_needs(_cost, base.cost(_id), _rules.bag, pixel)
	_build.text = "Building" if is_busy else "Highest level" if base.is_highest(_id) else "Build it" if level == 0 else "Make it bigger"
	StationWindow.switch(_build, base.can_build(_id))
	if _id == Base.BARRACKS and level > 0:
		_show_people()


static func _small(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


func _show_people() -> void:
	StationWindow.clear(_people)
	var crew := _rules.crew
	WorkersList.add_text(_people, "%d of %d beds in use" % [crew.workers.size(), _rules.base.rooms()], WorkersList.SOFT_COLOR).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not _rules.can_ask():
		return
	for number: int in crew.at_home.size():
		var who := crew.at_home[number]
		var button := Button.new()
		button.icon = PixelTheme.enlarged(Outline.around(WorkerPicture.make(who.color, who.face, "stand", who.armour()), Color.BLACK), pixel)
		button.text = "%s, %s\nAsk them to join" % [who.name, who.trait_data().name.to_lower()]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("h_separation", 4 * pixel)
		button.pressed.connect(func() -> void:
			if _rules.ask(number):
				Sounds.play("bonus")
				close())
		_people.add_child(button)
