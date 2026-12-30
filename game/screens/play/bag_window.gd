class_name BagWindow
extends GameWindow
## Your bag: tap an item to see it, sell one or all of it, or lock it so it is never sold by accident.
## The second tab is your collection book, and the third your Worker album.

## Something was sold for this much gold. from: the middle of the button, on the screen.
signal sold(gold: int, from: Vector2)
signal fight_wanted(boss: String)

const COLUMNS := 4
const LOCKED_ROOM := 3  # art pixels from the corner
const OFF := Color(0.5, 0.5, 0.55)
const LOCK: Array[String] = [
	"..###..",
	".#...#.",
	".#...#.",
	"#######",
	"#ooooo#",
	"#oo#oo#",
	"#ooooo#",
	"#######",
]
const LOCK_COLOR := Color(0.949, 0.788, 0.298)

var _bag: Bag
var _chosen := ""
var _grid := GridContainer.new()
var _name: Label
var _price: Label
var _one := Button.new()
var _all := Button.new()
var _lock := Button.new()
var _everything := Button.new()


func _init(bag: Bag, book: Book, pixel_size: int, can_fight: bool, album: Album = null) -> void:
	super("Bag", pixel_size, "Close")
	_bag = bag
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(_grid)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	_price = add_text("")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for button: Button in [_one, _all, _lock]:
		row.add_child(button)
	lines.add_child(row)
	_everything.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(_everything)
	_one.text = "Sell 1"
	_all.text = "Sell all"
	_one.pressed.connect(func() -> void: _sell(_one, _bag.sell(_chosen, 1)))
	_all.pressed.connect(func() -> void: _sell(_all, _bag.sell_all(_chosen)))
	_everything.pressed.connect(func() -> void: _sell(_everything, _bag.sell_everything()))
	_lock.pressed.connect(func() -> void:
		_bag.set_locked(_chosen, not _bag.is_locked(_chosen))
		_refresh())
	_refresh()
	_bag.changed.connect(_on_changed)
	_add_tabs(book, can_fight, album)


## Everything so far goes on the first page. The tabs show up with your first find.
func _add_tabs(book: Book, can_fight: bool, album: Album) -> void:
	if book.is_empty():
		return
	var items := VBoxContainer.new()
	for part: Node in lines.get_children():
		lines.remove_child(part)
		items.add_child(part)
	var page := BookPage.new(book, pixel, can_fight)
	page.fight_wanted.connect(func(boss: String) -> void:
		close()
		fight_wanted.emit(boss))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	var buttons: Array[TabButton] = [TabButton.new("Items", "stone"), TabButton.new("Book", "fossil_skull")]
	var pages: Array[Control] = [items, page]
	if album:
		buttons.append(TabButton.new("Album", "worker_blue_stand"))
		pages.append(AlbumPage.new(album, pixel))
	lines.add_child(tabs)
	for part: Control in pages:
		lines.add_child(part)
	var open := func(chosen: int) -> void:
		for number: int in pages.size():
			pages[number].visible = number == chosen
			buttons[number].show_chosen(number == chosen)
		if chosen == 1:
			book.mark_seen()
			buttons[1].show_dot(false)
	for number: int in buttons.size():
		buttons[number].fit(pixel)
		buttons[number].pressed.connect(open.bind(number))
		tabs.add_child(buttons[number])
	buttons[1].show_dot(book.has_new())
	open.call(0)


func _exit_tree() -> void:
	_bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


func _sell(button: Button, gold: int) -> void:
	if gold > 0:
		sold.emit(gold, button.get_global_rect().get_center())


func _refresh() -> void:
	var items := _bag.items()
	if _chosen not in items:
		_chosen = items[0] if not items.is_empty() else ""
	for old: Node in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	for item: String in items:
		_grid.add_child(_make_cell(item))
	var has_item := _chosen != ""
	for part: Control in [_price, _one, _all, _lock, _everything]:
		part.visible = has_item
	_name.text = Content.item_name(_chosen) if has_item else "Your bag is empty"
	if not has_item:
		return
	var locked := _bag.is_locked(_chosen)
	_price.text = "Locked, never sold" if locked else "%s gold each" % NumberText.short(Bag.price(_chosen))
	_lock.text = "Unlock" if locked else "Lock"
	_everything.text = "Sell everything +%s" % NumberText.short(_bag.worth())
	_switch(_one, not locked)
	_switch(_all, not locked)
	_switch(_everything, _bag.worth() > 0)


func _switch(button: Button, on: bool) -> void:
	button.disabled = not on
	button.modulate = Color.WHITE if on else OFF


func _make_cell(item: String) -> TabButton:
	var cell := TabButton.new(NumberText.short(_bag.amount(item)), Content.item(item).picture)
	cell.fit(pixel)
	cell.show_chosen(item == _chosen)
	cell.pressed.connect(func() -> void:
		_chosen = item
		_refresh())
	if _bag.is_locked(item):
		var lock := TextureRect.new()
		lock.texture = PixelTheme.enlarged(_lock_picture(), pixel)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.position = Vector2(LOCKED_ROOM, LOCKED_ROOM) * pixel
		cell.add_child(lock)
	return cell


static func _lock_picture() -> ImageTexture:
	var image := Image.create_empty(LOCK[0].length(), LOCK.size(), false, Image.FORMAT_RGBA8)
	for y: int in LOCK.size():
		for x: int in LOCK[y].length():
			if LOCK[y][x] != ".":
				image.set_pixel(x, y, LOCK_COLOR if LOCK[y][x] == "o" or y < 3 else LOCK_COLOR.darkened(0.45))
	return ImageTexture.create_from_image(image)
