class_name WorkerGear
extends VBoxContainer
## On the page of a Worker: the pickaxe and the helmet they wear. Tap one to give them another.

signal changed

const NAMES: Dictionary[String, String] = {"pickaxe": "Pickaxe", "helmet": "Helmet", "axe": "Axe"}

var _worker: Worker
var _pixel := 1
## The piece you tapped on, or "".
var _open := ""


func _init(worker: Worker, pixel: int, open := "") -> void:
	_worker = worker
	_pixel = pixel
	_open = open
	_refresh()


## If there is anything to give.
static func is_needed(gear: Gear) -> bool:
	return NAMES.keys().any(func(piece: String) -> bool: return not Crew.gear_for(piece, gear).is_empty())


func _refresh() -> void:
	StationWindow.clear(self)
	WorkersList.add_text(self, "Gear", WorkersList.NAME_COLOR)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2 * _pixel)
	add_child(row)
	for piece: String in NAMES:
		if piece == "axe" and not WorkerJob.is_needed():
			continue
		row.add_child(_slot(piece))
	if _worker.wears.axe != "" and (_open == "axe" or _worker.job == "forest"):
		_add_axe()
	if _open == "":
		return
	var all := Crew.gear_for(_open, Session.game.gear)
	if all.is_empty():
		WorkersList.add_text(self, "Make one at the workbench first" if _open == "axe" else "Forge one on the Anvil first", WorkersList.SOFT_COLOR)
	for id: String in all:
		if _worker.wears[_open] != id or (_open == "axe" and Session.game.crew.free_gear(id, Session.game.gear) > 0):
			add_child(_offer(id))
	if _worker.wears[_open] != "" and _open != "axe":
		add_child(_button("Take it off", null, func() -> void: _give("")))


## How sharp it is, and making it sharp again.
func _add_axe() -> void:
	if _worker.keeps_sharp():
		WorkersList.add_text(self, "Their axe never gets blunt", WorkerPage.DONE_COLOR)
		return
	WorkersList.add_text(self, "The axe is worn: half speed" if _worker.is_axe_worn() else "Axe: %d%% sharp" % ceili(_worker.axe_share() * 100.0),
		WorkerPage.WARN_COLOR if _worker.is_axe_worn() else PixelTheme.TEXT_COLOR)
	var cost := _worker.sharpen_cost()
	var button := _button("Sharpen for %s gold" % NumberText.short(cost), null, func() -> void:
		if _worker.sharpen_axe(Session.game.bag):
			Sounds.play("sharpen")
			changed.emit())
	button.disabled = _worker.axe_share() > 0.95 or Session.game.bag.amount(Bag.GOLD) < cost
	add_child(button)
	WorkersList.add_text(self, "Lasts %s. A bit shorter each time you sharpen it." % NumberText.time(_worker.axe_lasts()), WorkersList.SOFT_COLOR)


func _slot(piece: String) -> Button:
	var id := _worker.wears[piece]
	var button := TabButton.new("%s\n%s" % [NAMES[piece], _worker.metal_of(piece).capitalize() if id != "" else "Tap here"
		if not Crew.gear_for(piece, Session.game.gear).is_empty() else "None yet"], "")
	button.set_picture(GearPicture.of(id) if id != "" else shadow("crew_copper_%s" % piece))
	button.fit(_pixel)
	button.make_narrow(_pixel, 2)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.show_chosen(piece == _open)
	button.show_dot(Crew.gear_for(piece, Session.game.gear).any(func(other: String) -> bool:
		return Session.game.crew.free_gear(other, Session.game.gear) > 0 and Gear.data(other).rank > _worker.rank_of(piece)))
	button.pressed.connect(func() -> void:
		_open = "" if _open == piece else piece
		_refresh.call_deferred())
	return button


func _offer(id: String) -> Button:
	if _open == "axe" and Session.game.crew.free_gear(id, Session.game.gear) <= 0:
		var none := _button("%s\nSomebody else has it. Make another one at the workbench" % Gear.data(id).name, GearPicture.of(id), func() -> void: pass)
		none.disabled = true
		return none
	var other := Session.game.crew.wearer(id, _worker) if Session.game.crew.free_gear(id, Session.game.gear) <= 0 else null
	var what: String = Gear.data(id).text.trim_prefix("For one Worker: ")
	what = what.left(1).to_upper() + what.substr(1)
	return _button("%s\n%s" % ["Give it" if _open == "axe" else "Put it on" if other == null else "Take it from %s" % other.name, what],
		GearPicture.of(id), func() -> void: _give(id))


func _button(text: String, picture: Texture2D, does: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD if picture else TextServer.AUTOWRAP_OFF
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.icon = PixelTheme.enlarged(picture, _pixel) if picture else null
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if picture else Control.SIZE_SHRINK_CENTER
	button.pressed.connect(does)
	return button


func _give(id: String) -> void:
	if Session.game.crew.give(_worker, _open, id, Session.game.gear):
		Sounds.play("make" if id != "" else "pick")
		changed.emit()


## What could be there, in one dark colour.
static func shadow(id: String) -> Texture2D:
	var image := GearPicture.of(id).get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				image.set_pixel(x, y, Color("5f6785"))
	return ImageTexture.create_from_image(image)
