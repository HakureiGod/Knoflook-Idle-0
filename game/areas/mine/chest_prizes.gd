class_name MineChestPrizes
extends RefCounted
## What the reel in a boss chest can stop at, on top of what is always in it. The numbers are in content.json.


## Each {name, item, count, chance, rank, heap: how many you see in each row of the picture}. Without a Barracks something else takes the place of the ticket.
static func all(content: Dictionary, book: Book, has_tickets: bool) -> Array[Dictionary]:
	var prizes: Array[Dictionary] = []
	for prize: Dictionary in content.prizes:
		var made := prize.duplicate()
		if prize.item == Tickets.ITEM and not has_tickets:
			made.merge(prize.instead, true)
		made.erase("instead")
		made.count = book.more(Book.GOLD, int(made.count)) if made.item == Bag.GOLD else int(made.count)
		prizes.append(made)
	return prizes


## By the chances you see beside the button.
static func pick(prizes: Array[Dictionary], luck: RandomNumberGenerator) -> Dictionary:
	return prizes[luck.rand_weighted(PackedFloat32Array(prizes.map(func(prize: Dictionary) -> float: return prize.chance)))]


## Such as "80 gold" or "Worker ticket".
static func text(prize: Dictionary) -> String:
	if prize.item == Tickets.ITEM:
		return prize.name
	return "%s %s" % [NumberText.short(prize.count), Content.item_name(prize.item).to_lower()]
