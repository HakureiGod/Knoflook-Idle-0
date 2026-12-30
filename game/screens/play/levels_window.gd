class_name LevelsWindow
extends GameWindow
## All your levels together: your skills with what comes next, and under them your Workers. Opens with the star at the top.

const PLACE := 22  # art pixels, for the picture
const BAR_HEIGHT := 5
const AROUND_BAR := 2
const BETWEEN := 5
const MOST_HEIGHT := 0.72  # of the screen, then it scrolls
const NAMED := 2  # more than this at one level is only counted
const ROOM := 3  # art pixels around the star where a tap counts too
const DARK := Color(0.0, 0.0, 0.0, 0.6)
const SOFT_COLOR := Color(0.584, 0.624, 0.741)

var _game: Game
var _goals: Array[Dictionary] = []
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
## What changes while you look: {of: a skill or a Worker, level, bar, next}.
var _live: Array[Dictionary] = []


func _init(game: Game, pixel_size: int) -> void:
	super("Levels", pixel_size, "Close")
	_game = game
	for area: AreaRules in game.areas:
		_goals.append_array(area.level_goals())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 4 * pixel
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", BETWEEN * pixel)
	_scroll.add_child(_rows)
	lines.add_child(_scroll)
	var skills: Dictionary = Content.file("skills").skills
	for skill: String in skills:
		if is_known(game, skill):
			_add_row(skill, PixelTheme.enlarged(Art.picture(skills[skill].picture), pixel), true)
		else:
			_add_unknown(skills[skill])
	if not game.crew.workers.is_empty():
		var head := WorkersList.add_text(_rows, "Your Workers", HEAD_COLOR)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for worker: Worker in game.crew.workers:
		_add_row(worker, _face(worker), false)
	_refresh()


## You can work on this skill, or did so before.
static func is_known(game: Game, skill: String) -> bool:
	var data: Dictionary = Content.file("skills").skills[skill]
	return not data.has("with") or game.unlocks.is_open(data.with) or game.skills.experience(skill) > 0


## "Level 4: oak long handle, oak light handle and 3 more".
static func goal_text(goal: Dictionary) -> String:
	if goal.is_empty():
		return "All open for now"
	var names: Array = goal.what.slice(0, NAMED)
	var more: int = goal.what.size() - names.size()
	return "Level %d: %s" % [goal.level, ", ".join(names) + (" and %d more" % more if more > 0 else "")]


## The star at the top. It takes no more height than your gold.
static func fit_button(star: Button, pixel_size: int) -> void:
	star.icon = PixelTheme.enlarged(Art.picture("levels_star"), pixel_size)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxEmpty.new()
		box.content_margin_left = ROOM * pixel_size
		box.content_margin_right = ROOM * pixel_size
		star.add_theme_stylebox_override(state, box)


func _process(_delta: float) -> void:
	_refresh()
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, size.y * MOST_HEIGHT)


func _add_row(of: Variant, picture: Texture2D, has_next: bool) -> void:
	var words := _add_words(picture, Color.WHITE)
	var level := WorkersList.add_text(words, "", HEAD_COLOR if has_next else PixelTheme.TEXT_COLOR)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = BAR_HEIGHT * pixel
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [Control.new(), bar, Control.new()] as Array[Control]:
		if part != bar:
			part.custom_minimum_size.y = AROUND_BAR * pixel
		words.add_child(part)
	_live.append({"of": of, "level": level, "bar": bar, "next": WorkersList.add_text(words, "", SOFT_COLOR) if has_next else null})


func _face(worker: Worker) -> Texture2D:
	var picture := WorkersList.picture_of(worker, pixel)
	var face := picture.texture
	picture.free()
	return face


func _add_unknown(data: Dictionary) -> void:
	var words := _add_words(PixelTheme.enlarged(Art.picture(data.picture), pixel), DARK)
	WorkersList.add_text(words, "???", SOFT_COLOR)
	WorkersList.add_text(words, data.hint, SOFT_COLOR)


func _add_words(picture: Texture2D, shade: Color) -> VBoxContainer:
	var row := HBoxContainer.new()
	var shown := TextureRect.new()
	shown.texture = picture
	shown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	shown.custom_minimum_size.x = PLACE * pixel
	shown.self_modulate = shade
	row.add_child(shown)
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	_rows.add_child(row)
	return words


func _refresh() -> void:
	for row: Dictionary in _live:
		var worker: Worker = row.of if row.of is Worker else null
		var progress: Dictionary = worker.progress() if worker else _game.skills.progress(row.of)
		var is_highest: bool = progress.needs == 0
		row.bar.value = 1.0 if is_highest else float(progress.have) / progress.needs
		if worker:
			row.level.text = "%s, level %d" % [worker.name, worker.level()]
			continue
		row.level.text = "%s %d" % [Content.file("skills").skills[row.of].name, _game.skills.level(row.of)]
		row.next.text = ("The highest level" if is_highest else "%s more for level %d" % [NumberText.short(progress.needs - progress.have), _game.skills.level(row.of) + 1]) \
			+ "\n" + goal_text(_game.skills.next_goal(row.of, _goals))
