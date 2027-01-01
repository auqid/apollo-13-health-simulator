extends Control
## A simplified, self-contained two-battery load-balancing exercise. The currents
## are puzzle values, independent of the flight model and the historical log.
signal finished(score: int)

const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const BoardArt := preload("res://scenes/ui/bus_board_instruments.gd")
const SOURCE_X := 1218.0
const THROW := 96.0
const MID_Y := 593.0
const A := -1
const OFF := 0
const B := 1
const TRIP_COST := 10
const LEFT := 510.0
const RIGHT := 1410.0
const PANEL := Rect2(LEFT, 243, RIGHT - LEFT, 650)
# Each row holds the label, current in amps, whether it is essential and the initial source.
const AQUARIUS := [
	["Suit fan",      6, true,  OFF],
	["Landing radar", 3, false, A],
	["Coolant pump",  4, true,  OFF],
	["S-band radio",  3, true,  OFF],
	["Floodlights",   3, false, B],
	["Guidance",      2, true,  OFF],
]
const ODYSSEY := [
	["Flight computer", 6, true,  A],
	["Cabin lights",    2, false, A],
	["Entry display",   3, true,  OFF],
	["Gyroscopes",      7, true,  OFF],
	["Radio",           3, true,  B],
	["Docking aids",    4, false, B],
	["Parachutes",      2, true,  OFF],
	["Attitude jets",   4, true,  OFF],
]

var final_start: bool = false
var challenge: bool = false
var _rows: Array
var _capacity: Array[int] = [8, 7]
var _current: Array[int] = [0, 0]
var _heat: Array[float] = [0.0, 0.0]
var _needles: Array[float] = [0.0, 0.0]
var _sources: Array[int] = []
var _levers: Array[float] = []
var _trip_delay: float
var _stride: float
var _online: int = 0
var _essential: int = 0
var _trips: int = 0
var _solved: bool = false
var _done: bool = false
var _hover: int = -1
var _hot_source: int = OFF
var _dragging: int = -1
var _drag_start: Vector2
var _elapsed: float = 0.0
var _notice: String = ""
var _notice_time: float = 0.0
var _confirm: BaseButton
var _click: AudioStreamPlayer
var _breaker: AudioStreamPlayer


func _ready() -> void:
	size = UI.BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rows = ODYSSEY if final_start else AQUARIUS
	if final_start:
		_capacity = [14, 11]
	if challenge:
		# Every limit is the sum of a possible group of required circuits.
		# Total capacity leaves no room for optional loads.
		var limits: Array = [10,11,12,13,14,15] if final_start else [6,7,8,9]
		_capacity[0] = limits.pick_random()
		_capacity[1] = (25 if final_start else 15) - _capacity[0]
		_rows = _rows.duplicate()
		_rows.shuffle()
	_stride = 72.0 if final_start else 96.0
	_trip_delay = 2.5 if final_start else 4.0
	for item: Array in _rows:
		if item[2]:
			_essential += 1
	_click = _sound(false)
	_breaker = _sound(true)
	var reset := Action.make(self, Rect2(1473, 56, 151, 64), "Reset", "back", "tool", _reset)
	reset.tooltip_text = "Reset switches  [Backspace]"
	Action.make(self, Rect2(1643, 56, 177, 64), "Skip", "skip", "tool", _skip)
	_confirm = Action.make(self, Rect2(1448, 929, 372, 84), "Confirm power", "next", "primary", _submit)
	_confirm.tooltip_text = "Confirm power  [Enter]"
	_reset()


func _reset() -> void:
	if _done:
		return
	_dragging = -1
	_notice_time = 0
	_sources.clear()
	_levers.clear()
	for row: Array in _rows:
		_sources.append(row[3])
		_levers.append(float(row[3]))
	_heat.fill(0.0)
	_measure()
	queue_redraw()


func _skip() -> void:
	_finish(-1)


func _submit() -> void:
	if _solved:
		_finish(_score())


func _finish(value: int) -> void:
	if _done or get_tree().paused:
		return
	_done = true
	_dragging = -1
	finished.emit(value)


func _score() -> int:
	return maxi(0, 100 - _trips * TRIP_COST)


func _measure() -> void:
	_current.fill(0)
	_online = 0
	for i in _sources.size():
		var source: int = _sources[i]
		if source == OFF:
			continue
		_current[0 if source == A else 1] += int(_rows[i][1])
		if _rows[i][2]:
			_online += 1
	_solved = _online == _essential
	for bus in 2:
		if _current[bus] > _capacity[bus]:
			_solved = false
		else:
			_heat[bus] = 0.0
	_confirm.visible = _solved


