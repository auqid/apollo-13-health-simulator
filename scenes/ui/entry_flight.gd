extends Control
## Final station. In the campaign the original blackout and NASA recovery sequence
## take over after plasma. In practice and challenge the rendered landing plays here.
signal finished(score: int)
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const Entry := preload("res://sim/entry_control.gd")
const WHITE := UI.WHITE
const ORANGE := UI.ORANGE
const TEAL := UI.TEAL
var model: Entry
var challenge: bool
var practice: bool
var _space: Node3D
var _cabin: Node3D
var _start: BaseButton
var _retry: BaseButton
var _skip: BaseButton
var _roll: float
var _axis: float
var _landing: float = 0.0
var _shot: String = ""
var _rumble: AudioStreamPlayer
var _attempt: int


func _ready() -> void:
	size = UI.BASE
	_space = get_tree().get_first_node_in_group("exterior")
	_cabin = get_tree().get_first_node_in_group("cabin")
	_cabin.set_presented(false)
	_start = Action.make(self,Rect2(1436,889,370,84),"Begin entry","next","primary",activate)
	_retry = Action.make(self,Rect2(1160,902,235,60),"RETRY","back","bare",retry)
	_skip = Action.make(self,Rect2(1570,50,237,60),"SKIP TASK","skip","tool",_bypass)
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = load("res://assets/audio/thrust.mp3")
	_rumble.pitch_scale = 0.86
	_rumble.bus = "Bio"
	add_child(_rumble)
	retry()


func _exit_tree() -> void:
	if is_instance_valid(_space) and _space.is_inside_tree():
		_space.hide_view()
	if is_instance_valid(_cabin) and _cabin.is_inside_tree():
		_cabin.set_presented(true)


func retry() -> void:
	_landing = 0
	_roll = 0
	_rumble.stop()
	_shot = "plasma"
	model = Entry.new(randf()*TAU if challenge else _attempt*1.5)
	_attempt += 1
	_space.show_exterior("bay","earth","plasma")
	_retry.hide()
	_start.set("caption","Begin entry")
	_start.queue_redraw()
	_start.show()
	_skip.show()


func _bypass() -> void:
	finished.emit(model.score if model.complete else -1)


func activate() -> void:
	if model.complete:
		finished.emit(model.score)
	elif not model.firing:
		model.firing = true
		_start.hide()
		_rumble.volume_db = -16.0
		_rumble.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_roll = 0


func _gui_input(event: InputEvent) -> void:
	if get_tree().paused or not model.firing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_roll = signf(event.position.x-960.0) if event.pressed else 0.0
	if event is InputEventMouseMotion and _roll != 0:
		_roll = signf(event.position.x-960.0) if event.button_mask & MOUSE_BUTTON_MASK_LEFT else 0.0


func _process(delta: float) -> void:
	_axis = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if _roll != 0:
		_axis = _roll
	if not model.complete:
		model.step(delta,_axis)
		_space.fly_entry(model.progress(),model.bank,model.offset/Entry.SPAN)
		_rumble.volume_db = -16.0 + 11.0*sin(PI*model.progress())
		if model.complete:
			_skip.hide()
			_start.set("caption","Continue")
			_start.show()
			_retry.show()
	elif challenge or practice:
		_landing += delta
		var chute: bool = _landing < 6.0
		var shot: String = "parachute" if chute else "splash"
		if shot != _shot:
			_shot = shot
			_space.show_exterior("pan","earth",shot)
		_space.set_progress(_landing/6.0 if chute else (_landing-6.0)/4.0)
	if model.complete:
		_rumble.volume_db = maxf(-80.0,_rumble.volume_db - delta*42.0)
	queue_redraw()


