extends CanvasLayer
## Mouse controls share their commands with the presenter shortcuts. Keep the flight
## clock frozen during map inspection and leave the radio cue at the pause point.
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const Style := preload("res://scenes/ui/ui_style.gd")
var _coast: Control
var _film: Control
var _paused: Control
var _map: Control
var _bar: Control
var _ack: BaseButton
var _since_motion: float = 0.0
var _last_phase: String = ""
var _last_map: bool
var _ready_to_restart: float
var _menu: BaseButton
var _bio: Node


func _ready() -> void:
	layer = Style.LAYER_CARD+2
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bio = get_tree().get_first_node_in_group("bio_audio")
	_film = _place(Control.PRESET_CENTER_TOP,Vector2(-157,32),Vector2(314,64))
	Action.make(_film, Rect2(0,0,150,64),"PAUSE","pause","bare",Director.toggle_pause)
	Action.make(_film, Rect2(169,0,145,64),"SKIP","skip","bare",Director.skip)
	_bar = _place(Control.PRESET_TOP_WIDE,Vector2(0,125),Vector2(0,3))
	_bar.draw.connect(_progress)
	_coast = _place(Control.PRESET_BOTTOM_LEFT,Vector2(40,-100),Vector2(333,60))
	var pause := Action.make(_coast,Rect2(0,0,60,60),"","pause","tool",Director.toggle_pause)
	pause.tooltip_text = "Pause mission  [P]"
	var camera := Action.make(_coast,Rect2(68,0,60,60),"","camera","tool",Director.cycle_camera)
	camera.tooltip_text = "Change camera  [C]   ·   Drag to look around"
	var map := Action.make(_coast,Rect2(136,0,60,60),"","map","tool",Director.toggle_flight_map)
	map.tooltip_text = "View flight map  [Tab]"
	var advance := Action.make(_coast, Rect2(204,0,60,60),"","skip","tool",Director.skip_coast)
	advance.tooltip_text = "Fly to the next task or scene"
	_ack = Action.make(_coast,Rect2(0,-70,264,56),"SILENCE ALARM","mute","tool",Director._silence_alarm)
	_ack.modulate = Style.CAUTION_AMBER
	_paused = _place(Control.PRESET_CENTER_TOP,Vector2(-475,90),Vector2(790,76))
	_paused.draw.connect(_pause_fill)
	Action.make(_paused, Rect2(11,6,178,64),"RESUME","play","bare",Director.toggle_pause)
	Action.make(_paused, Rect2(194,6,152,64),"AUDIO","sound","bare",Director._toggle_mute)
	Action.make(_paused, Rect2(346,6,208,64),"FULLSCREEN","fullscreen","bare",Director._toggle_fullscreen)
	_menu = Action.make(_paused, Rect2(561,6,218,64),"MAIN MENU","back","bare",_return)
	_map = _place(Control.PRESET_CENTER_BOTTOM,Vector2(-855,-180),Vector2(1710,134))
	_map.draw.connect(_details)
	Action.make(_map,Rect2(1328,30,345,76),"Back to cabin","next","outline",Director.toggle_flight_map)
	_process(0)


func _place(anchor: Control.LayoutPreset, at: Vector2, extent: Vector2) -> Control:
	var part := Control.new()
	part.set_anchors_and_offsets_preset(anchor)
	part.offset_left = at.x
	part.offset_top = at.y
	part.offset_right = at.x+extent.x
	part.offset_bottom = at.y+extent.y
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(part)
	return part


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_since_motion = 0.0


func _return() -> void:
	if _ready_to_restart > 0:
		Director.restart_now()
	else:
		_ready_to_restart = 4.0
		_menu.set("caption","CONFIRM")
		_menu.queue_redraw()


func _process(delta: float) -> void:
	var paused: bool = get_tree().paused
	_paused.visible = paused and not Director.flight_map
	if _ready_to_restart > 0:
		_ready_to_restart -= delta
		if not paused or _ready_to_restart <= 0.0:
			_ready_to_restart = 0.0
			_menu.set("caption","MAIN MENU")
			_menu.queue_redraw()
	_map.visible = Director.flight_map
	if _map.visible and not _last_map:
		_map.queue_redraw()
	_last_map = _map.visible
	var film: bool = Director.phase in ["cutscene","reentry"] or (Director.phase == "timeskip" and Director._map_left_s>0.0)
	if Director.phase != _last_phase:
		_since_motion = 0
		_last_phase = Director.phase
	_since_motion += delta
	var active: bool = not paused and Director._autoplay.is_empty() and not Director.debug_visible and Director._space_preview.is_empty()
	_coast.visible = active and not film and Director.phase == "timeskip" and Director.hud_visible
	_ack.visible = _coast.visible and _bio != null and _bio._alarm_playing
	_film.visible = active and film
	_film.modulate.a = clampf((3.5-_since_motion)*2.0,0.0,0.96)
	_film.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if _film.modulate.a<0.1 else Control.MOUSE_BEHAVIOR_INHERITED
	_bar.visible = film and Director.phase == "cutscene"
	if _bar.visible:
		_bar.queue_redraw()


func _progress() -> void:
	var count: int = Director._shots.size()
	if count <= 0:
		return
	var w: float = _bar.size.x/count
	var pos: float = Director._shot_index + clampf(Director._shot_elapsed_s/maxf(0.1,Director._shot_span_s),0.0,1.0)
	for i in count:
		_bar.draw_rect(Rect2(i*w,0,w-6,3),UI.RULE)
		_bar.draw_rect(Rect2(i*w,0,(w-6)*clampf(pos-i,0.0,1.0),3),UI.ORANGE)


func _pause_fill() -> void:
	_paused.draw_rect(Rect2(Vector2.ZERO,_paused.size),Color("#0c141efc"))
	_paused.draw_rect(Rect2(Vector2.ZERO,_paused.size),UI.RULE,false,2)


func _details() -> void:
	var now: float = Game.state.time.current_get
	_map.draw_rect(Rect2(Vector2.ZERO,_map.size),Color("#0a141df4"))
	_map.draw_rect(Rect2(Vector2.ZERO,_map.size),UI.RULE,false,2)
	var values := ["GET  "+Style.format_get(now),Style.format_hours(Director._clock_target-now),Style.format_hours(Game.state.time.splashdown_get-now)]
	for i in 3:
		var x: float = 40+i*420
		UI.words(_map,Vector2(x,38),["MISSION CLOCK","NEXT DECISION","SPLASHDOWN"][i],20,UI.TEAL,UI.BOLD,3)
		UI.words(_map,Vector2(x,85),values[i],32,UI.WHITE,UI.BOLD)
