extends Control
## Optional bench exercise. This scene deliberately has no access to the flight state,
## clock or poll. Build one unit here, just as Houston talked the crew through one first.
## NASA Apollo 13 voice transcript, GET 090:22–091:12, pp. 412–420.
## https://www.nasa.gov/wp-content/uploads/2026/01/as13-tec.pdf#page=419

signal finished(score: int)
var mistakes: int = 0

const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const Drawing := preload("res://scenes/ui/adapter_art.gd")
const BOARD := Rect2(100,230,1016,756)
const PHOTO := "res://assets/images/co2_adapter.jpg"
const TRAY_X := 1174.0
const TRAY_WIDTH := 646.0
const PARTS := ["LiOH canister","LM cue card","Towel or sock","Garment bag","Gray tape","Suit hose"]
## Inventory is laid out independently of the solution. Each item is used once.
var challenge: bool = false
var _tray: Array[int] = [4,2,0,5,3,1]
const TASKS := [
	["Find the filter", "Pick the square canister from Odyssey. Its lithium hydroxide absorbs carbon dioxide from cabin air."],
	["Make a bridge", "Bend a stiff card over the outlet screen. The arch keeps the plastic from collapsing against the filter."],
	["Plug the bypass", "Choose a scrap of cloth to fill the center hole. Otherwise air can pass straight through without touching the filter."],
	["Cover the arch", "Slip a plastic bag from a cooling garment over the bridge. Leave the inlet screens open to the cabin."],
	["Seal the edges", "Wrap the bag tightly around the sides. Secure it with strips between the screens so air can still get in."],
	["Connect the suit loop", "Feed the red return hose through a corner of the bag. Seal the joint so the fan draws air through the filter."],
]
const HINTS := [
	"Find the square metal cartridge marked LiOH.",
	"The lunar module’s cardboard checklist will hold its shape.",
	"Houston suggested a sock. Swigert chose a piece of towel.",
	"Look for the transparent bag that held a cooling garment.",
	"Use the roll of gray tape to make the seal.",
	"Look for the flexible hose with the red coupling.",
]
const DRAG_MIN := 10.0
var _step: int = 0
var _hover: int = -1
var _picked: int = -1
var _pickup: Vector2
var _cursor: Vector2
var _message: String
var _error: bool = false
var _diagram := Drawing.new()
var _undo_button: BaseButton
var _done_button: BaseButton
var _photo: Texture2D
var _drag_icon: Control


func _ready() -> void:
	if challenge:
		_tray.shuffle()
	size = UI.BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_photo = load(PHOTO) if ResourceLoader.exists(PHOTO) else null
	_diagram.position = BOARD.get_center()
	add_child(_diagram)
	Action.make(self,Rect2(1580,58,240,64),"Skip task","back","tool",_exit)
	_undo_button = Action.make(self,Rect2(1684,489,136,45),"Undo","back","bare",_undo)
	_undo_button.visible = false
	_done_button = Action.make(self,Rect2(TRAY_X,896,TRAY_WIDTH,90),"Continue","next","primary",_exit)
	_done_button.visible = false
	_drag_icon = Control.new()
	_drag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_icon.draw.connect(_draw_drag)
	add_child(_drag_icon)
	mouse_exited.connect(_mouse_left)


func _exit() -> void:
	finished.emit(maxi(0,100-10*mistakes) if _step==PARTS.size() else -1)


func _undo() -> void:
	if _step > 0:
		_advance(_step-1)


func _advance(target: int) -> void:
	_step = target
	_undo_button.visible = _step > 0 and _step < PARTS.size()
	_done_button.visible = _step == PARTS.size()
	_picked = -1
	_hover = -1
	_message = ""
	_error = false
	_diagram.assemble(_step)
	_drag_icon.queue_redraw()
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	queue_redraw()


