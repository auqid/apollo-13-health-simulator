extends Control
## The manual correction uses the real cabin camera. The PC+2 exercise uses the outer camera.
signal finished(score: int)
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const Pilot := preload("res://sim/flight_control.gd")
const PAD := Vector2(1520,579)
const SLIDER := Rect2(1270,522,506,114)
const TEAL := UI.TEAL
const ORANGE := UI.ORANGE
const WHITE := UI.WHITE
const DIM := UI.DIM

var sight: bool
var challenge: bool = false
var model: Pilot
var _cabin: Node3D
var _space: Node3D
var _bio: Node
var _trigger: BaseButton
var _retry: BaseButton
var _drag: bool
var _origin: Vector2
var _pointer: Vector2
var _initial_drift: float = 0.0
var _hint_left: float
var _attempt: int
var _stick := Vector2.ZERO
var _nozzle: float = 0.0
var _rumble: AudioStreamPlayer


func _ready() -> void:
	size = UI.BASE
	_cabin = get_tree().get_first_node_in_group("cabin")
	_space = get_tree().get_first_node_in_group("exterior")
	_bio = get_tree().get_first_node_in_group("bio_audio")
	if sight:
		if challenge:
			_initial_drift = randf_range(0.0,TAU)
		_cabin.begin_sighting()
	else:
		_cabin.set_presented(false)
		_space.show_exterior("orbit","moon","burn",true)
	_trigger = Action.make(self,Rect2(1258,789,526,84),"Ignition","next","primary",activate)
	_retry = Action.make(self,Rect2(1260,905,225,58),"RETRY","back","bare",retry)
	Action.make(self,Rect2(1570,50,237,60),"SKIP TASK","skip","tool",_bypass)
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = load("res://assets/audio/thrust.mp3")
	_rumble.volume_db = -80
	_rumble.bus = "Bio"
	add_child(_rumble)
	retry()


func _exit_tree() -> void:
	if not is_instance_valid(_cabin) or not _cabin.is_inside_tree():
		return
	if sight:
		_cabin.end_sighting()
	elif is_instance_valid(_space) and _space.is_inside_tree():
		_space.hide_view()
		_cabin.set_presented(true)


func _bypass() -> void:
	finished.emit(model.score if model.complete else -1)


func retry() -> void:
	_rumble.stop()
	_nozzle = 0.0
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	model = Pilot.new(sight, _initial_drift + _attempt*1.8)
	_attempt += 1
	_hint_left = 0.0
	_retry.hide()
	_trigger.set("caption","Ignition")
	_trigger.queue_redraw()
	_drag = false
	_stick = Vector2.ZERO


func activate() -> void:
	if model.complete:
		finished.emit(model.score)
	elif model.firing:
		model.cut()
		_completed()
	elif model.ignite():
		_bio.play_quindar(true)
		_rumble.volume_db = -8
		_rumble.play()
		_trigger.set("caption","Cut engine")
		_trigger.queue_redraw()
		_hint_left = 0.0
	else:
		_bio.relay(true)
		_hint_left = 1.6


func _completed() -> void:
	_bio.play_quindar(false)
	_trigger.set("caption","Continue")
	_trigger.queue_redraw()
	_retry.show()
	_drag = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_drag = false


func _gui_input(event: InputEvent) -> void:
	if get_tree().paused or model.complete:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer = event.position
		_drag = event.pressed and (sight or SLIDER.grow(32).has_point(_pointer))
		if _drag:
			_origin = PAD if _pointer.distance_to(PAD)<140.0 else _pointer
			if not sight:
				model.throttle = _lever_at(_pointer)
	if event is InputEventMouseMotion:
		_pointer = event.position
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_drag = false
		var over: bool = _pointer.distance_to(PAD)<140.0 if sight else SLIDER.grow(32).has_point(_pointer)
		mouse_default_cursor_shape = Control.CURSOR_DRAG if _drag else Control.CURSOR_POINTING_HAND if over else Control.CURSOR_ARROW


func _lever_at(point: Vector2) -> float:
	return clampf((point.x-SLIDER.position.x)/SLIDER.size.x,0,1)


