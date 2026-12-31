class_name TestMenu
extends GameScreen
## Shortcuts for testing: go deeper, gain levels, see the speed, start over. Not for the finished game.

const SURE_FOR := 3.0
const ROOMS := 2

## The last event you asked for. The next one is another kind.
static var _event := -1
## The rarity of the last ticket you looked at. The next one is rarer.
static var _rarity := -1
static var _prize := -1

var _sure_left := 0.0

@onready var _message: Label = %Message
@onready var _start_over: Button = %StartOver


func _ready() -> void:
	%Deeper.text = "+%d rooms" % ROOMS
	%Deeper.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.skip_rooms(ROOMS)
		_message.text = "You are at %d m" % mine.depth())
	%Away.pressed.connect(func() -> void:
		var hours := Session.game.base.away_hours()
		if Session.game.crew.workers.is_empty() and Session.game.area("mine").arm.level == 0 \
				and Session.game.area("workshop").seconds_to_next() == INF:
			_message.text = "Nobody works yet"
			return
		Session.game.seen -= hours * 3600.0
		_message.text = "%d hours later. Go back now" % hours)
	%Learn.pressed.connect(func() -> void:
		Session.game.skills.add(MineRules.SKILL, 50)
		_message.text = "Mining level %d" % Session.game.skills.level(MineRules.SKILL))
	%Grow.pressed.connect(func() -> void:
		if Session.game.crew.workers.is_empty():
			_message.text = "Free a Worker first"
			return
		var worker := Session.game.crew.workers[0]
		worker.experience = maxi(worker.experience, Worker.total_for(mini(worker.level() + 3, Worker.highest_level())))
		_message.text = "%s is level %d" % [worker.name, worker.level()])
	%Rich.pressed.connect(func() -> void:
		Session.game.bag.add(Bag.GOLD, 100)
		for ore: String in AreaList.content("mine").ores:
			Session.game.bag.add(ore, 10)
		_message.text = "Look in your bag")
	%Forge.pressed.connect(func() -> void:
		var game := Session.game
		game.gear.add(MineForge.ANVIL)
		game.bag.add("copper_ore", 40)
		game.bag.add("tin_ore", 10)
		game.bag.add("coal", 40)
		for item: String in ["copper_bar", "bronze_bar", "iron_bar", "stone"]:
			game.bag.add(item, 40)
		(game.area("workshop") as WorkshopRules).finish_now()
		_message.text = "Bars, and forging is done")
	%Drill.pressed.connect(func() -> void:
		var game := Session.game
		for id: String in [MineForge.ANVIL, MineDrill.NEEDS, MineDrill.GEAR]:
			game.gear.add(id)
		if game.crew.workers.is_empty():
			var three := Crew.make(3, 4)
			three[0].job = MineHelper.AREA
			game.crew.add(three[0])
			game.crew.at_home.assign(three.slice(1))
		game.bag.add("coal", 100)
		_message.text = "Drill repaired, and 100 coal")
	%Caverns.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.skip_rooms(maxi(1, 11 - mine.ground.room))
		_message.text = "You are at %d m" % mine.depth())
	%DeepGate.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		if not mine.gate.is_beaten():
			mine.book.add_trophy(MineGate.TROPHY, 60.0)
		# The first time as you are, the second time with all it asks for.
		var is_again := mine.deep_gate.is_here()
		if is_again:
			_give_all(mine)
		mine.deep_gate.test_here(not is_again)
		_message.text = "You have all it needs. Go back" if is_again else "2 blocks left. Go back now")
	%WallBoss.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		_give_all(mine)
		# About what you have at 250 m.
		for thing: String in ["bronze_pickaxe", "bronze_helmet"]:
			mine.gear.add(thing)
		mine.pickaxe.sharpened = maxi(mine.pickaxe.sharpened, int(mine.pickaxe.metal_data().highest))
		mine.deep_gate.fight()
		_message.text = "It wakes up. Go back now")
	%WallHalf.pressed.connect(func() -> void:
		%WallBoss.pressed.emit()
		var boss: MineWallBoss = Session.game.area("mine").wall_boss
		boss.health = boss.most_health() / 2 + 1
		_message.text = "One hit, and the lights go out")
	%WallWin.pressed.connect(func() -> void:
		%WallBoss.pressed.emit()
		var boss: MineWallBoss = Session.game.area("mine").wall_boss
		boss.is_dark = true
		boss.health = 300
		_message.text = "A few hits left. Go back now")
	%Logs.pressed.connect(func() -> void:
		Session.game.bag.add("oak_log", 100)
		Session.game.bag.add("blue_oak_log", 40)
		Session.game.bag.add(Bag.GOLD, 500)
		for item: String in ["oak_plank", "oak_beam", "blue_oak_plank", "blue_oak_beam", "copper_bar", "bronze_bar", "iron_bar"]:
			Session.game.bag.add(item, 40)
		Session.game.bag.add(Bag.GOLD, 5000)
		var crafting := Session.game.skills.experience(WorkshopSawmill.SKILL)
		Session.game.skills.add(WorkshopSawmill.SKILL, maxi(0, Skills.total_for(10) - crafting))
		_message.text = "Wood, bars and Crafting 10")
	%Axe.pressed.connect(func() -> void:
		if Session.game.crew.workers.is_empty():
			_message.text = "Free a Worker first"
			return
		Session.game.gear.add("crew_copper_axe")
		_message.text = "A crew axe. Give it on the Workers tab")
	%Wood.pressed.connect(func() -> void:
		var skills := Session.game.skills
		var level := mini(skills.level(ForestRules.SKILL) + 3, Skills.highest_level())
		skills.add(ForestRules.SKILL, Skills.total_for(level) - skills.experience(ForestRules.SKILL))
		_message.text = "Woodcutting level %d" % level)
	%Forest.pressed.connect(func() -> void:
		for boss: String in [MineGate.TROPHY, MineDeepGate.DEEP_TROPHY]:
			if not Session.game.book.has_trophy(boss):
				Session.game.book.add_trophy(boss, 90.0)
		_message.text = "Go back, and tap Surface")
	%Night.pressed.connect(func() -> void:
		var day: ForestDay = Session.game.area("forest").day
		day.run(maxf(0.0, day.seconds_to_turn() - 65.0))
		_message.text = "It gets %s in a minute" % ("light" if day.is_night() else "dark"))
	%Merchant.pressed.connect(func() -> void:
		var day: ForestDay = Session.game.area("forest").day
		day.run(day.length() - day.time)
		_message.text = "A new morning, with other things to swap")
	%Plants.pressed.connect(func() -> void:
		for kind: String in AreaList.content("forest").plants.kinds:
			Session.game.bag.add(kind, 8)
		_message.text = "8 of every plant. Go and cook")
	%Rare.pressed.connect(func() -> void:
		var forest: ForestRules = Session.game.area("forest")
		forest.plants.grow("moonflower" if forest.day.is_night() else "goldleaf")
		_message.text = "It sparkles in the Forest")
	%Marsh.pressed.connect(func() -> void:
		var forest: ForestRules = Session.game.area("forest")
		forest.skills.add(ForestRules.SKILL, maxi(0, Skills.total_for(forest.bridge.level()) - forest.skills.experience(ForestRules.SKILL)))
		for tree: Dictionary in forest.trees:
			if tree.kind == ForestRules.FALLEN:
				tree.stage = ForestRules.Stage.GONE
				tree.grows_in = INF
		for item: String in forest.bridge.cost():
			Session.game.bag.add(item, int(forest.bridge.cost()[item]))
		forest.stand_at(ForestBridge.place() - Vector2(6.0, 0.0))
		_message.text = "At the old bridge, with wood")
	%Animal.pressed.connect(func() -> void:
		var animals: ForestAnimals = Session.game.area("forest").animals
		animals.now = {}
		animals.come_soon()
		_message.text = "One comes in the Forest. Another kind each time")
	%Golden.pressed.connect(func() -> void:
		var forest: ForestRules = Session.game.area("forest")
		forest.golden.chest = {}
		forest.golden.comes_in = 0.0
		forest.animals.now = {}
		forest.animals.come_soon()
		_message.text = "It waits for you in the Forest")
	%Ruins.pressed.connect(func() -> void:
		var forest: ForestRules = Session.game.area("forest")
		forest.ruins.fill()
		Session.game.bag.add("oak_plank", 40)
		Session.game.bag.add("stone", 30)
		_message.text = "All full, and wood and stone for the shrine")
	%Slime.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.slimes.come(randi_range(0, MineRules.COLUMNS - 1))
		_message.text = "Go back now, it hops away soon")
	%Power.pressed.connect(func() -> void:
		Session.game.area("mine").charges.fill_all()
		_message.text = "All power moves ready")
	%Cave.pressed.connect(func() -> void:
		Session.game.area("mine").caves.ask_here()
		Session.game.area("mine").charges.fill_all()
		_message.text = "A crack in this room")
	%Event.pressed.connect(func() -> void:
		var events: MineEvents = Session.game.area("mine").events
		var kinds: Array = AreaList.content("mine").events.deep_kinds
		_event = (_event + 1) % kinds.size()
		events.warn(kinds[_event])
		_message.text = "%s Go back now" % AreaList.content("mine").events.names[kinds[_event]])
	%Waits.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		if mine.arm.level == 0:
			mine.arm.level = 1
		var kinds: Array = AreaList.content("mine").events.deep_kinds
		_event = (_event + 1) % kinds.size()
		mine.events.waiting.append(kinds[_event])
		_message.text = "You have the arm, 1 event waits")
	%Door.pressed.connect(func() -> void:
		Session.game.area("mine").door.ask_here()
		_message.text = "A door when this room is empty")
	%Boss.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.pickaxe.sharpened = maxi(mine.pickaxe.sharpened, 4)  # about what you have at 100 m
		mine.gate.has_handle = true
		mine.skills.add(MineRules.SKILL, maxi(0, Skills.total_for(MineGate.needed_level()) - mine.skills.experience(MineRules.SKILL)))
		mine.gate.fight()
		_message.text = "The boss wakes up. Go back now")
	%Gate.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.gate.has_handle = false
		mine.gate.test_again()
		_message.text = "2 blocks left. Go back now")
	%BossWin.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.gate.test_again()
		%Boss.pressed.emit()
		mine.boss.skip_to_second_half()
		mine.boss.health = 40
		_message.text = "A few hits left. Go back now")
	%Ticket.pressed.connect(func() -> void:
		Session.game.tickets.gain()
		_message.text = "%d tickets, for your Barracks" % Session.game.tickets.count)
	%Shows.pressed.connect(func() -> void:
		var rarities: Array = Content.file("workers").rarities.keys()
		_rarity = (_rarity + 1) % rarities.size()
		var luck := RandomNumberGenerator.new()
		luck.randomize()
		add_child(TicketShow.new(Session.game.crew.make_one(rarities[_rarity], luck), pixel))
		_message.text = "Only to look, nobody joins")
	%Chests.pressed.connect(func() -> void:
		var gate: MineGate = Session.game.area("mine").gate
		var prizes := gate.prizes()
		_prize = (_prize + 1) % prizes.size()
		add_child(ChestShow.new(prizes[_prize], prizes, pixel))
		_message.text = "Only to look, you get nothing")
	%Speed.pressed.connect(func() -> void:
		PlayScreen.shows_speed = not PlayScreen.shows_speed
		_message.text = "The speed is %s" % ("shown" if PlayScreen.shows_speed else "hidden"))
	%Back.pressed.connect(go_back)
	_start_over.pressed.connect(_ask_start_over)
	super()


## Everything the gate at 250 m asks for.
func _give_all(mine: MineRules) -> void:
	if not mine.gate.is_beaten():
		mine.book.add_trophy(MineGate.TROPHY, 60.0)
	mine.gear.add(mine.deep_gate.content().gear)
	while mine.crew.workers.size() < 2:
		mine.crew.add(Crew.make(2, 4)[mine.crew.workers.size()])
	for worker: Worker in mine.crew.workers:
		worker.experience = maxi(worker.experience, Worker.total_for(int(mine.deep_gate.content().level)))


func _process(delta: float) -> void:
	if _sure_left > 0.0:
		_sure_left -= delta
		if _sure_left <= 0.0:
			_start_over.text = "Restart"


## The first tap asks, the second one within a few seconds does it.
func _ask_start_over() -> void:
	if _sure_left <= 0.0:
		_sure_left = SURE_FOR
		_start_over.text = "Sure? Tap again"
		return
	_sure_left = 0.0
	_start_over.text = "Restart"
	Session.start_over()
	_message.text = "A new game"
