class_name PixelSize
extends RefCounted
## The one pixel size of the game: how many real screen pixels one art pixel covers, on every phone.
## The mine is 6 blocks of 32 pixels wide, as in the old game, with rock walls in what is left over.

const BLOCK := 32
const BLOCKS_ACROSS := 6
const MINE_WIDTH := BLOCK * BLOCKS_ACROSS
## On screens wider than a phone the height decides, so the game never gets too big for the screen.
const WIDEST_SHAPE := 0.6


## Always a whole number, so every art pixel is a sharp square of the same size.
static func on(screen: Vector2i) -> int:
	return maxi(1, floori(minf(screen.x, screen.y * WIDEST_SHAPE) / MINE_WIDTH))
