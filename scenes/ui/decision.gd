extends Control
## A and B are real hit targets. The flight log only identifies the historical decision after a vote.
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const Style := preload("res://scenes/ui/ui_style.gd")
const Tuning := preload("res://sim/tuning.gd")
const POS := Vector2(151,415)
const CARD := Vector2(788,314)
const STEP := 830
var director: Node
var question: String
var options: Array
var kicker: String
var chapter: String
var chosen: String
var historical: String
var reveal: String
var note: String
var watch: String
var seconds: float
var remaining: float
var _targets: Array[BaseButton] = []
var _continue: BaseButton


func setup(prompt: String, alternatives: Array, title: String, countdown: float) -> void:
	director = get_node("/root/Director")
	question = prompt
	options = alternatives
	kicker = title
	chapter = director._current_event().get("title","")
	seconds = countdown
	remaining = countdown
	for i in options.size():
		var pos := POS+Vector2(i*STEP,0)
		var action := Action.make(self,Rect2(pos,CARD),"","","choice",director.choose.bind(options[i].key))
		action.mouse_entered.connect(queue_redraw)
		action.mouse_exited.connect(queue_redraw)
		_targets.append(action)
	_continue = Action.make(self,Rect2(1455,811,310,77),"Continue","next","outline",director.finish_choice_hold)
	_continue.hide()


func select(key: String) -> void:
	chosen = key
	for target in _targets:
		target.disabled = true
		target.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_continue.show()
	queue_redraw()


func _process(delta: float) -> void:
	if chosen != "":
		queue_redraw()
	elif remaining > 0.0:
		remaining = maxf(remaining-delta,0.0)
		queue_redraw()


func _draw() -> void:
	var clock: String = Style.format_get(get_node("/root/Game").state.time.current_get)
	UI.words(self,Vector2(151,103),"APOLLO 13",24,UI.WHITE,UI.BOLD,4)
	UI.words(self,Vector2(359,103),chapter.to_upper(),22,UI.DIM,UI.MEDIUM,3)
	UI.words(self,Vector2(1400,103),"GET   "+clock,25,UI.WHITE,UI.MEDIUM,2,368,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(self,151,150,1618)
	for i in 5:
		var col: Color = UI.TEAL if i < director.event_index else UI.ORANGE if i == director.event_index else UI.RULE
		draw_rect(Rect2(152+i*48,236,38,6),col)
	UI.words(self,Vector2(420,237),kicker.to_upper(),24,UI.ORANGE,UI.BOLD,4)
	var split: int = question.find(". ")
	if split < 0:
		UI.paragraph(self,Rect2(149,255,1600,145),question,52,UI.WHITE,UI.BOLD)
	else:
		UI.words(self,Vector2(151,300),question.left(split+1),34,UI.DIM,UI.MEDIUM)
		UI.words(self,Vector2(149,361),question.substr(split+2),57,UI.WHITE,UI.BOLD)
	for i in options.size():
		_option(i)
	if chosen == "":
		UI.words(self,Vector2(151,837),"Click an option or press A or B.",31,UI.WHITE,UI.MEDIUM)
		var hint: String = "Playing with a group? Vote in chat, then enter the winning choice."
		if seconds > 0.0:
			hint = "Voting closes in %d s" % ceili(remaining) if remaining > 0.0 else "Voting closed. Enter the winning choice."
			draw_rect(Rect2(151,766,1618*remaining/seconds,4), UI.TEAL)
		UI.words(self,Vector2(151,888),hint,25,UI.DIM,UI.BODY)
	else:
		UI.words(self,Vector2(151,814),reveal,34,UI.WHITE,UI.BOLD)
		UI.words(self,Vector2(151,869),watch,28,UI.TEAL,UI.MEDIUM)
		if not note.is_empty():
			UI.paragraph(self,Rect2(151,899,1195,88),note,26,UI.DIM)
		draw_rect(Rect2(1455,904,310*clampf(director._hold_left_s/Tuning.POLL_CHOICE_HOLD_S,0,1),3),UI.ORANGE)


func _option(i: int) -> void:
	var o: Dictionary = options[i]
	var key: String = o.key
	var pos: Vector2 = POS+Vector2(i*STEP,0)
	var selected: bool = chosen == key
	var active: bool = selected or (chosen == "" and _targets[i].is_hovered())
	var opacity: float = 1.0 if chosen == "" or selected else 0.58
	var color: Color = UI.ORANGE if active else UI.WHITE
	var surface: Color = Color("#19232e") if active else Color("#0d151fed")
	draw_rect(Rect2(pos,CARD),surface)
	draw_rect(Rect2(pos,CARD), UI.ORANGE if active else Color("#53616e"),false,2.3 if active else 1.5)
	draw_rect(Rect2(pos+Vector2(36,34),Vector2(60,60)),Color(color,opacity),active,-1 if active else 2)
	UI.words(self,pos+Vector2(36,63),key.to_upper(),36, UI.INK if active else Color(color,opacity),UI.BOLD,0,60,HORIZONTAL_ALIGNMENT_CENTER)
	UI.words(self,pos+Vector2(126,62),o.label,39,Color(UI.WHITE,opacity),UI.BOLD)
	if historical == key:
		UI.words(self,pos+Vector2(665,65),"1970",23,UI.TEAL,UI.BOLD,3)
	elif chosen == "":
		UI.symbol(self,"next",pos+Vector2(728,63), Color(color,0.85),0.9)
	UI.rule(self,pos.x+36,pos.y+125,CARD.x-72)
	for j in 2:
		var tint := Color(UI.TEAL if j == 0 else Style.CAUTION_AMBER,opacity)
		var line: String = o.good if j == 0 else o.cost
		var y: float = 176+j*73
		UI.symbol(self,"plus" if j == 0 else "minus",pos+Vector2(49,y),tint)
		UI.paragraph(self,Rect2(pos+Vector2(87,y-38),Vector2(664,76)),line.left(1).to_upper()+line.substr(1),28,Color(UI.WHITE,opacity))
