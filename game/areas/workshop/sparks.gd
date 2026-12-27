class_name WorkshopSparks
extends RefCounted
## Small things that fly in the Workshop: sparks, smoke, and words that rise.

const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 9
const HOT: Array[Color] = [Color("fff3b0"), Color("fee761"), Color("f77622"), Color("be4a2f")]
const GRAVITY := 260.0
const WORD_FOR := 1.6

## {at, speed, age, life}
var _sparks: Array[Dictionary] = []
var _words: Array[Dictionary] = []


## Sparks that jump up from here.
func burst(at: Vector2, count: int, speed: float, colors := HOT) -> void:
	for number: int in count:
		var way := Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05))
		_sparks.append({"at": at, "speed": way * randf_range(0.35, 1.0) * speed, "age": 0.0, "life": randf_range(0.25, 0.6), "colors": colors})


## picture: shown before the text, or null.
func say(at: Vector2, text: String, color: Color, picture: Texture2D = null) -> void:
	_words.append({"at": at, "text": text, "color": color, "picture": picture, "age": 0.0})


func pass_time(delta: float) -> void:
	for spark: Dictionary in _sparks:
		spark.age += delta
		spark.speed.y += GRAVITY * delta
		spark.at += spark.speed * delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.age < spark.life)
	for word: Dictionary in _words:
		word.age += delta
	_words = _words.filter(func(word: Dictionary) -> bool: return word.age < WORD_FOR)


func draw(on: CanvasItem) -> void:
	for spark: Dictionary in _sparks:
		var share: float = spark.age / spark.life
		on.draw_rect(Rect2(spark.at.round(), Vector2.ONE * (2.0 if share < 0.4 else 1.0)), spark.colors[mini(int(share * spark.colors.size()), spark.colors.size() - 1)])
	for word: Dictionary in _words:
		var rise := roundf(24.0 * (1.0 - pow(1.0 - word.age / WORD_FOR, 2.0)))
		var width: float = width_of(word.text) + (word.picture.get_width() + 2.0 if word.picture else 0.0)
		var at: Vector2 = (word.at - Vector2(width / 2.0, rise)).round()
		if word.picture:
			on.draw_texture(word.picture, at - Vector2(0.0, word.picture.get_height()))
			at.x += word.picture.get_width() + 2.0
		write(on, at, word.text, word.color)


static func width_of(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


## Text with a black line round it.
static func write(on: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		on.draw_string(FONT, at + side, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.BLACK)
	on.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
