class_name ForestWindow
extends GameWindow
## Your axe and your Woodcutting: how good they are, and making the axe sharper.

const LARGE := 3
const OFF := Color(0.5, 0.5, 0.55)
const BAR := Vector2(140, 7)  # art pixels
const BAR_COLOR := Color("5ff2c8")

var _rules: ForestRules
var _sharpen := Button.new()


func _init(rules: ForestRules, pixel_size: int) -> void:
	super(rules.axe.metal_data().name, pixel_size, "Close")
	_rules = rules
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(rules.axe.picture(), LARGE * pixel)
	lines.add_child(picture)
	_sharpen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sharpen.custom_minimum_size.x = 120 * pixel
	_sharpen.pressed.connect(func() -> void:
		if _rules.axe.sharpen(_rules.bag):
			Sounds.play("sharpen")
		_refresh())
	lines.add_child(_sharpen)
	add_head("Woodcutting level %d" % rules.skills.level(ForestRules.SKILL))
	_add_progress(rules.skills.progress(ForestRules.SKILL))
	if rules.axe.next_name() != "":
		add_text("Next: the %s, at the workbench" % rules.axe.next_name().to_lower())
	add_text("Tap while the axe flashes. Five good hits in a row make a big swing.")
	_refresh()


func _refresh() -> void:
	var axe := _rules.axe
	_sharpen.text = "Hits for %d%%\n%s" % [axe.percent(),
		"+%d%% for %s gold" % [axe.next_percent(), NumberText.short(axe.cost())] if axe.can_sharpen() else "Fully sharp"]
	_sharpen.disabled = not axe.can_sharpen() or _rules.bag.amount(Bag.GOLD) < axe.cost()
	_sharpen.modulate = OFF if _sharpen.disabled else Color.WHITE


func _add_progress(progress: Dictionary) -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.custom_minimum_size = BAR * pixel
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var full := ColorRect.new()
	full.color = BAR_COLOR
	full.size = Vector2(BAR.x * progress.have / maxf(1.0, progress.needs), BAR.y) * pixel
	back.add_child(full)
	lines.add_child(back)
