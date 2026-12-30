extends Node
## Plays short sounds from anywhere (an autoload). Each has a few versions and a slightly different pitch,
## so the same sound never gets boring.

const FOLDER := "res://assets/sounds/"
const VERSIONS := 3
const PLAYERS := 12
const PITCH := 0.08

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for number: int in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## loud: 0 to 1. pitch: 1 is as it was made, 0 is a little different each time.
func play(sound: String, loud := 1.0, pitch := 0.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = load("%s%s_%d.wav" % [FOLDER, sound, randi_range(1, VERSIONS)])
	player.pitch_scale = pitch if pitch > 0.0 else randf_range(1.0 - PITCH, 1.0 + PITCH)
	player.volume_linear = loud
	player.play()
