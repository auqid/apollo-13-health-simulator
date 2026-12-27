extends Node
## Root scene: the 3D cabin with the effects that drive it, then the HUD, notices and the debug
## panel on top.

const UiStyle := preload("res://scenes/ui/ui_style.gd")
const CabinScene := preload("res://scenes/cabin/cabin.tscn")
const Cabin := preload("res://scenes/cabin/cabin.gd")
const Effects := preload("res://fx/effects.gd")
const BioAudio := preload("res://audio/bio_audio.gd")
const Hud := preload("res://scenes/ui/hud.gd")
const Notice := preload("res://scenes/ui/notice.gd")
const DebugPanel := preload("res://scenes/ui/debug_panel.gd")
const StageCard := preload("res://scenes/ui/stage_card.gd")
const CutsceneView := preload("res://scenes/ui/cutscene_view.gd")
const Exterior := preload("res://scenes/space/exterior.gd")


var _closing: bool


func _ready() -> void:
	get_tree().auto_accept_quit = false
	RenderingServer.set_default_clear_color(UiStyle.BACKDROP)
	var cabin: Cabin = CabinScene.instantiate()
	add_child(cabin)
	add_child(Exterior.new())
	var effects := Effects.new()
	effects.cabin = cabin
	add_child(effects)
	add_child(BioAudio.new())
	add_child(preload("res://audio/soundscape.gd").new())
	add_child(Hud.new())
	add_child(Notice.new())
	add_child(CutsceneView.new())
	add_child(StageCard.new())
	add_child(preload("res://scenes/ui/transport.gd").new())
	add_child(DebugPanel.new())


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or _closing or not is_inside_tree():
		return
	_closing = true
	get_tree().paused = true
	get_viewport().gui_disable_input = true
	# Release streaming voices before the audio server is torn down.
	for player: AudioStreamPlayer in find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	await get_tree().create_timer(0.18,true).timeout
	get_tree().quit()
