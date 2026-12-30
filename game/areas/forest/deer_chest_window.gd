class_name DeerChestWindow
extends GameWindow
## The chest the golden deer brought you to: the show with the reel, and then everything that was in it.

var _rules: ForestRules
var _show: ChestShow
var _got := {}
var _prize: Dictionary


func _init(rules: ForestRules, pixel_size: int) -> void:
	super("Golden deer", pixel_size, "Go on")
	_rules = rules
	_prize = rules.golden.chest.prize
	add_text("In the chest:")
	_show = ChestShow.new(_prize, rules.golden.prizes(), pixel)
	_show.title = "Golden chest"
	_show.landed.connect(_take)
	_show.closed.connect(func() -> void:
		_take()
		_tell())
	add_child(_show)


## Only now it is yours, because your gold at the top would give it away.
func _take() -> void:
	if _got.is_empty():
		_got = _rules.golden.open_chest()
		_show.rest.assign(_got.keys())


## The back button opens it, too.
func close() -> void:
	if is_instance_valid(_show) and not _show.is_queued_for_deletion():
		_show.close()
	else:
		super()


func _tell() -> void:
	for item: String in _got:
		if item == Tickets.ITEM:
			add_text("A Worker ticket!")
			continue
		var line := ItemLine.new(item)
		line.fit(pixel)
		line.show_number("+%s" % NumberText.short(int(_got[item])))
		lines.add_child(line)
	Sounds.play("coins")
