class_name MerchantWindow
extends GameWindow
## What the merchant has today: three swaps, and one special thing for gold.

const GOOD_COLOR := Color("5ff2c8")
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const BUTTON_WIDE := 44  # art pixels

var _rules: ForestRules
var _merchant: ForestMerchant
var _says: Label
var _list := VBoxContainer.new()
var _stays: Label


func _init(rules: ForestRules, pixel_size: int) -> void:
	super("Merchant", pixel_size, "Close")
	_rules = rules
	_merchant = rules.merchant
	_merchant.look()
	var head := HBoxContainer.new()
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(Art.picture(ForestMerchantShow.PERSON), 2 * pixel)
	head.add_child(picture)
	_says = _text(_merchant.greeting())
	_says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_says)
	lines.add_child(head)
	lines.add_child(_list)
	_stays = add_text("")
	_stays.add_theme_color_override("font_color", SOFT_COLOR)
	_refresh()
	_rules.bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


## He packs his things when it gets dark.
func _process(_delta: float) -> void:
	_stays.text = "He leaves in %s" % NumberText.clock(_merchant.seconds_left())
	if not _merchant.is_here():
		close()


func _refresh() -> void:
	StationWindow.clear(_list)
	for id: String in _merchant.swaps:
		_add_swap(id)
	_add_special()


static func _things(items: Dictionary) -> String:
	return ", ".join(items.keys().map(func(item: String) -> String: return Content.item_name(item)))


func _add_swap(id: String) -> void:
	var data := ForestMerchant.swap(id)
	var left: int = _merchant.swaps[id]
	var row := _add_row("%s for %s" % [_things(data.needs), _things(data.gives).to_lower()])
	var needs := HBoxContainer.new()
	StationWindow.show_needs(needs, data.needs, _rules.bag, pixel)
	row.add_child(needs)
	var arrow := Label.new()
	arrow.text = ">"
	row.add_child(arrow)
	for item: String in data.gives:
		_add_number(row, item, "%d" % int(data.gives[item]))
	_add_button(row, "Swap %dx" % left if left > 0 else "Done", _merchant.can_swap(id), func() -> void:
		if _merchant.do_swap(id):
			_thank("coins"))


func _add_special() -> void:
	var special := _merchant.special
	_add_special_head()
	var is_find: bool = special.find != ""
	var is_ticket: bool = special.kind == Tickets.ITEM
	var what: String = "%s, for your book" % Book.find_name(special.find) if is_find else "A Worker ticket" if is_ticket else "%dx %s" % [special.count, Content.item_name(special.kind).to_lower()]
	var row := _add_row(what)
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(Art.picture(special.find if is_find else special.kind if is_ticket else Content.item(special.kind).picture), pixel)
	row.add_child(picture)
	var price := HBoxContainer.new()
	StationWindow.show_needs(price, {Bag.GOLD: special.price}, _rules.bag, pixel)
	row.add_child(price)
	_add_button(row, "Sold" if special.sold else "Buy", _merchant.can_buy(), func() -> void:
		var full := _merchant.buy()
		if special.sold:
			Input.vibrate_handheld(100)
			_thank("tune_rare")
			if full != "":
				_says.text = "%s is full! %s" % [Book.sets()[full].name, Book.sets()[full].text])


func _add_special_head() -> void:
	var label := _text("Special today")
	label.add_theme_color_override("font_color", HEAD_COLOR)
	_list.add_child(label)


func _add_row(text: String) -> HBoxContainer:
	var label := _text(text)
	_list.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5 * pixel)
	_list.add_child(row)
	return row


func _add_number(row: Container, item: String, text: String) -> void:
	var line := ItemLine.new(item, false)
	line.fit(pixel)
	line.show_number(text)
	row.add_child(line)


func _add_button(row: Container, text: String, is_on: bool, pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.x = BUTTON_WIDE * pixel
	button.pressed.connect(pressed)
	StationWindow.switch(button, is_on)
	row.add_child(button)


func _thank(sound: String) -> void:
	Sounds.play(sound)
	Input.vibrate_handheld(40)
	var thanks: Array = AreaList.content("forest").merchant.thanks
	_says.text = thanks.pick_random()
	_says.add_theme_color_override("font_color", GOOD_COLOR)
	_refresh.call_deferred()
