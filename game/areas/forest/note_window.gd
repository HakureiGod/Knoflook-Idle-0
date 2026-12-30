class_name NoteWindow
extends GameWindow
## An old note you found in a ruin.

const LARGE := 3


func _init(note: String, full: String, pixel_size: int) -> void:
	super("Old note", pixel_size, "Close")
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(Art.picture(note), LARGE * pixel)
	lines.add_child(picture)
	add_head(Book.find_name(note))
	add_text(Book.text_of(note))
	add_text("%s is full! %s" % [Book.sets()[full].name, Book.sets()[full].text] if full != "" else "It is in your book now").add_theme_color_override("font_color", Color("5ff2c8"))
