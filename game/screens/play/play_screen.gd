class_name PlayScreen
extends GameScreen
## The game itself: gold at the top, the mine or an area in the middle, and the tabs at the bottom.
## A tab stays hidden until you can use it.

const NOTE_FOR := 5.0
const GOLD_RUNS := 7.0  # higher counts up faster

## Turned on in the test menu.
static var shows_speed := false

var _surface := SurfaceList.new()
var _workers := WorkersList.new()
var _mine: AreaView
var _workshop: AreaView
var _area: AreaView
var _area_window: GameWindow
var _dot_in := 0.0
var _note_left := 0.0
var _coins := CoinFlight.new()
var _star := Button.new()
var _ticket := TicketNews.new()
var _meal := MealChip.new(Session.game.meals)
var _shown_gold := 0.0

@onready var _gold: ItemLine = ItemLine.new(Bag.GOLD, false)
@onready var _top: HBoxContainer = %Top
@onready var _middle: Control = %Middle
@onready var _head: HBoxContainer = %Head
@onready var _area_name: Label = %AreaName
@onready var _note: Label = %Note
@onready var _tabs: HBoxContainer = %Tabs
@onready var _mine_tab := TabButton.new("Mine", AreaList.content("mine").picture)
@onready var _workers_tab := TabButton.new("Workers", "worker_icon")
@onready var _workshop_tab := TabButton.new("Workshop", AreaList.content("workshop").picture)
@onready var _surface_tab := TabButton.new("Surface", "bush")


func _ready() -> void:
	_top.add_child(_gold)
	_top.move_child(_gold, 0)
	_star.flat = true
	_star.pressed.connect(_show_levels)
	_top.add_child(_star)
	_top.move_child(_star, 0)
	_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mine = _make_view("mine")
	_workshop = _make_view("workshop")
	_top.add_child(_mine.top_part)
	for part: Control in [_mine, _workers, _workshop, _surface]:
		_put_in_middle(part)
	for tab: TabButton in [_mine_tab, _workers_tab, _workshop_tab, _surface_tab]:
		_tabs.add_child(tab)
	add_child(_meal)
	_meal.asked.connect(_show_note)
	Session.game.meals.ended.connect(func(meal: String) -> void: _show_note("Your %s is finished" % Meals.data(meal).name.to_lower()))
	add_child(_ticket)
	Session.game.tickets.gained.connect(func() -> void:
		_ticket.tell()
		_show_news())
	Session.game.tickets.changed.connect(_show_news)
	add_child(_coins)
	_shown_gold = Session.game.bag.amount(Bag.GOLD)
	_mine_tab.pressed.connect(_show_mine)
	_workers_tab.pressed.connect(_show_workers)
	_workshop_tab.pressed.connect(_show_workshop)
	_surface_tab.pressed.connect(_show_surface)
	_workers.changed.connect(_show_news)
	_surface.area_chosen.connect(show_area)
	%Leave.pressed.connect(_show_surface)
	%About.pressed.connect(_show_area_window)
	Session.game.unlocks.opened.connect(func(_id: String) -> void: _show_news())
	Session.game.crew.joined.connect(func(worker: Worker) -> void:
		_show_news()
		_show_note("%s joins you!" % worker.name))
	Session.game.crew.leveled.connect(_show_choice)
	Session.game.gear.changed.connect(_show_crew_dot)
	Session.game.skills.level_reached.connect(func(skill: String, level: int) -> void:
		_show_note("%s level %d!" % [Content.file("skills").skills[skill].name, level]))
	super()
	_show_mine()
	_show_news()
	Session.came_back.connect(_show_away)
	Session.looked_away.connect(func(ores: int) -> void:
		if ores > 0:
			_show_note("While you were away: +%d ore" % ores))
	_mine.night_opened.connect(_tell_away)
	_show_away()