func _route(index: int, value: int) -> void:
	if _sources[index] == value:
		return
	_sources[index] = value
	_notice_time = 0
	_measure()
	_click.pitch_scale = 0.84 if value == OFF else 1.0 if value == A else 1.12
	_click.play()
	queue_redraw()


func _cycle(index: int) -> void:
	# Number keys and clicks on the circuit name cycle OFF -> A -> B -> OFF.
	_route(index, A if _sources[index] == OFF else B if _sources[index] == A else OFF)


func _trip(bus: int) -> void:
	var source: int = A if bus == 0 else B
	for i in _sources.size():
		if _sources[i] == source:
			_sources[i] = OFF
	_trips += 1
	_measure()
	_breaker.play()
	_notice = "Battery %s tripped. Reconnect its circuits." % ("A" if bus == 0 else "B")
	_notice_time = 4.5


func _process(delta: float) -> void:
	if _done or not is_visible_in_tree():
		return
	_elapsed += delta
	_notice_time -= delta
	for bus in 2:
		if _current[bus] > _capacity[bus]:
			_heat[bus] += delta / _trip_delay
			if _heat[bus] >= 1.0:
				_trip(bus)
		var fraction: float = float(_current[bus]) / _capacity[bus]
		_needles[bus] = lerpf(_needles[bus], minf(fraction, 1.25), 1.0 - exp(-delta * 12.0))
	for i in _levers.size():
		if i != _dragging:
			_levers[i] = move_toward(_levers[i], float(_sources[i]), delta * 10.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _done or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_submit()
		return
	if key == KEY_BACKSPACE:
		_reset()
	elif key >= KEY_1 and key < KEY_1 + _sources.size():
		_dragging = -1
		_cycle(key - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()


func _row_y(i: int) -> float:
	return MID_Y + _stride * (i - (_rows.size() - 1) * 0.5)


func _row_at(pos: Vector2) -> int:
	if pos.x < LEFT or pos.x > RIGHT:
		return -1
	for i in _rows.size():
		if absf(pos.y - _row_y(i)) < _stride * 0.5:
			return i
	return -1


func _source_at(x: float) -> int:
	return clampi(roundi((x - SOURCE_X) / THROW), A, B)


func _gui_input(event: InputEvent) -> void:
	if _done or get_tree().paused:
		return
	if event is InputEventMouseMotion:
		_hover = _row_at(event.position)
		_hot_source = _source_at(event.position.x) if event.position.x > SOURCE_X - THROW * 1.55 else 2
		if _dragging != -1 and _drag_start.x > SOURCE_X - THROW * 1.55:
			_levers[_dragging] = clampf((event.position.x - SOURCE_X) / THROW, A, B)
			mouse_default_cursor_shape = Control.CURSOR_DRAG
		else:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hover = _row_at(event.position)
		if event.pressed:
			_dragging = _hover
			_drag_start = event.position
		elif _dragging >= 0:
			var i := _dragging
			_dragging = -1
			if _hover == i:
				if _drag_start.x <= SOURCE_X - THROW * 1.55:
					_cycle(i)
				else:
					_route(i, _source_at(event.position.x))
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragging = -1
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1


func _draw() -> void:
	draw_rect(Rect2(-4096, -4096, 10240, 10240), Color("#080e16"))
	var module: String = "ODYSSEY" if final_start else "AQUARIUS"
	draw_rect(Rect2(100, 60, 54, 3), UI.ORANGE)
	UI.words(self, Vector2(178, 60), module + "    /    ELECTRICAL POWER", 21, UI.ORANGE, UI.BOLD, 4)
	UI.words(self, Vector2(98, 128), "Restart Odyssey" if final_start else "Power up Aquarius", 76, UI.WHITE, UI.TALL)
	UI.words(self, Vector2(100, 194),
		"Switch off optional loads. Split the required circuits between A and B without exceeding either battery’s limit.",
		29, UI.DIM, UI.BODY)
	for bus in 2:
		BoardArt.meter(self, bus, _current[bus], _capacity[bus], _needles[bus], _heat[bus], _trip_delay, _elapsed)
	draw_rect(PANEL, Color("#101b27"))
	draw_rect(PANEL, UI.RULE, false, 1.5)
	for column in [[551, "CIRCUIT"], [812, "DRAW"], [914, "STATUS"]]:
		UI.words(self, Vector2(column[0], 279), column[1], 19, UI.DIM, UI.BOLD, 3)
	for position in [A, OFF, B]:
		var text: String = ["A", "OFF", "B"][position + 1]
		var tint: Color = BoardArt.source_color(position)
		UI.words(self, Vector2(SOURCE_X + position * THROW - 38, 279), text, 22, tint, UI.BOLD, 2, 76, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _rows.size():
		_draw_row(i)
	_draw_footer()


func _draw_row(i: int) -> void:
	var row: Array = _rows[i]
	var y: float = _row_y(i)
	var top: float = y - _stride * 0.5
	var source: int = _sources[i]
	var hover: bool = i == _hover
	var tint := BoardArt.source_color(source)
	var lit: bool = source != OFF
	var required: bool = row[2]
	var overloaded: bool = lit and _current[0 if source == A else 1] > _capacity[0 if source == A else 1]
	if overloaded:
		tint = BoardArt.RED
	if hover or lit:
		draw_rect(Rect2(LEFT + 1, top, RIGHT - LEFT - 2, _stride), Color(UI.WHITE if hover else tint, 0.072 if hover else 0.032))
	UI.rule(self, LEFT, top, RIGHT - LEFT)
	for bus in 2:
		var side: int = A if bus == 0 else B
		var pos := Vector2(LEFT if bus == 0 else RIGHT, y)
		var terminal: Color = tint if source == side else UI.RULE
		draw_line(pos, pos + Vector2(32 * side, 0), terminal, 3.0)
		draw_circle(pos + Vector2(32 * side, 0), 4.5, terminal, true, -1, true)
		BoardArt.lamp(self, pos, terminal, source == side)
	UI.keycap(self, Vector2(543, y - 19), str(i + 1), 36, UI.WHITE if hover else UI.DIM)
	UI.words(self, Vector2(596, y), row[0], 28, UI.WHITE if required else UI.DIM, UI.MEDIUM)
	UI.words(self, Vector2(814, y), "%d A" % row[1], 28, UI.WHITE, UI.BOLD)
	var state: String = "REQUIRED" if required else "OPTIONAL"
	var status_tint: Color = UI.ORANGE if required else UI.DIM
	if required and lit:
		state = "OVERLOAD" if overloaded else "ONLINE"
		status_tint = BoardArt.RED if overloaded else UI.TEAL
	elif not required and lit:
		status_tint = BoardArt.AMBER
	UI.words(self, Vector2(914, y), state, 19, status_tint, UI.BOLD, 1)
	BoardArt.selector(self, Vector2(SOURCE_X, y), THROW, _levers[i], tint, _hot_source if hover else 2)


func _draw_footer() -> void:
	var caution: bool = _heat[0] > 0.0 or _heat[1] > 0.0
	var color: Color = UI.TEAL if _solved else BoardArt.RED if caution else UI.WHITE
	UI.words(self, Vector2(101, 948), "%d / %d online" % [_online, _essential], 42, color, UI.TALL)
	UI.words(self, Vector2(101, 995), "%d points" % _score(), 26, UI.DIM, UI.MEDIUM)
	var message: String = "Click A, OFF or B. Drag a switch or press its number to cycle."
	var detail: String = "Each tripped breaker costs %d points. Reset restores the switches." % TRIP_COST
	if _solved:
		message = "Power stable. All required circuits are online."
		detail = "Confirm the transfer or press Enter to continue."
	elif caution:
		var bus: int = 0 if _heat[0] >= _heat[1] else 1
		message = "Take at least %d A off battery %s before the breaker trips." % [
			_current[bus] - _capacity[bus], "A" if bus == 0 else "B"]
	elif _notice_time > 0:
		message = _notice
		color = UI.ORANGE
	UI.words(self, Vector2(467, 950), message, 29, color, UI.MEDIUM)
	UI.words(self, Vector2(467, 996), detail, 24, UI.DIM, UI.BODY)
	if not _solved:
		var rect := Rect2(1448, 929, 372, 84)
		draw_rect(rect, UI.RULE, false, 1.5)
		UI.words(self, Vector2(1448, 971), "POWER INCOMPLETE", 21, UI.DIM, UI.BOLD, 2, 372, HORIZONTAL_ALIGNMENT_CENTER)


func _sound(trip: bool) -> AudioStreamPlayer:
	var clip := preload("res://audio/relay.gd").sample(trip)
	var player := AudioStreamPlayer.new()
	player.stream = clip
	player.volume_db = -9.0
	add_child(player)
	return player
