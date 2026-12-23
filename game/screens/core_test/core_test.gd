class_name CoreTest
extends GameScreen
## A plain page to try the core: items, gold, a skill, something hidden, time away and saving.
## Goes away after Milestone 0.

const ORE := "copper_ore"
const SKILL := "mining"
const SECRET := "test_secret"
const SKIP_HOURS := 8
const SURE_FOR := 3.0

var _lines: Dictionary[String, ItemLine] = {}
var _sure_left := 0.0

@onready var _items: VBoxContainer = %Items
@onready var _skill: Label = %Skill
@onready var _bar: ProgressBar = %Bar
@onready var _message: Label = %Message
@onready var _secret: Label = %Secret
@onready var _worker: TextureRect = %Worker
@onready var _start_over: Button = %StartOver


func _ready() -> void:
	for item: String in [Bag.GOLD, ORE]:
		_lines[item] = ItemLine.new(item)
		_items.add_child(_lines[item])
	_worker.texture = Outline.around(WorkerPicture.make("blue", 8, "right"), Color.BLACK)
	%AddOre.pressed.connect(func() -> void: Session.game.bag.add(ORE, 10))
	%AddGold.pressed.connect(func() -> void: Session.game.bag.add(Bag.GOLD, 1_000_000))
	%Sell.pressed.connect(_sell)
	%Learn.pressed.connect(func() -> void: Session.game.skills.add(SKILL, 50))
	%Skip.pressed.connect(func() -> void: Session.skip(SKIP_HOURS * 3600.0))
	%Back.pressed.connect(go_back)
	_start_over.pressed.connect(_ask_start_over)
	_listen()
	super()


func _fit() -> void:
	for item: String in _lines:
		_lines[item].fit(pixel)
	_worker.custom_minimum_size = _worker.texture.get_size() * pixel
	_bar.custom_minimum_size.y = 5 * pixel
	%Lines.add_theme_constant_override("separation", 5 * pixel)
	for side: String in ["left", "right", "top", "bottom"]:
		%Room.add_theme_constant_override("margin_" + side, 10 * pixel)


func _process(delta: float) -> void:
	var game := Session.game
	for item: String in _lines:
		_lines[item].show_number(NumberText.short(game.bag.amount(item)))
	var progress := game.skills.progress(SKILL)
	_skill.text = "Mining level %d  (%s / %s)" % [game.skills.level(SKILL),
		NumberText.short(progress.have), NumberText.short(progress.needs)]
	_bar.max_value = maxi(1, progress.needs)
	_bar.value = progress.have
	_secret.visible = game.unlocks.is_open(SECRET)
	if _sure_left > 0.0:
		_sure_left -= delta
		if _sure_left <= 0.0:
			_start_over.text = "Start over"


func _listen() -> void:
	Session.game.skills.level_reached.connect(
		func(_skill_name: String, level: int) -> void: _message.text = "Mining is now level %d!" % level)
	Session.game.unlocks.opened.connect(
		func(_id: String) -> void: _message.text = "Something new appeared!")


func _sell() -> void:
	_message.text = "Sold for %s gold" % NumberText.short(Session.game.bag.sell_all(ORE))


## The first tap asks, the second one within a few seconds does it.
func _ask_start_over() -> void:
	if _sure_left <= 0.0:
		_sure_left = SURE_FOR
		_start_over.text = "Sure? Tap again"
		return
	_sure_left = 0.0
	_start_over.text = "Start over"
	Session.start_over()
	_listen()
	_message.text = "A new game"
