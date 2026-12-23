class_name ForestLook
extends LookScreen
## The page with the forest clearing of the look test.


func _make_pane() -> PixelPane:
	return ForestPane.new()
