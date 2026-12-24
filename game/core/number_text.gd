class_name NumberText
extends RefCounted
## Writes numbers short, so they fit: 950, 12.3K, 4.56M. Always rounded down, so you never seem to have
## more than you do.

const ENDINGS: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]


static func short(number: int) -> String:
	if number < 0:
		return "-" + short(-number)
	var size := 1
	var step := 0
	while number / size >= 1000 and step < ENDINGS.size() - 1:
		size *= 1000
		step += 1
	if step == 0:
		return str(number)
	var whole := number / size
	var decimals := 2 if whole < 10 else 1 if whole < 100 else 0
	var text := str(whole)
	if decimals > 0:
		var part := number % size / (size / 1000)  # thousandths
		text += "." + ("%03d" % part).left(decimals)
	return text + ENDINGS[step]


## A length of time: 45s, 12m, 7h 30m, 8h.
static func time(seconds: float) -> String:
	var whole := int(seconds)
	if whole < 60:
		return "%ds" % whole
	if whole < 3600:
		return "%dm" % (whole / 60)
	if whole % 3600 < 60:
		return "%dh" % (whole / 3600)
	return "%dh %dm" % [whole / 3600, whole % 3600 / 60]


## A short time like on a stopwatch: 1:24.
static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