func _process(delta: float) -> void:
	_hint_left -= delta
	var lever: float = -1
	_stick = Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	if _drag:
		if sight:
			_stick = ((_pointer-_origin)/86.0).limit_length(1.0)
		else:
			lever = _lever_at(_pointer)
	var was_firing: bool = model.firing
	var old_target: float = model.target()
	model.step(delta,_stick,lever)
	if was_firing and model.complete:
		_completed()
	elif old_target != model.target() and not sight:
		_bio.play_quindar(true)
	var thrust: float = (1.0 if sight else model.throttle) if model.firing else 0.0
	_nozzle = move_toward(_nozzle,thrust,delta*3.0)
	_rumble.volume_db = linear_to_db(maxf(0.0001,_nozzle*0.72))
	if sight:
		_cabin.set_attitude(model.angle)
	else:
		_space.fly_burn(clampf(model.elapsed/Pilot.DURATION,0,1),_nozzle)
	queue_redraw()


func _draw() -> void:
	var pane := Rect2(1200,150,642,850)
	draw_rect(pane,Color("#09121bf7"))
	draw_rect(pane,UI.RULE,false,2)
	var live: Color = TEAL if model.aligned() else ORANGE
	var title: String = "Manual correction" if sight else "Return burn"
	UI.words(self,Vector2(1256,211),"AQUARIUS    /    "+("ATTITUDE" if sight else "THROTTLE"),21,ORANGE,UI.BOLD,3)
	UI.words(self,Vector2(1253,280),title,54,WHITE,UI.BOLD)
	if model.complete:
		_results()
		return
	var order: String
	if sight:
		_pilot_sight(live)
		order = "Steer the white dot into the ring. Use WASD, arrow keys or drag the stick." if not model.firing else "Counter the drift with short taps. Keep Earth centered and cut at zero."
		_joystick(live)
	else:
		if not model.firing:
			order = "Drag the throttle to 40% or use ↑ and ↓. Ignite, follow the target and cut at zero."
		elif model.elapsed < 4.0:
			order = "Hold 40%%. Go to full thrust in %.1f s." % (4.0-model.elapsed)
		else:
			order = "Full thrust. Hold at 100% and cut the engine at zero."
		_lever(live)
	UI.paragraph(self,Rect2(1258,320,529,104),order,28,WHITE)
	UI.rule(self,1258,443,526)
	var status: String = "ALIGNED" if sight else "ON TARGET"
	if not model.aligned():
		status = "CORRECT DRIFT" if sight else "ADJUST POWER"
	if _hint_left > 0 and not model.aligned():
		status = "IGNITION LOCKED"
	var left: float = Pilot.DURATION-model.elapsed
	if model.firing and left<0.35:
		status = "CUT NOW"
		live = ORANGE
	UI.words(self,Vector2(1259,730),status,23,live,UI.BOLD,2)
	UI.words(self,Vector2(1500,726),"%s%05.2f s" % ["+" if left<0 else "",absf(left)],48,ORANGE if left<2 else WHITE,UI.BOLD,0,282,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(self,1258,768,526)
	draw_rect(Rect2(1258,766,526*clampf(1.0-left/Pilot.DURATION,0,1),4),ORANGE)
	UI.keycap(self,Vector2(1258,913),"SPACE",108)
	UI.words(self,Vector2(1385,932),"Ignition / cutoff",23,DIM)
	UI.words(self,Vector2(1654,932),"14 s" if sight else "Time scaled",21,DIM,UI.BODY,0,130,HORIZONTAL_ALIGNMENT_RIGHT)


func _pilot_sight(tint: Color) -> void:
	# Projection returns viewport coordinates. This canvas stays centred on wider screens.
	var center: Vector2 = _cabin.sight_target()-global_position
	var point: Vector2 = _cabin.sight_earth()-global_position
	var focal: float = get_viewport_rect().size.y*0.5/tan(deg_to_rad(_cabin.camera.fov)*0.5)
	var inner: float = focal*Pilot.SIGHT_LIMIT
	for i in 4:
		var a: float = i*PI*0.5
		var line := Vector2.RIGHT.rotated(a)
		draw_arc(center,inner,a+0.1,a+PI*0.5-0.1,24,tint,3,true)
		draw_line(center+line*(inner+9),center+line*208,Color(tint,0.75),1.8,true)
		for tick in 4:
			var mark := center+line*(92+tick*32)
			draw_line(mark-line.orthogonal()*8,mark+line.orthogonal()*8,tint,1.6,true)
	draw_circle(point,8,Color.BLACK,false,6,true)
	draw_circle(point,8,WHITE,false,3,true)
	draw_line(center-Vector2(12,0),center+Vector2(12,0),tint,2.2,true)
	draw_line(center-Vector2(0,12),center+Vector2(0,12),tint,2.2,true)


func _joystick(tint: Color) -> void:
	for r in [43,86,98]:
		draw_circle(PAD,r,UI.RULE,false,2,true)
	for i in 4:
		var p := PAD+Vector2.RIGHT.rotated(i*PI*0.5)*112
		UI.words(self,p-Vector2(12,0),["D","S","A","W"][i],19,DIM,UI.BOLD,0,24,HORIZONTAL_ALIGNMENT_CENTER)
	var handle: Vector2 = PAD + _stick.limit_length(1.0)*80
	draw_circle(handle,24,tint,true,-1,true)
	draw_circle(handle,17,UI.INK,true,-1,true)
	draw_circle(handle,10,tint,true,-1,true)
	for i in 2:
		var x: int = 1260+i*408
		UI.words(self,Vector2(x,551),"YAW" if i==0 else "PITCH",20,DIM,UI.BOLD,2)
		UI.words(self,Vector2(x,595),"%+.1f°" % rad_to_deg(model.angle[i]),34,WHITE,UI.BOLD)


func _lever(tint: Color) -> void:
	UI.words(self,Vector2(1258,498),"TARGET   %d%%" % roundi(model.target()*100),24,TEAL,UI.BOLD,2)
	UI.words(self,Vector2(1530,495),"%d%%" % roundi(model.throttle*100),42,tint,UI.BOLD,0,255,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(1270,574,506,22),UI.RULE)
	draw_rect(Rect2(1270,574,506*model.throttle,22),tint)
	for i in 21:
		var x: float = 1270+i*25.3
		draw_rect(Rect2(x,605,2,19 if i%2==0 else 9),DIM)
		if i%4==0:
			UI.words(self,Vector2(x-23,648),str(i*5),19,DIM,UI.BOLD,0,46,HORIZONTAL_ALIGNMENT_CENTER)
	var target: float = 1270+506*model.target()
	draw_colored_polygon([Vector2(target-12,543),Vector2(target+12,543),Vector2(target,562)],TEAL)
	var knob: float = 1270+506*model.throttle
	draw_rect(Rect2(knob-11,559,22,50),WHITE)
	draw_rect(Rect2(knob-3,562,6,44),UI.INK)


func _results() -> void:
	UI.words(self,Vector2(1259,384),"FLIGHT SCORE",21,DIM,UI.BOLD,3)
	UI.words(self,Vector2(1253,462),"%d / 100" % model.score,78,TEAL if model.score>=75 else ORANGE,UI.BOLD)
	UI.words(self,Vector2(1259,562),"Time on target",27,DIM)
	UI.words(self,Vector2(1520,562),"%.1f of 14 s" % model.steady,27,WHITE,UI.BOLD,0,260,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.words(self,Vector2(1259,613),"Engine cutoff",27,DIM)
	var when: String = "On time" if absf(model.cutoff_error)<0.05 else "%.1f s %s" % [absf(model.cutoff_error),"early" if model.cutoff_error<0 else "late"]
	UI.words(self,Vector2(1520,613),when,27,WHITE,UI.BOLD,0,260,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 140:
		var color: Color = UI.RULE
		if i<model.trace.size():
			color = TEAL if model.trace[i] <= 1.0 else ORANGE
		draw_rect(Rect2(1259+i*3.74,681,3.3,36),color)
	UI.words(self,Vector2(1259,739),"On target",21,TEAL)
	UI.words(self,Vector2(1409,739),"Off target",21,ORANGE)
