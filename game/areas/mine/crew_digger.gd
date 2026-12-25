class_name MineCrewDigger
extends MineDigger
## One of your Workers on the screen. Moves like you, with their own colour, face and a plain pickaxe.

## Beside you, when you are on the same block.
const ASIDE := 9.0
const HAND_COLOR := Color("f6d7b0")

var worker: Worker
## They wave with one hand.
var waves := false
var holds_pickaxe := true


func _init(rules: MineRules, who: Worker) -> void:
	worker = who
	super(rules)
	if rules.crew:
		rules.crew.dressed.connect(_on_dressed)


## One leap to the top of another column, over everything in between.
func leap_to(from: Vector2i, to: Vector2i) -> void:
	var highest := mini(from.y, to.y)
	for column: int in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
		highest = mini(highest, _rules.top_of(column).y)
	hop((to.y - highest) * BLOCK + MineMoves.OVER, 0.42)


## Straight up and down again, or to where they should be by now.
func hop(over: float, takes: float) -> void:
	_start([{"kind": MineMoves.Kind.LEAP, "to": _cell(), "rows": 0, "seconds": takes, "over": over}])


func draw(on: CanvasItem, corner: Vector2i) -> void:
	super(on, corner)
	if waves:
		var up := roundf(sin(_time * 14.0) * 3.0)
		var hand := (feet - Vector2(corner) + Vector2(10.0 if _faces_right else -14.0, -22.0 + up)).round()
		on.draw_rect(Rect2(hand, Vector2(5, 5)), Color.BLACK)
		on.draw_rect(Rect2(hand + Vector2.ONE, Vector2(3, 3)), HAND_COLOR)


func _cell() -> Vector2i:
	return _rules.helper.cell()


func _ground(cell: Vector2i) -> Vector2:
	var place := super(cell)
	if _rules.digger == cell:
		place.x += ASIDE if cell.x < MineRules.COLUMNS / 2 else -ASIDE
	return place


func _picture(look: String) -> Texture2D:
	return WorkerPicture.make(worker.color, worker.face, look, worker.armour())


func _take_pickaxe() -> void:
	_pickaxe = MinePickaxePicture.make("", "", "", worker.rank_of("pickaxe"))


func _on_dressed(who: Worker) -> void:
	if who == worker:
		_dress()
		_take_pickaxe()


func _draw_tool(on: CanvasItem, at: Vector2) -> void:
	if holds_pickaxe:
		super(on, at)


func _draw_glow(_on: CanvasItem) -> void:
	pass