func _fit() -> void:
	_gold.fit(pixel)
	LevelsWindow.fit_button(_star, pixel)
	_coins.pixel = pixel
	_ticket.fit(pixel)
	_meal.fit(pixel)
	_mine.fit(pixel)
	_workshop.fit(pixel)
	_surface.fit(pixel)
	_workers.fit(pixel)
	for tab: TabButton in [_mine_tab, _workers_tab, _workshop_tab, _surface_tab]:
		tab.fit(pixel)
		tab.make_narrow(pixel)
	_tabs.add_theme_constant_override("separation", 2 * pixel)
	%TabBox.remove_theme_stylebox_override("panel")
	var box: StyleBox = %TabBox.get_theme_stylebox("panel").duplicate()
	box.content_margin_left = pixel
	box.content_margin_right = pixel
	%TabBox.add_theme_stylebox_override("panel", box)
	var words := 0.0
	for tab: TabButton in _tabs.get_children():
		tab.remove_theme_font_size_override("font_size")
		words += PixelTheme.TEXT_FONT.get_string_size(tab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelTheme.TEXT_SIZE * pixel).x + 2.0 * TabButton.NARROW * pixel
	if words + 8.0 * pixel > size.x:  # a narrow phone: letters one step smaller
		for tab: TabButton in _tabs.get_children():
			tab.add_theme_font_size_override("font_size", PixelTheme.TEXT_SIZE * maxi(1, pixel - 1))
	if _area:
		_area.fit(pixel)


func _process(delta: float) -> void:
	var gold := Session.game.bag.amount(Bag.GOLD)
	_gold.modulate.a = 1.0 if gold > 0 or _shown_gold > 0.0 else 0.0  # hidden until you have some
	# The number runs to what you have, once the first coins arrive.
	if gold < _shown_gold or not _coins.is_first_flying():
		_shown_gold = lerpf(_shown_gold, gold, 1.0 - exp(-GOLD_RUNS * delta))
		if absf(_shown_gold - gold) < 0.6:
			_shown_gold = gold
	_mine.is_covered = is_instance_valid(_area_window)
	_meal.position = Vector2(4.0, 22.0) * pixel + Vector2(0.0, _middle.get_global_rect().position.y)
	_ticket.pass_time(delta, _mine.is_covered, %TopBox.size.y + %NoteBox.size.y + 4.0 * pixel)
	if _area:
		_area.is_covered = _mine.is_covered
	if _workers.visible:
		(Session.game.area("forest") as ForestRules).helpers.mark_seen()
	_dot_in -= delta
	if _dot_in <= 0.0:  # an axe wears out by itself
		_dot_in = 1.0
		_show_crew_dot()
	_gold.show_number(NumberText.short(roundi(_shown_gold)))
	%Status.text = (_area if _area else _workshop if _workshop.visible else _mine).rules.status()
	_workshop_tab.show_dot(_workshop.rules.has_news() or Session.game.unlocks.is_new("workshop"))
	%Speed.visible = shows_speed
	%Speed.text = "%d fps" % Engine.get_frames_per_second()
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
	elif _workers.visible and _workers.close_page():
		_workers.refresh()
	else:
		super()


func show_area(id: String) -> void:
	_leave_area()
	_area = _make_view(id)
	_put_in_middle(_area)
	_area.fit(pixel)
	_area_name.text = _area.rules.title
	_show_part(_area)


func _make_view(id: String) -> AreaView:
	var area_view: AreaView = load(AreaList.file(id, "view.gd")).new()
	area_view.open(Session.game.area(id))
	area_view.noted.connect(_show_note)
	area_view.bag_wanted.connect(_show_bag)
	area_view.window_wanted.connect(_show_window)
	return area_view


func _show_mine() -> void:
	_leave_area()
	_show_part(_mine)


func _show_workshop() -> void:
	_leave_area()
	Session.game.unlocks.mark_seen("workshop")
	_show_part(_workshop)


func _show_workers() -> void:
	_leave_area()
	Session.game.crew.mark_seen()
	_workers.refresh()
	_note_left = 0.0
	%NoteBox.visible = false
	_show_part(_workers)
	_show_news()


func _show_surface() -> void:
	_leave_area()
	_note_left = 0.0
	%NoteBox.visible = false
	for area: AreaRules in Session.game.areas:
		Session.game.unlocks.mark_seen(area.id)
	_surface.refresh()
	_show_part(_surface)
	_show_news()


func _show_area_window() -> void:
	_area_window = load(AreaList.file(_area.rules.id, "window.gd")).new(_area.rules, pixel)
	add_child(_area_window)