func _draw() -> void:
	var live: Color = TEAL if absf(model.offset)<=Entry.ZONE else ORANGE
	draw_rect(Rect2(-4096,-4096,10240,4242),Color("#050b13ef"))
	UI.words(self,Vector2(110,54),"ODYSSEY    /    ENTRY GUIDANCE",21,ORANGE,UI.BOLD,3)
	UI.words(self,Vector2(109,101),"Atmospheric entry",38,WHITE,UI.BOLD)
	draw_rect(Rect2(-4096,826,10240,4400),Color("#050b13f5"))
	if model.complete:
		var result: String = "Inside the recovery zone" if absf(model.offset)<=Entry.ZONE else "Outside the recovery zone"
		UI.words(self,Vector2(111,885),result,43,live,UI.BOLD)
		UI.words(self,Vector2(112,946),"%.1f km from target     /     %.1f s on course" % [absf(model.offset),model.steady],28,WHITE)
		UI.words(self,Vector2(112,1002),"ENTRY SCORE    %d / 100" % model.score,23,TEAL,UI.BOLD,3)
		return
	if not model.firing:
		UI.words(self,Vector2(110,893),"Bank Odyssey toward the recovery zone.",41,WHITE,UI.BOLD)
		UI.words(self,Vector2(112,954),"Use A and D or hold either side of the screen. Keep the diamond inside the teal band.",27,UI.DIM)
		UI.words(self,Vector2(112,1006),"18 SECONDS    /    TIME SCALED",19,TEAL,UI.BOLD,3)
		UI.words(self,Vector2(1518,1006),"Space to begin",22,UI.DIM)
		return
	var time_left: float = Entry.DURATION-model.elapsed
	UI.words(self,Vector2(110,226),"CHUTE DEPLOY",22,WHITE,UI.BOLD,3)
	UI.words(self,Vector2(110,290),"%05.2f s" % time_left,60,ORANGE if time_left<4 else WHITE,UI.TALL)
	var v: float = 0.16 + 10.8*(1.0 - smoothstep(0.08,1.0,model.progress()))
	var h: float = 7.5 + 114.0*pow(1.0-model.progress(),1.64)
	UI.words(self,Vector2(1450,226),"SIMULATED   /   ENTRY",20,WHITE,UI.BOLD,2,360,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.words(self,Vector2(1450,277),"%.1f km     %.2f km/s" % [h,v],29,WHITE,UI.BOLD,0,360,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(0,143,1920*model.progress(),3),ORANGE)
	var advice: String = "ON COURSE" if absf(model.offset)<=Entry.ZONE else "BANK LEFT" if model.offset>0 else "BANK RIGHT"
	UI.words(self,Vector2(420,877),advice,25,live,UI.BOLD,3,1080,HORIZONTAL_ALIGNMENT_CENTER)
	var center := Vector2(960,947)
	draw_rect(Rect2(430,936,1060,22),UI.RULE)
	draw_rect(Rect2(854,936,212,22),TEAL)
	for i in range(-10,11):
		var x: float = 960+i*53
		draw_rect(Rect2(x,922,2,11 if i%2==0 else 5),UI.DIM)
	var p: Vector2 = center+Vector2(21.2*model.offset,0)
	draw_line(p, p+Vector2(model.drift*11,0),WHITE,5,true)
	draw_set_transform(p,PI/4.0)
	draw_rect(Rect2(-17,-17,34,34),UI.INK)
	draw_rect(Rect2(-14,-14,28,28),WHITE)
	draw_set_transform(Vector2.ZERO)
	UI.words(self,Vector2(420,1008),"MISS    %.1f km      /      BANK    %+.0f°" % [absf(model.offset),model.bank*65],24,WHITE,UI.BOLD,2,1080,HORIZONTAL_ALIGNMENT_CENTER)
	for side in [-1,1]:
		var x: int = 110 if side<0 else 1570
		var color: Color = ORANGE if _axis==side else WHITE
		draw_rect(Rect2(x,893,234,96),Color(color,0.11))
		draw_rect(Rect2(x,893,234,96),Color(color,0.6),false,2)
		UI.words(self,Vector2(x,940),"A   /   LEFT" if side<0 else "D   /   RIGHT",27,color,UI.BOLD,1,234,HORIZONTAL_ALIGNMENT_CENTER)
