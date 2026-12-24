class_name MineMoves
extends RefCounted
## Turns a way through cells into natural moves: one leap up, hops sideways, and real falls.

enum Kind { LEAP, REACH, HOP, FALL, DASH }

const BLOCK := PixelSize.BLOCK
## Seconds for a leap over a full column of 5 blocks. Lower ones are quicker.
const LEAP := 0.25
const LEAP_ROWS := 5.0
const HOP := 0.07  # seconds per block sideways
const HOP_HEIGHT := 6.0
const GRAVITY := 1500.0  # art pixels per second, per second
## You bend your knees for this share of a leap.
const CROUCH := 0.16
## How far a leap goes over the edge you land on.
const OVER := 9.0
const HIGHEST_AT := 0.75  # share of the time


## Splits the way into moves: {kind, to: the cell, rows}. has_floor tells if you can stand in a cell.
static func plan(from: Vector2i, way: Array[Vector2i], has_floor: Callable) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	var at := from
	var next := 0
	while next < way.size():
		var start := at
		var step := way[next] - at
		while next < way.size() and way[next] - at == step and step.x == 0:
			at = way[next]
			next += 1
		if step == Vector2i.DOWN:
			moves.append({"kind": Kind.FALL, "to": at, "rows": at.y - start.y})
			continue
		# Sideways, on until there is ground again. After going up it is all one leap.
		while next < way.size() and way[next].y == at.y and (at.x == start.x or not has_floor.call(at)):
			at = way[next]
			next += 1
		var kind := Kind.HOP
		if step == Vector2i.UP:
			kind = Kind.LEAP if has_floor.call(at) else Kind.REACH
		moves.append({"kind": kind, "to": at, "rows": start.y - at.y})
	return moves


static func seconds(move: Dictionary, from: Vector2, to: Vector2) -> float:
	match move.kind:
		Kind.LEAP, Kind.REACH:
			return LEAP * sqrt(maxf(1.0, move.rows) / LEAP_ROWS)
		Kind.FALL:
			return sqrt(2.0 * maxf(1.0, to.y - from.y) / GRAVITY)
	return HOP * maxf(1.0, absf(to.x - from.x) / BLOCK)


## Where your feet are at this share of the move. over: how far a leap goes over the edge you land on.
static func feet(kind: Kind, from: Vector2, to: Vector2, share: float, over := OVER) -> Vector2:
	match kind:
		Kind.DASH:
			return from.lerp(to, share)
		Kind.FALL:
			return Vector2(lerpf(from.x, to.x, share), lerpf(from.y, to.y, share * share))
		Kind.HOP:
			return from.lerp(to, share) - Vector2(0.0, sin(share * PI) * HOP_HEIGHT)
	var flown := maxf(0.0, (share - CROUCH) / (1.0 - CROUCH))
	if kind == Kind.REACH:
		# The highest point is where you hit the block.
		return Vector2(lerpf(from.x, to.x, smoothstep(0.5, 1.0, flown)), lerpf(to.y, from.y, pow(1.0 - flown, 2.0)))
	var top := to.y - over
	var y := lerpf(top, from.y, pow(1.0 - flown / HIGHEST_AT, 2.0))
	if flown > HIGHEST_AT:
		y = lerpf(top, to.y, pow((flown - HIGHEST_AT) / (1.0 - HIGHEST_AT), 2.0))
	return Vector2(lerpf(from.x, to.x, smoothstep(0.5, 1.0, flown)), y)


## How much lower and wider you are at this share, in art pixels. Below 0 is stretched.
static func squash(kind: Kind, share: float) -> float:
	if kind == Kind.LEAP or kind == Kind.REACH:
		if share < CROUCH:
			return 4.0 * sin(share / CROUCH * PI / 2.0)
		return -3.0 * (1.0 - share) / (1.0 - CROUCH)
	return -2.0 * share if kind == Kind.FALL else 0.0