func _show_bag() -> void:
	var window := BagWindow.new(Session.game.bag, Session.game.book, pixel, _mine.rules.gate.can_fight(),
		Session.game.tickets.album if Session.game.tickets.is_on() else null)
	window.fight_wanted.connect(func(boss: String) -> void: _mine.rules.gate_of(boss).fight())
	window.sold.connect(func(gold: int, from: Vector2) -> void:
		Sounds.play("coins")
		_coins.fly(gold, from, _gold.global_position + Vector2(0.0, _gold.size.y / 2.0) + Vector2(7, 0) * pixel))
	_show_window(window)
	Session.game.bag.mark_seen()


## Tapping the star again closes it.
func _show_levels() -> void:
	if is_instance_valid(_area_window) and _area_window is LevelsWindow:
		_area_window.close()
	else:
		_show_window(LevelsWindow.new(Session.game, pixel))


func _show_choice(worker: Worker) -> void:
	_show_crew_dot()
	if worker.has_choice():
		_show_note("%s can choose a talent!" % worker.name)


func _show_window(window: GameWindow) -> void:
	if is_instance_valid(_area_window):  # the top stays free, so you can go from one to another
		_area_window.close()
	_area_window = window
	add_child(window)
	window.offset_top = %TopBox.size.y  # your gold stays in sight
	move_child(_coins, -1)


func _leave_area() -> void:
	if _area:
		_area.queue_free()
		_area = null


## Shows one part of the middle. A hidden part isn't drawn, which saves the battery.
func _show_part(shown: Control) -> void:
	for part: Control in [_mine, _workers, _workshop, _surface]:
		part.visible = part == shown
	for part: PixelPane in [_mine, _workshop]:
		part.view.set_active(part == shown)
		part.process_mode = Node.PROCESS_MODE_INHERIT if part == shown else Node.PROCESS_MODE_DISABLED
	_head.visible = _area != null
	_mine_tab.show_chosen(shown == _mine)
	_workers_tab.show_chosen(shown == _workers)
	_surface_tab.show_chosen(shown not in [_mine, _workers, _workshop])
	_workshop_tab.show_chosen(shown == _workshop)


func _put_in_middle(part: Control) -> void:
	part.size_flags_vertical = Control.SIZE_EXPAND_FILL
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_child(part)


## The Workers tab appears with your first Worker, the Workshop with the old anvil, and the Surface tab with the first open area, with a dot and a note until you look.
func _show_news() -> void:
	var new_titles: PackedStringArray = []
	var any_open := false
	for area: AreaRules in Session.game.areas:
		if AreaList.has_own_tab(area.id) or not area.is_open():
			continue
		any_open = true
		if Session.game.unlocks.is_new(area.id):
			new_titles.append(area.title)
	var has_crew := not Session.game.crew.workers.is_empty()
	_surface_tab.visible = any_open
	_workers_tab.visible = has_crew
	_show_crew_dot()
	_workshop_tab.visible = _workshop.rules.is_open()
	%TabBox.visible = any_open or has_crew or _workshop_tab.visible  # with only the mine there is nothing to choose
	_surface_tab.show_dot(not new_titles.is_empty() or Session.game.tickets.has_new())
	if not new_titles.is_empty():
		_show_note("New: %s" % ", ".join(new_titles))


## You were away. In the mine a pile of ore waits, and tapping it opens the window with the story.
func _show_away() -> void:
	var report: Dictionary = Session.game.report
	if report.is_empty():
		return
	_show_news()
	for area: Dictionary in report.areas:
		if area.id == "mine" and not area.story.is_empty():
			if is_instance_valid(_area_window):
				_area_window.close()
			_show_mine()
			_mine.show_night(area.items, report.seconds)
			return
	_tell_away()


func _tell_away() -> void:
	if Session.game.report.is_empty():
		return
	if is_instance_valid(_area_window):
		_area_window.close()  # never a window on a window
	var window := AwayWindow.new(Session.game.report, Session.game.crew, pixel)
	window.closed.connect(_mine.end_night)
	_show_window(window)
	Session.game.report = {}


func _show_crew_dot() -> void:
	_workers_tab.show_dot((Session.game.area("forest") as ForestRules).helpers.has_news() or Session.game.crew.has_new() or Session.game.crew.has_choice() or Session.game.crew.workers.any(
		func(worker: Worker) -> bool: return Session.game.crew.can_dress(worker, Session.game.gear)))


func _show_note(text: String) -> void:
	_note.text = text
	_note_left = NOTE_FOR
	%NoteBox.visible = true
