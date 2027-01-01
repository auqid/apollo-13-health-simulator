extends CanvasLayer
## One interactive page at a time, with a full-bleed backdrop and a safe 16:9 content area.
const UiStyle := preload("res://scenes/ui/ui_style.gd")
const UI := preload("res://scenes/ui/flight_ui.gd")
const Launch := preload("res://scenes/ui/launch.gd")
const Decision := preload("res://scenes/ui/decision.gd")
const Debrief := preload("res://scenes/ui/debrief.gd")
const GROUP := "stage_card"
var _root: Control
var _frame: Control
var _art: TextureRect
var _mat: ShaderMaterial
var _dimmer: ColorRect
var _fade: Tween
var _clock: float = 0.0
var _shade: float = 0.0
var task: Control
var launch: Launch
var decision: Decision
var debrief: Debrief


func _ready() -> void:
	add_to_group(GROUP)
	layer = UiStyle.LAYER_CARD
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_art = TextureRect.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture = preload("res://assets/images/earthrise.png")
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scenes/ui/key_art.gdshader")
	_art.material = _mat
	_root.add_child(_art)
	_dimmer = ColorRect.new()
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color("#040a12d9")
	_root.add_child(_dimmer)
	_frame = Control.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_frame.offset_left = -UI.BASE.x*0.5
	_frame.offset_top = -UI.BASE.y*0.5
	_frame.offset_right = UI.BASE.x*0.5
	_frame.offset_bottom = UI.BASE.y*0.5
	_root.add_child(_frame)
	visible = false


func _process(delta: float) -> void:
	if not visible or not _art.visible:
		return
	_clock += delta
	var target: float = 0.90 if debrief != null or (launch != null and launch.page != "title") else 0.0
	_shade = move_toward(_shade,target,delta*5.0)
	_mat.set_shader_parameter("seconds", _clock)
	_mat.set_shader_parameter("aspect",_root.size.x/maxf(_root.size.y,1.0))
	_mat.set_shader_parameter("shade",_shade)


func _clear() -> void:
	for child in _frame.get_children():
		_frame.remove_child(child)
		child.queue_free()
	task = null
	launch = null
	decision = null
	debrief = null


func show_intro(text: String, how_to: String = "", photo: Texture2D = null, photo_caption: String = "",
		quote: String = "", quote_by: String = "") -> void:
	_clear()
	launch = Launch.new()
	_frame.add_child(launch)
	launch.size = UI.BASE
	launch.setup({"text":text, "how_to":how_to, "photo_caption":photo_caption, "quote":quote,
		"quote_by":quote_by, "audio":get_node("/root/Game").events.intro.get("audio","")},photo)
	_appear()


func open_briefing() -> void:
	if launch != null:
		launch.show_page("briefing")


func open_controls() -> void:
	if launch != null:
		launch.show_page("controls")


func show_poll(question: String, options: Array, kicker: String = "", countdown_s: float = 0.0) -> void:
	_clear()
	decision = Decision.new()
	_frame.add_child(decision)
	decision.size = UI.BASE
	decision.setup(question,options,kicker,countdown_s)
	_appear()


func highlight(option_key: String) -> void:
	if decision != null:
		decision.select(option_key)


func show_reveal(line: String, note: String, watch: String, historical_key: String) -> void:
	if decision == null:
		return
	decision.reveal = line
	decision.note = note
	decision.watch = watch
	decision.historical = historical_key
	decision.queue_redraw()


func show_scorecard(title: String, choices: Array, rows: Array, closing: String, summary: String = "") -> void:
	_clear()
	debrief = Debrief.new()
	_frame.add_child(debrief)
	debrief.size = UI.BASE
	debrief.setup(title,choices,rows,closing,summary)
	_appear()


func reveal_next() -> void:
	if debrief != null:
		debrief.reveal_next()


func reveal_all() -> void:
	if debrief != null:
		debrief.reveal_all()


func hide_card() -> void:
	if not visible:
		return
	if _fade != null:
		_fade.kill()
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_fade = create_tween()
	_fade.tween_property(_root, "modulate:a", 0.0, UiStyle.FADE_S)
	_fade.tween_callback(hide)


func restore() -> void:
	_appear()


func _appear() -> void:
	if _fade != null:
		_fade.kill()
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_art.visible = decision == null and task == null
	_dimmer.visible = decision != null
	_shade = 0.9 if debrief != null else 0.0
	_mat.set_shader_parameter("shade",_shade)
	if not visible:
		_root.modulate.a = 0.0
		visible = true
	_fade = create_tween()
	_fade.tween_property(_root, "modulate:a", 1.0, UiStyle.FADE_S)


func show_task(index: int, done: Callable, challenge_points: int = -1, practice: bool = false) -> void:
	_clear()
	match index:
		0, 4:
			task = preload("res://scenes/ui/bus_board.gd").new()
			task.set("final_start",index==4)
		1, 3:
			task = preload("res://scenes/ui/manual_flight.gd").new()
			task.set("sight",index==3)
		2:
			task = preload("res://scenes/ui/adapter.gd").new()
		5:
			task = preload("res://scenes/ui/entry_flight.gd").new()
			task.set("practice",practice)
	if challenge_points >= 0:
		task.set("challenge",true)
	task.connect("finished",done,CONNECT_ONE_SHOT)
	_frame.add_child(task)
	if challenge_points >= 0:
		var strip := Control.new()
		strip.position = Vector2(715,36)
		strip.size = Vector2(570,56)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.draw.connect(_draw_challenge.bind(strip,index,challenge_points))
		_frame.add_child(strip)
	_appear()


func _draw_challenge(strip: Control, index: int, points: int) -> void:
	strip.draw_rect(Rect2(Vector2.ZERO,strip.size), Color("#0c1824ee"))
	UI.words(strip,Vector2(20,28),"CREW CHALLENGE",20,UI.WHITE,UI.BOLD,2)
	for i in 6:
		var color: Color = UI.ORANGE if i == index else UI.TEAL if i < index else UI.RULE
		strip.draw_rect(Rect2(243+i*29,25,23,6),color)
	UI.words(strip,Vector2(408,28),"%d PTS" % points,22,UI.TEAL,UI.BOLD,1,140,HORIZONTAL_ALIGNMENT_RIGHT)


func inspect_ship(done: Callable) -> void:
	_clear()
	task = preload("res://scenes/ui/inspection.gd").new()
	task.connect("finished",done,CONNECT_ONE_SHOT)
	_frame.add_child(task)
	_appear()


func close_task() -> void:
	if task == null:
		return
	_clear()
	hide()
