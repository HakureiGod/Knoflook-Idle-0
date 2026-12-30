class_name BaseWindow
extends GameWindow
## One of your buildings: what it does now, what the next level does, and building it. In the Barracks also who can come
## and live there.

const NOW_COLOR := Color("5ff2c8")
const PICTURE_FROM := 400  # art pixels: a shorter screen needs the room for your tickets

var _rules: ForestRules
var _id: String
var _picture := TextureRect.new()
var _level: Label
var _now: Label
var _next: Label
var _cost := HFlowContainer.new()
var _build := Button.new()
var _about: Label
var _barracks: BarracksPage


func _init(rules: ForestRules, id: String, pixel_size: int) -> void:
	super(Base.data(id).name, pixel_size, "Close")
	_rules = rules
	_id = id
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lines.add_child(_picture)
	_level = add_text("")
	_level.add_theme_color_override("font_color", HEAD_COLOR)
	_about = add_text(Base.data(id).text)
	_now = add_text("")
	_now.add_theme_color_override("font_color", NOW_COLOR)
	if id == Base.BARRACKS and rules.base.level(id) > 0:
		rules.tickets.mark_seen()
		_barracks = BarracksPage.new(rules, pixel)
		_barracks.asked.connect(close)
		_barracks.took_over.connect(_on_took_over)
		_barracks.opened.connect(_show_ticket)
		lines.add_child(_barracks)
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
	resized.connect(_make_room)
	_rules.bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)


func _make_room() -> void:
	_picture.visible = _barracks == null or (size.y > PICTURE_FROM * pixel and not _barracks.is_asking())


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
	_now.visible = level > 0 and _barracks == null
	_now.text = does(_id, level) if level > 0 else ""
	_next.visible = not base.is_highest(_id)
	_next.text = "" if base.is_highest(_id) else "%s: %s" % ["Next level" if level > 0 else "Level 1", _small(does(_id, level + 1))]
	_cost.visible = _next.visible
	StationWindow.show_needs(_cost, base.cost(_id), _rules.bag, pixel)
	_build.text = "Building" if is_busy else "Highest level" if base.is_highest(_id) else "Build it" if level == 0 else "Make it bigger"
	StationWindow.switch(_build, base.can_build(_id))
	_about.visible = _barracks == null


static func _small(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## A question about who leaves, or the album, takes the room of everything about the building.
func _on_took_over(all: bool) -> void:
	for part: Control in lines.get_children():
		if part != _barracks:
			part.visible = not all
	if not all:
		_refresh()
		_make_room()


func _show_ticket(worker: Worker) -> void:
	_barracks.refresh()
	var show := TicketShow.new(worker, pixel, _rules.tickets)
	show.closed.connect(_barracks.refresh)
	add_child(show)