func _select(item: int) -> void:
	if item < _step:
		return
	var bio: Node = get_tree().get_first_node_in_group("bio_audio")
	if bio != null:
		bio.relay(item!=_step,0.8+0.075*item)
	if item == _step:
		_advance(_step + 1)
		if _step < PARTS.size():
			_message = ["Filter in place.", "Arch secured.", "Bypass plugged.", "Cover fitted.", "Edges sealed."][item]
	else:
		mistakes += 1
		_error = true
		_message = HINTS[_step]
	queue_redraw()


func _input(event: InputEvent) -> void:
	if get_tree().paused or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_BACKSPACE:
			_undo()
		KEY_ENTER, KEY_KP_ENTER:
			if _step == PARTS.size():
				get_viewport().set_input_as_handled()
				_exit()
				return
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			if _step < PARTS.size() and _picked < 0:
				_select(_tray[event.keycode-KEY_1])
		_:
			return
	get_viewport().set_input_as_handled()


func _tile(i: int) -> Rect2:
	return Rect2(TRAY_X + (i%3)*220,551 + floorf(i/3.0)*169,206,155)


func _item_at(point: Vector2) -> int:
	for i in _tray.size():
		if _tray[i] >= _step and _tile(i).has_point(point):
			return _tray[i]
	return -1


func _mouse_left() -> void:
	_hover = -1
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_picked = -1
		if is_instance_valid(_drag_icon):
			_drag_icon.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if get_tree().paused or _step == PARTS.size():
		return
	if event is InputEventMouseMotion:
		_cursor = event.position
		_hover = _item_at(_cursor)
		if _picked >= 0:
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			_drag_icon.queue_redraw()
		else:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 else Control.CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_cursor = event.position
		if event.pressed:
			_picked = _item_at(_cursor)
			_pickup = _cursor
		elif _picked >= 0:
			var released: int = _picked
			_picked = -1
			if _item_at(_cursor) == released or BOARD.has_point(_cursor):
				_select(released)
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		_drag_icon.queue_redraw()
		queue_redraw()


func _draw() -> void:
	# Cover the margins too, including wide and 4:3 windows.
	draw_rect(Rect2(-4096,-4096,10240,10240),Color("#080e16"))
	draw_rect(Rect2(100,67,54,3),UI.ORANGE)
	UI.words(self,Vector2(178,67),"AQUARIUS    /    CREW EXERCISE",21,UI.ORANGE,UI.BOLD,4)
	UI.words(self,Vector2(98,133),"Build the mailbox",76,UI.WHITE,UI.TALL)
	UI.words(self,Vector2(100,195),"Fit Odyssey’s square CO2 filter to a round suit hose.",30,UI.DIM,UI.BODY)
	_blueprint()
	if _step == PARTS.size():
		_complete()
		return
	UI.words(self,Vector2(TRAY_X,256),"STEP   %02d   /   06" % (_step+1),22,UI.TEAL,UI.BOLD,3)
	for i in PARTS.size():
		var color: Color = UI.TEAL if i < _step else UI.ORANGE if i == _step else UI.RULE
		draw_rect(Rect2(1490+i*56,253,49,5),color)
	UI.words(self,Vector2(TRAY_X,326),TASKS[_step][0],52,UI.WHITE,UI.TALL)
	UI.paragraph(self,Rect2(TRAY_X,360,TRAY_WIDTH,109),TASKS[_step][1],28,UI.DIM,UI.BODY)
	UI.rule(self,TRAY_X,478,TRAY_WIDTH)
	UI.words(self,Vector2(TRAY_X,512),"PARTS TRAY",20,UI.DIM,UI.BOLD,3)
	for i in _tray.size():
		_draw_item(i)
	if not _message.is_empty():
		var feedback: Color = UI.ORANGE if _error else UI.TEAL
		if not _error:
			UI.symbol(self,"check",Vector2(TRAY_X + 13,911),feedback)
		UI.paragraph(self,Rect2(TRAY_X + (0 if _error else 38),876,TRAY_WIDTH,70),_message,23,feedback,UI.MEDIUM)
	UI.words(self,Vector2(TRAY_X,966),"Click a part, press its number or drag it onto the drawing.",23,UI.DIM,UI.MEDIUM)


