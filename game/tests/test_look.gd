extends TestCase
## The shared pixel size, and how a finger drags the view.


func test_pixels_are_whole_and_six_blocks_fit() -> void:
	for screen: Vector2i in [Vector2i(1080, 2340), Vector2i(720, 1280), Vector2i(1440, 3120),
			Vector2i(1080, 1920), Vector2i(412, 915)]:
		var pixel := PixelSize.on(screen)
		check(PixelSize.MINE_WIDTH * pixel <= screen.x, "6 blocks fit on %s" % screen)
	check(PixelSize.on(Vector2i(1080, 2340)) == 5, "a 1080 wide phone gets 5 by 5, as in the old game")


func test_finger_glide_stops() -> void:
	var drag := FingerDrag.new()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	drag.read(press)
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(0.0, 40.0)
	drag.read(move)
	check(drag.take(0.016) == Vector2(0.0, 40.0), "the view follows the finger exactly")
	press.pressed = false
	drag.read(press)
	check(drag.take(0.016).y > 0.0, "it glides on")
	for step: int in 600:
		drag.take(0.016)
	check(drag.take(0.016) == Vector2.ZERO, "and stops")
