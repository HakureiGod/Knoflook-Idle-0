class_name PlayScreen
extends GameScreen
## The game itself: gold at the top, the mine or an area in the middle, and the tabs at the bottom.
## A tab stays hidden until you can use it.

const NOTE_FOR := 5.0

var _surface := SurfaceList.new()
var _mine := MinePane.new()
var _area: AreaView
var _area_window: GameWindow
var _note_left := 0.0

@onready var _gold: ItemLine = ItemLine.new(Bag.GOLD)
@onready var _top: HBoxContainer = %Top
@onready var _middle: Control = %Middle
@onready var _head: HBoxContainer = %Head
@onready var _area_name: Label = %AreaName
@onready var _note: Label = %Note
@onready var _tabs: HBoxContainer = %Tabs
@onready var _mine_tab := TabButton.new("Mine", "ore_gold_big")
@onready var _surface_tab := TabButton.new("Surface", "bush")


func _ready() -> void:
	_top.add_child(_gold)
	_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [_mine, _surface]:
		_put_in_middle(part)
	for tab: TabButton in [_mine_tab, _surface_tab]:
		_tabs.add_child(tab)
	_mine_tab.pressed.connect(_show_mine)
	_surface_tab.pressed.connect(_show_surface)
	_surface.area_chosen.connect(show_area)
	%Leave.pressed.connect(_show_surface)
	%About.pressed.connect(_show_area_window)
	Session.game.unlocks.opened.connect(func(_id: String) -> void: _show_news())
	super()
	_show_mine()
	_show_news()


func _fit() -> void:
	_gold.fit(pixel)
	_mine.fit(pixel)
	_surface.fit(pixel)
	for tab: TabButton in [_mine_tab, _surface_tab]:
		tab.fit(pixel)
	if _area:
		_area.fit(pixel)


func _process(delta: float) -> void:
	_gold.show_number(NumberText.short(Session.game.bag.amount(Bag.GOLD)))
	%NoteBox.position.y = %TopBox.size.y
	if _note_left > 0.0:
		_note_left -= delta
		%NoteBox.visible = _note_left > 0.0


## The phone's back button goes one step back: window, area, Surface, start screen.
func go_back() -> void:
	if is_instance_valid(_area_window):
		_area_window.close()
	elif _area:
		_show_surface()
	else:
		super()


func show_area(id: String) -> void:
	_leave_area()
	_area = load(AreaList.file(id, "view.gd")).new()
	_area.set_rules(Session.game.area(id))
	_put_in_middle(_area)
	_area.fit(pixel)
	_area_name.text = _area.rules.title
	_show_part(_area)


func _show_mine() -> void:
	_leave_area()
	_show_part(_mine)


func _show_surface() -> void:
	_leave_area()
	for area: AreaRules in Session.game.areas:
		Session.game.unlocks.mark_seen(area.id)
	_surface.refresh()
	_show_part(_surface)
	_show_news()


func _show_area_window() -> void:
	_area_window = load(AreaList.file(_area.rules.id, "window.gd")).new(_area.rules, pixel)
	add_child(_area_window)


func _leave_area() -> void:
	if _area:
		_area.queue_free()
		_area = null


## Shows one part of the middle. A hidden part isn't drawn, which saves the battery.
func _show_part(shown: Control) -> void:
	for part: Control in [_mine, _surface]:
		part.visible = part == shown
	for part: PixelPane in [_mine]:
		part.view.set_active(part == shown)
	_head.visible = _area != null
	_mine_tab.show_chosen(shown == _mine)
	_surface_tab.show_chosen(shown != _mine)


func _put_in_middle(part: Control) -> void:
	part.size_flags_vertical = Control.SIZE_EXPAND_FILL
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_child(part)


## The Surface tab appears with the first open area, with a dot and a note until you look.
func _show_news() -> void:
	var new_titles: PackedStringArray = []
	var any_open := false
	for area: AreaRules in Session.game.areas:
		if area.id not in AreaList.ids() or not area.is_open():
			continue
		any_open = true
		if Session.game.unlocks.is_new(area.id):
			new_titles.append(area.title)
	%TabBox.visible = any_open  # with only the mine there is nothing to choose
	_surface_tab.show_dot(not new_titles.is_empty())
	if new_titles.is_empty():
		_note_left = 0.0
		%NoteBox.visible = false
	else:
		_note.text = "New: %s" % ", ".join(new_titles)
		_note_left = NOTE_FOR
		%NoteBox.visible = true