func _blueprint() -> void:
	draw_rect(BOARD,Color("#0c2030"))
	for axis in 2:
		var direction: Vector2 = Vector2.RIGHT if axis == 0 else Vector2.DOWN
		var normal: Vector2 = Vector2.DOWN if axis == 0 else Vector2.RIGHT
		var span: float = BOARD.size[axis]
		var length: float = BOARD.size[1-axis]
		for i in range(1,ceili(span / 40.0)):
			var start: Vector2 = BOARD.position + direction * i * 40.0
			draw_line(start,start+normal*length,Color(Drawing.CYAN,0.12 if i%5 == 0 else 0.05),1)
			draw_line(start,start+normal*(12 if i%5 == 0 else 5),Color(Drawing.CYAN,0.4),1.4)
	var hot: bool = _picked >= 0 and BOARD.has_point(_cursor)
	draw_rect(BOARD,UI.ORANGE if hot else Color(Drawing.CYAN,0.28),false,2)
	UI.words(self,Vector2(137,272),"FIG. 01     /     SCRUBBER ASSEMBLY",19,Drawing.CYAN,UI.BOLD,3)
	var status: String = "AIR FLOW" if _step == 6 else "DROP HERE" if hot else "PRACTICE"
	UI.words(self,Vector2(817,272),status,19,UI.TEAL if _step==6 else UI.ORANGE,UI.BOLD,3,260,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(self,136,922,942,Color(Drawing.CYAN,0.34))
	UI.words(self,Vector2(136,953),"Assembly score    %d / 100     ·     Each wrong part costs 10 points." % maxi(0,100-10*mistakes),22,UI.DIM,UI.MEDIUM)


func _draw_item(index: int) -> void:
	var part: int = _tray[index]
	var rect: Rect2 = _tile(index)
	var active: bool = _picked == part or _hover == part
	var installed: bool = part < _step
	var tint: Color = UI.TEAL if installed else UI.ORANGE if active else UI.DIM
	draw_rect(rect,Color(tint,0.12 if active else 0.045))
	draw_rect(rect,tint if active else UI.RULE,false,2.0 if active else 1.4)
	if installed:
		UI.symbol(self,"check",rect.get_center()-Vector2(0,16),UI.TEAL,1.6)
	else:
		UI.words(self,rect.position + Vector2(15,23),str(index+1),20,tint,UI.BOLD)
		Drawing.thumbnail(self,part,rect.get_center() - Vector2(0,18),1.06 if active else 1.0)
	UI.words(self,rect.position+Vector2(0,125),PARTS[part],24,tint if active or installed else UI.WHITE,
		UI.MEDIUM,0,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)


func _draw_drag() -> void:
	if _picked < 0 or _cursor.distance_to(_pickup) < DRAG_MIN:
		return
	_drag_icon.draw_circle(_cursor,83,Color(UI.INK,0.95),true,-1,true)
	_drag_icon.draw_circle(_cursor,83,UI.ORANGE,false,2,true)
	Drawing.thumbnail(_drag_icon,_picked,_cursor,1.14)


func _complete() -> void:
	UI.symbol(self,"check",Vector2(TRAY_X+14,254),UI.TEAL,1.2)
	UI.words(self,Vector2(TRAY_X+52,254),"ASSEMBLY COMPLETE",22,UI.TEAL,UI.BOLD,3)
	UI.words(self,Vector2(TRAY_X,321),"The air can flow",52,UI.WHITE,UI.TALL)
	UI.paragraph(self,Rect2(TRAY_X,356,TRAY_WIDTH,126),
		"The suit fan draws cabin air through the filter. Houston asked the crew to build a second adapter for the other return hose.",27,UI.DIM,UI.BODY)
	if _photo != null:
		var crop := Rect2(0,475,_photo.get_width(),1180)
		draw_texture_rect_region(_photo,Rect2(TRAY_X,502,TRAY_WIDTH,320),crop)
		UI.words(self,Vector2(TRAY_X,850),"The mailbox aboard Aquarius    /    NASA AS13-62-8929",21,UI.DIM,UI.MEDIUM)
