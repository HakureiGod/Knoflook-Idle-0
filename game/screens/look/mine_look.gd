class_name MineLook
extends LookScreen
## The page with the dirt wall of the look test.


func _make_pane() -> PixelPane:
	return MinePane.new()
