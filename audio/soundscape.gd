extends Node
## Crossfade from the title score to the hum of Aquarius. During blackout, the heart is alone.
const Bio := preload("res://audio/bio_audio.gd")
var _theme: AudioStreamPlayer
var _cabin: AudioStreamPlayer
var _flight: AudioStreamPlayer
var _bio: Bio


func _ready() -> void:
	_bio = get_tree().get_first_node_in_group("bio_audio")
	_theme = _loop("res://assets/audio/earthrise.mp3")
	_cabin = _loop("res://assets/audio/cabin.mp3")
	_flight = _loop("res://assets/audio/flight.mp3")
	_cabin.bus = "Bio"


func _loop(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	if ResourceLoader.exists(path):
		var stream: AudioStreamMP3 = load(path).duplicate()
		stream.loop = true
		player.stream = stream
	player.volume_db = -80
	return player


func _process(delta: float) -> void:
	var stage: Node = get_tree().get_first_node_in_group("stage_card")
	var menu: bool = Director.phase in ["intro","scorecard","inspect"] and stage != null and stage.visible
	var cabin: Node3D = get_tree().get_first_node_in_group("cabin")
	var onboard: bool = cabin != null and cabin.visible and Director.phase not in ["intro","scorecard","inspect"]
	var blackout: bool = _bio.radio_blackout
	var working: bool = Director.phase == "task" and not blackout
	_fade(_theme, (0.10 if _bio.voice_playing() else 0.45) if menu and not blackout else 0.0, delta)
	_fade(_cabin, 0.30 if onboard and not blackout else 0.0, delta)
	_fade(_flight, 0.32 if working else 0.0, delta)


func _fade(player: AudioStreamPlayer, target: float, delta: float) -> void:
	if player.stream == null:
		return
	if target > 0 and not player.playing:
		player.play()
	var gain: float = move_toward(db_to_linear(player.volume_db),target,delta*0.65)
	player.volume_db = linear_to_db(maxf(gain,0.0001))
	if gain <= 0.0001 and player.playing:
		player.stop()
