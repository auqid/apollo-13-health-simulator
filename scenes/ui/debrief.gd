extends Control
## The result sheet keeps its shape while values are progressively disclosed.
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
var rows: Array
var choices: Array
var summary: String
var closing: String
var title: String
var scores: Dictionary
var shown: int = 0
var _next: BaseButton
var _all: BaseButton
var _restart: BaseButton


func setup(heading: String, plan: Array, results: Array, last_line: String, matches: String) -> void:
	title = heading
	choices = plan
	rows = results
	summary = matches
	closing = last_line
	var director: Node = get_node("/root/Director")
	scores = director.task_scores.duplicate()
	_next = Action.make(self,Rect2(1490,915,324,78),"Next row","next","primary",reveal_next)
	_all = Action.make(self,Rect2(1160,915,300,78),"Show all","next","outline",reveal_all)
	_restart = Action.make(self,Rect2(1460,915,354,78),"Main menu","next","primary",director.restart_now)
	_restart.hide()


func reveal_next() -> void:
	shown = mini(shown+1,rows.size())
	if shown == rows.size():
		reveal_all()
	queue_redraw()


func reveal_all() -> void:
	shown = rows.size()
	_next.hide()
	_all.hide()
	_restart.show()
	queue_redraw()


func _draw() -> void:
	UI.words(self,Vector2(105,86),"APOLLO 13    /    MISSION DEBRIEF",24,UI.ORANGE,UI.BOLD,4)
	if not scores.is_empty():
		var log_lines: PackedStringArray = []
		var total: int = 0
		for index in 6:
			var value: int = scores.get(index,-1)
			total += maxi(0,value)
			log_lines.append("%02d    %s" % [index+1, str(value) if value>=0 else "—"])
		UI.words(self,Vector2(608,86),"FLIGHT SCORE   %d / 600      •      " % total + "    ·    ".join(log_lines),22,UI.TEAL,UI.BOLD,1,1206,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.words(self,Vector2(105,157),title,46,UI.WHITE,UI.BOLD)
	UI.rule(self,105,218,1710)
	UI.words(self,Vector2(105,268),"DECISION LOG",21,UI.TEAL,UI.BOLD,3)
	for i in choices.size():
		var y: int = 341+i*88
		var entry: Dictionary = choices[i]
		UI.words(self,Vector2(105,y),"0%d" % (i+1),22,UI.ORANGE,UI.BOLD,2)
		UI.words(self,Vector2(164,y-12),entry.poll,22,UI.DIM,UI.BODY)
		UI.words(self,Vector2(164,y+20),entry.choice,27,UI.WHITE,UI.BOLD)
		if entry.historical:
			UI.words(self,Vector2(517,y+20),"1970",19,UI.TEAL,UI.BOLD,2)
	UI.rule(self,105,765,486)
	UI.paragraph(self,Rect2(105,775,482,95),summary,26,UI.TEAL)
	for header in [["MEASURE",650],["YOUR FLIGHT",998],["1970 FLIGHT",1360]]:
		UI.words(self,Vector2(header[1],268),header[0],21,UI.TEAL,UI.BOLD,3)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y: int = 338+i*62
		UI.rule(self,650,y-31,1165,Color(UI.RULE,0.75))
		UI.words(self,Vector2(650,y),row.label,25,UI.WHITE if i<shown else UI.DIM,UI.NARROW)
		if i >= shown:
			UI.rule(self,1000,y,58)
			continue
		var v: String = row.verdict
		var tone: Color = UI.TEAL if v=="better" else UI.Style.CAUTION_AMBER if v=="worse" else UI.DIM
		UI.words(self,Vector2(998,y),row.you,27,UI.WHITE,UI.BOLD)
		UI.words(self,Vector2(1198,y),v.capitalize(),23,tone,UI.MEDIUM)
		UI.paragraph(self,Rect2(1360,y-31,453,62),row.history,23,UI.DIM,UI.NARROW)
	UI.rule(self,105,875,1710)
	if shown == rows.size():
		UI.words(self,Vector2(105,952),closing,31,UI.WHITE,UI.MEDIUM)
	else:
		UI.words(self,Vector2(105,952),"Space reveals the next row. Enter shows all results.",26,UI.DIM,UI.BODY)
