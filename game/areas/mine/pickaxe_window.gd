class_name PickaxeWindow
extends GameWindow
## Your pickaxe: make it sharper, make parts from ores, and swap them for free.

const LARGE := 3
const SLOT_NAMES: Dictionary[String, String] = {"head": "Head", "handle": "Handle", "gem": "Gem"}
const OLD_NAMES: Dictionary[String, String] = {"head": "Old head", "handle": "Old handle", "gem": "No gem"}
const OLD_TEXT := "Nothing special"
const SHORT_COLOR := Color(0.95, 0.45, 0.4)
const OFF := Color(0.5, 0.5, 0.55)

var _rules: MineRules
var _slot := MinePickaxe.HEAD
var _chosen := ""
var _picture := TextureRect.new()
var _sharpen := Button.new()
var _slots := HBoxContainer.new()
var _parts := HBoxContainer.new()
var _name: Label
var _text_line: Label
var _cost := HBoxContainer.new()
var _use := Button.new()


func _init(rules: MineRules, pixel_size: int) -> void:
	super("Pickaxe", pixel_size, "Close")
	_rules = rules
	_chosen = _rules.pickaxe.worn(_slot)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.custom_minimum_size.y = 23 * LARGE * pixel
	lines.add_child(_picture)
	lines.add_child(_sharpen)
	for row: HBoxContainer in [_slots, _parts]:
		lines.add_child(row)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	_text_line = add_text("")
	_text_line.custom_minimum_size.y = 22 * pixel  # room for two lines, so nothing jumps
	lines.add_child(_cost)
	lines.add_child(_use)
	for row: HBoxContainer in [_slots, _parts, _cost]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	_parts.add_theme_constant_override("separation", 2 * pixel)
	_cost.custom_minimum_size.y = 13 * pixel
	for button: Button in [_sharpen, _use]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sharpen.pressed.connect(_on_sharpen)
	_use.pressed.connect(_on_use)
	_refresh()
	_rules.bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


func _on_sharpen() -> void:
	if MineBench.sharpen(_rules):
		Sounds.play("sharpen")
	_refresh()


func _on_use() -> void:
	if not _rules.pickaxe.is_made(_chosen):
		if MineBench.make_part(_rules, _chosen):
			Sounds.play("make")
	else:
		_rules.pickaxe.wear(_slot, _chosen)
		Sounds.play("pick")
	_refresh()


func _refresh() -> void:
	var pickaxe := _rules.pickaxe
	_picture.texture = PixelTheme.enlarged(MinePickaxePicture.make(pickaxe.worn(MinePickaxe.HEAD),
		pickaxe.worn(MinePickaxe.HANDLE), pickaxe.worn(MinePickaxe.GEM)), LARGE * pixel)
	_sharpen.text = "%s damage. +1 for %s gold" % [
		NumberText.short(pickaxe.power()), NumberText.short(pickaxe.sharpen_cost())]
	_switch(_sharpen, _rules.bag.amount(Bag.GOLD) >= pickaxe.sharpen_cost())
	_empty(_slots)
	for slot: String in MinePickaxe.SLOTS:
		var cell := _make_cell(slot, pickaxe.worn(slot), SLOT_NAMES[slot], slot == _slot)
		cell.show_dot(pickaxe.parts_for(slot).any(func(part: String) -> bool: return MineBench.can_make(_rules, part)))
		cell.pressed.connect(_choose.bind(slot, pickaxe.worn(slot)))
		_slots.add_child(cell)
	_empty(_parts)
	for id: String in [""] + pickaxe.parts_for(_slot):
		var word := "In use" if id == pickaxe.worn(_slot) else "Yours" if pickaxe.is_made(id) else "Boss" if pickaxe.part(id).has("from") else "Make"
		var cell := _make_cell(_slot, id, word, id == _chosen)
		cell.show_dot(MineBench.can_make(_rules, id))
		cell.pressed.connect(_choose.bind(_slot, id))
		cell.make_narrow(pixel)
		_parts.add_child(cell)
	_show_chosen()


func _show_chosen() -> void:
	var pickaxe := _rules.pickaxe
	var part := pickaxe.part(_chosen)
	_name.text = part.get("name", OLD_NAMES[_slot])
	_text_line.text = part.get("text", OLD_TEXT)
	_empty(_cost)
	var made := pickaxe.is_made(_chosen)
	if not made and part.has("from"):
		_text_line.text = "%s. %s" % [part.text, part.from]
	elif not made:
		for item: String in part.cost:
			var line := ItemLine.new(item, false)
			var have := _rules.bag.amount(item)
			line.fit(pixel)
			line.show_number("%s/%s" % [NumberText.short(have), NumberText.short(int(part.cost[item]))])
			if have < int(part.cost[item]):
				line.color_number(SHORT_COLOR)
			_cost.add_child(line)
	var in_use := pickaxe.worn(_slot) == _chosen
	_use.text = "In use" if in_use else "Put on" if made else "Not yet" if part.has("from") else "Make"
	_switch(_use, not in_use and (made or MineBench.can_make(_rules, _chosen)))


func _choose(slot: String, id: String) -> void:
	_slot = slot
	_chosen = id
	_refresh.call_deferred()


func _make_cell(slot: String, id: String, word: String, chosen: bool) -> TabButton:
	var cell := TabButton.new(word, "")
	cell.set_picture(MinePickaxePicture.of_part(slot, id))
	cell.fit(pixel)
	cell.show_chosen(chosen)
	cell.size_flags_vertical = Control.SIZE_FILL
	return cell


func _switch(button: Button, on: bool) -> void:
	button.disabled = not on
	button.modulate = Color.WHITE if on else OFF


func _empty(row: Node) -> void:
	for old: Node in row.get_children():
		row.remove_child(old)
		old.queue_free()
