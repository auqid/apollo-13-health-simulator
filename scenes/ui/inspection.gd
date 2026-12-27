extends Control
## Free orbital camera for the same model used in flight. Presets ease between
## viewing axes, rather than teleporting the viewer through the vehicle.
signal finished
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const STOPS := [
	["Docked stack","Aquarius and Odyssey are joined nose to nose by the transfer tunnel.",2.8,46.0,0.24,0.18],
	["Aquarius","The lander became a lifeboat. Its engine powered the return burn.",8.25,30.0,0.34,0.0],
	["Odyssey","The command module carried all three crew members through reentry.",3.66,19.0,-0.21,0.22],
	["Sector 4","The explosion tore away the service module panel over the oxygen tanks.",-0.40,20.0,0.03,0.03],
]
var _space: Node3D
var _part: int = 0
var _intact: bool
var _drag: bool
var _idle: float
var _angles := Vector2(0.55,0.30)
var _aim: Vector2
var _lens: float = 46
var _zoom: float
var _center: float = 2.65
var _compare: BaseButton


func _ready() -> void:
	size = UI.BASE
	_space = get_tree().get_first_node_in_group("exterior")
	_space.show_exterior("orbit","moon")
	Action.make(self,Rect2(104,57,187,62),"BACK","back","tool",finish)
	_compare = Action.make(self,Rect2(1462,57,348,62),"REPLACE PANEL","controls","tool",toggle_panel)
	Action.make(self,Rect2(109,905,74,74),"","back","tool",step.bind(-1))
	Action.make(self,Rect2(1740,905,74,74),"","next","tool",step.bind(1))
	focus(0)
	_process(0)


func finish() -> void:
	finished.emit()


func toggle_panel() -> void:
	_intact = not _intact
	_compare.set("caption","REMOVE PANEL" if _intact else "REPLACE PANEL")
	_compare.queue_redraw()
	if _part != 0 and _part != 3:
		focus(3)


func focus(which: int) -> void:
	_part = which
	var row: Array = STOPS[_part]
	_zoom = row[3]
	_aim = Vector2(row[4],row[5])
	_idle = 2.5
	_drag = false
	queue_redraw()


func step(direction: int) -> void:
	focus(posmod(_part+direction,STOPS.size()))


func _process(delta: float) -> void:
	var blend: float = 1.0-exp(-delta*6.0)
	_idle -= delta
	if not _drag and _idle < 0.0:
		_aim.x += delta*0.042
	_angles.x = lerp_angle(_angles.x,_aim.x,blend)
	_angles.y = lerpf(_angles.y,_aim.y,blend)
	_lens = lerpf(_lens,_zoom,blend)
	_center = lerpf(_center,STOPS[_part][2],blend)
	_space.survey(_angles,_center,_lens,_intact)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
			if event.double_click:
				focus(_part)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom = clampf(_zoom*(0.91 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),9.0,64.0)
			_idle = 12.0
	elif event is InputEventMagnifyGesture:
		_zoom = clampf(_zoom/maxf(event.factor,0.01),9.0,64.0)
	elif event is InputEventMouseMotion and _drag:
		_aim.x += event.relative.x*0.004
		_aim.y = clampf(_aim.y+event.relative.y*0.004,-1.45,1.45)
		_idle = 12.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_drag = false


func _draw() -> void:
	draw_rect(Rect2(-4000,-4000,10000,4170),Color("#070d16"))
	UI.words(self,Vector2(352,86),"SPACECRAFT    /    APOLLO 13",23,UI.ORANGE,UI.BOLD,3)
	UI.words(self,Vector2(812,86),"Drag to orbit     ·     Scroll to zoom     ·     Double-click to reset",22,UI.DIM,UI.BODY)
	draw_rect(Rect2(-4000,849,10000,4000),Color("#070d16"))
	UI.rule(self,104,849,1708)
	UI.words(self,Vector2(233,920),"0%d   /   04" % (_part+1),22,UI.TEAL,UI.BOLD,3)
	UI.words(self,Vector2(230,978),STOPS[_part][0],46,UI.WHITE,UI.BOLD)
	UI.paragraph(self,Rect2(745,897,937,105),STOPS[_part][1],29,UI.WHITE,UI.BODY)
