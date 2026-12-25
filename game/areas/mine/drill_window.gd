class_name DrillWindow
extends GameWindow
## Your Drill: its coal, who rides it, and its parts.

const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const PARTS: Dictionary[String, String] = {"bit": "Bit", "engine": "Engine", "tank": "Tank", "cart": "Cart"}
const ADDS := 10

var _rules: MineRules
var _drill: MineDrill
var _gauge: DrillGauge
var _coal: Label
var _lasts: Label
var _add := Button.new()
var _fill := Button.new()
var _riders := VBoxContainer.new()


func _init(rules: MineRules, pixel_size: int) -> void:
	super("Drill", pixel_size, "Close")
	_rules = rules
	_drill = rules.drill
	_gauge = DrillGauge.new(_drill)
	_gauge.fit(pixel, 110.0)
	_gauge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_coal = add_text("")
	lines.add_child(_gauge)
	_lasts = add_text("")
	_lasts.add_theme_color_override("font_color", SOFT_COLOR)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(row)
	_add.text = "+%d coal" % ADDS
	_fill.text = "Fill it"
	for button: Button in [_add, _fill]:
		row.add_child(button)
		button.pressed.connect(_on_fill.bind(ADDS if button == _add else _drill.tank()))
	lines.add_child(_riders)
	_show_riders()
	_add_parts()


func _process(_delta: float) -> void:
	_coal.text = "Coal: %d of %d" % [ceili(_drill.coal), _drill.tank()]
	_lasts.text = "Digs for %s\nYou have %s coal" % [NumberText.time(_drill.lasts()), NumberText.short(_rules.bag.amount(MineDrill.COAL))] \
		if _drill.has_coal() else "It needs coal to dig\nYou have %s coal" % NumberText.short(_rules.bag.amount(MineDrill.COAL))
	for button: Button in [_add, _fill]:
		FurnaceWindow.switch(button, _drill.room() > 0)


func _on_fill(count: int) -> void:
	if _drill.fill(count) > 0:
		Sounds.play("hit_coal")


func _show_riders() -> void:
	FurnaceWindow.clear(_riders)
	var crew := _rules.crew
	var rider := _drill.rider()
	var head := WorkersList.add_text(_riders, "%s rides it" % rider.name if rider else "Who rides it?", HEAD_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if rider == null and crew.workers.is_empty():
		WorkersList.add_text(_riders, "First free a Worker in a side cave", SOFT_COLOR).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if rider:
		_add_person(rider, "Drills %d%% as fast as you dig" % roundi(_drill.power(rider) * _rules.hold_seconds() / _rules.power() * 100.0), Callable())
	for worker: Worker in crew.workers:
		if worker != rider:
			_add_person(worker, "Let them ride", func() -> void: crew.swap(worker, MineDrill.JOB))
	# The Drill gives work to one more. The others wait for later.
	if crew.workers.size() < 2:
		for number: int in crew.at_home.size():
			_add_person(crew.at_home[number], "Ask them back", _call_back.bind(number))


func _call_back(number: int) -> void:
	var is_first := _drill.rider() == null
	_rules.crew.call_back(number, MineDrill.JOB if is_first else MineHelper.AREA)
	_rules.crew.mark_seen()


func _add_person(worker: Worker, does: String, action: Callable) -> void:
	var button := Button.new()
	button.icon = PixelTheme.enlarged(Outline.around(WorkerPicture.make(worker.color, worker.face, "stand", worker.armour()), Color.BLACK), pixel)
	button.text = "%s, level %d\n%s" % [worker.name, worker.level(), does]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD
	button.add_theme_constant_override("h_separation", 4 * pixel)
	if action.is_valid():
		button.pressed.connect(func() -> void:
			action.call()
			Sounds.play("make")
			_show_riders.call_deferred())
	else:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_riders.add_child(button)


func _add_parts() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2 * pixel)
	lines.add_child(row)
	for piece: String in PARTS:
		var metal := _rules.gear.metal_of(piece)
		var words := VBoxContainer.new()
		words.theme_type_variation = "TightBox"
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var picture := TextureRect.new()
		picture.texture = PixelTheme.enlarged(GearPicture.of("drill_%s_%s" % [metal, piece]) if metal != "" else WorkerGear.shadow("drill_copper_%s" % piece), pixel)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		picture.custom_minimum_size.y = 15 * pixel
		words.add_child(picture)
		WorkersList.add_text(words, PARTS[piece], SOFT_COLOR if metal == "" else PixelTheme.TEXT_COLOR).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if PARTS.keys().any(func(piece: String) -> bool: return _rules.gear.metal_of(piece) != "bronze"):
		add_text("Forge parts on the Anvil").add_theme_color_override("font_color", SOFT_COLOR)
