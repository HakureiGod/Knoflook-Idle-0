class_name BossWindow
extends GameWindow
## You lost: what hit you most, and what to do about it. Then you try again, or go back up to dig first.

## You may still be tapping when it opens, so the buttons wait a moment.
const WAITS := 0.8

var tries_again := false

var _again := Button.new()
var _open_for := 0.0


func _init(boss: MineBoss, is_beaten: bool, pixel_size: int) -> void:
	super("Knocked out", pixel_size, "Go back" if is_beaten else "Dig first")
	var content: Dictionary = AreaList.content("mine").boss
	add_head("%s had %d%% left" % [content.name, ceili(100.0 * boss.health / boss.most_health())])
	add_text("You lose nothing.")
	if boss.worst() != "":
		add_text("The %s hit you most. %s" % [boss.worst(), content.attacks[boss.worst()].tip])
	_again.text = "Try again"
	_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_again.pressed.connect(func() -> void:
		tries_again = true
		close())
	lines.add_child(_again)
	_show_ready(false)


func _process(delta: float) -> void:
	_open_for += delta
	if _open_for >= WAITS and _again.disabled:
		_show_ready(true)


func _show_ready(is_ready: bool) -> void:
	for button: Button in [_again, close_button]:
		button.disabled = not is_ready
		button.modulate.a = 1.0 if is_ready else 0.4
