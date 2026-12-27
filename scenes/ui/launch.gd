extends Control
## Title, crew briefing and keyboard reference. All three share the same sound and display controls.
const UI := preload("res://scenes/ui/flight_ui.gd")
const Action := preload("res://scenes/ui/flight_button.gd")
const LOGO := preload("res://assets/ui/wordmark.svg")
const PATCH := preload("res://assets/images/apollo_insignia.svg")
const GUIDE := [
	["Space", "Start or skip a scene", "1 2 3", "Focus a crew member"],
	["A B", "Make a decision", "C", "Change cabin camera"],
	["P / Esc", "Pause or resume", "H", "Show or hide telemetry"],
	["Enter", "Reveal all results", "S", "Silence the alarm"],
	["R ×2", "Restart the mission", "M", "Mute or restore sound"],
	["F", "Toggle fullscreen", "Tab", "Open the flight map"],
]
var director: Node
var page: String = "title"
var intro: Dictionary
var portrait: Texture2D
var _insignia: Texture2D
var _audio: BaseButton
var _clip: BaseButton
var _seconds: float = 0.0
var _playing: bool = false
var _muted: bool = false


func setup(info: Dictionary, texture: Texture2D) -> void:
	director = get_node("/root/Director")
	var badge := PATCH.get_image()
	if badge != null and not badge.is_compressed():
		badge.generate_mipmaps()
		_insignia = ImageTexture.create_from_image(badge)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		_insignia = PATCH
	intro = info
	portrait = texture
	show_page("title")


func show_page(which: String) -> void:
	page = which
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_clip = null
	var full := Action.make(self, Rect2(1765,59,70,68), "", "fullscreen", "bare", director._toggle_fullscreen)
	full.tooltip_text = "Fullscreen  [F]"
	_audio = Action.make(self, Rect2(1682,59,70,68), "", "sound", "bare", director._toggle_mute)
	_audio.tooltip_text = "Sound  [M]"
	_muted = not AudioServer.is_bus_mute(0)
	_update_sound()
	if page in ["title","briefing"]:
		Action.make(self, Rect2(1387,61,261,64), "EXPLORE 3D", "camera", "tool", director.inspect_ship)
	if page == "title":
		Action.make(self, Rect2(114,604,365,85), "Begin mission", "next", "primary", director.skip)
		var challenge := Action.make(self, Rect2(115,701,505,57), "Crew challenge", "map", "menu", director.start_challenge)
		challenge.tooltip_text = "Fly six tasks back to back. Each is worth 100 points. Skips score zero."
		Action.make(self, Rect2(115,758,350,57), "Flight training", "sight", "menu", show_page.bind("training"))
		Action.make(self, Rect2(115,815,350,57), "Mission briefing", "brief", "menu", show_page.bind("briefing"))
		Action.make(self, Rect2(115,872,350,57), "Controls", "controls", "menu", show_page.bind("controls"))
		_clip = Action.make(self, Rect2(111,940,560,83), "", "", "bare", _play_transmission)
		_clip.tooltip_text = "Play the original radio transmission"
	else:
		if page == "training":
			for i in director.PROCEDURES.size():
				Action.make(self, Rect2(1588,326+i*90,213,66), "LAUNCH", "play","tool",director.practice.bind(i))
		if page == "controls":
			Action.make(self,Rect2(597,909,620,82),"","","bare",_toggle_procedures).tooltip_text = "Toggle interactive crew tasks"
		Action.make(self, Rect2(108,920,210,66), "BACK", "back", "bare", show_page.bind("title"))
		if page == "results":
			Action.make(self,Rect2(991,909,407,82),"Flight training","sight","outline",show_page.bind("training"))
			Action.make(self,Rect2(1430,909,379,82),"Fly again","next","primary",director.start_challenge)
		else:
			Action.make(self, Rect2(1450,909,359,82), "Begin mission", "next", "primary", director.skip)
	queue_redraw()


func _play_transmission() -> void:
	var bio: Node = get_tree().get_first_node_in_group("bio_audio")
	if bio == null:
		return
	if _muted:
		director._toggle_mute()
	if _playing:
		bio.stop_voice()
	else:
		director._play_clip(intro.get("audio", ""))


func _update_sound() -> void:
	var muted: bool = AudioServer.is_bus_mute(0)
	if muted == _muted:
		return
	_muted = muted
	_audio.set("icon", "mute" if muted else "sound")
	_audio.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_audio):
		return
	_update_sound()
	_seconds += delta
	var bio: Node = get_tree().get_first_node_in_group("bio_audio")
	_playing = bio != null and bio.voice_playing() and not _muted
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(_insignia, Rect2(107,44,103,103),false)
	UI.words(self, Vector2(238,76), "FLIGHT SIMULATOR", 21, UI.WHITE, UI.BOLD, 5)
	UI.words(self, Vector2(238,111), "APOLLO PROGRAM", 18, UI.DIM, UI.MEDIUM, 4)
	draw_rect(Rect2(1757,80,1.5,27),UI.RULE)
	match page:
		"title": _title()
		"briefing": _briefing()
		"controls": _controls()
		"training": _training()
		"results": _results()


func _title() -> void:
	draw_rect(Rect2(116,272,62,3), UI.ORANGE)
	UI.words(self, Vector2(200,272), "13 APRIL 1970", 22, UI.ORANGE, UI.BOLD, 5)
	draw_texture_rect(LOGO, Rect2(109,326,790,96),false)
	UI.words(self, Vector2(115,495), "An oxygen tank has exploded 330,000 km from Earth.", 29, UI.WHITE, UI.BODY)
	UI.words(self, Vector2(115,538), "Bring Lovell, Swigert and Haise home.", 29, UI.WHITE, UI.BODY)
	UI.words(self, Vector2(404,729), "BEST  %d / 600" % director.best_run if director.best_run>0 else "6 TASKS", 18, UI.TEAL, UI.BOLD, 2)
	var active: bool = _playing or (is_instance_valid(_clip) and _clip.is_hovered())
	var mark: Color = UI.ORANGE if active else UI.DIM
	draw_circle(Vector2(137,982),22, Color(mark,0.75),false,1.7,true)
	UI.symbol(self, "pause" if _playing else "play", Vector2(137,982),mark,0.66)
	for i in 32:
		var gain: float = absf(sin(i*51.75) * cos(i*0.35+1.0))
		var pulse: float = 1.0+sin(_seconds*11+i*2.4)*0.62 if _playing else 0.82
		var h: float = 4+gain*34*pulse
		draw_rect(Rect2(181+i*4.5,982-h*0.5,2.1,h),Color(mark,0.88))
	UI.words(self, Vector2(354,980), "“Houston, we’ve had a problem.”", 23, mark, UI.MEDIUM)


func _briefing() -> void:
	_heading("Mission briefing", "01    /    FLIGHT PLAN")
	if portrait != null:
		draw_texture_rect(portrait,Rect2(120,350,392,490),false)
	UI.words(self, Vector2(120,865), intro.get("photo_caption",""), 22,UI.DIM,UI.NARROW)
	UI.words(self, Vector2(610,370),"ODYSSEY   /   AQUARIUS", 22, UI.TEAL, UI.BOLD, 4)
	UI.paragraph(self, Rect2(610,400,1130,135), intro.get("text",""), 36, UI.WHITE, UI.MEDIUM)
	UI.paragraph(self, Rect2(610,546,1110,105), "An explosion cuts the power to Odyssey. The crew must live in Aquarius, a lunar lander built for two. You have to balance heat, water and battery power for three.", 30)
	UI.rule(self,610,681,1140)
	UI.paragraph(self, Rect2(610,707,1110,144), "Make five decisions and put them into action. Balance the batteries, build a filter, fly two burns and steer through reentry. Watch the crew’s vitals, then compare the result with the real flight. For group voting, turn off crew tasks in Controls.", 29, UI.DIM)


func _controls() -> void:
	_heading("Controls", "02    /    FLIGHT MANUAL")
	for i in GUIDE.size():
		for col in 2:
			var x: int = 120+col*860
			var y: int = 355+i*69
			UI.rule(self,x,y-34,780)
			UI.keycap(self,Vector2(x,y-19),GUIDE[i][col*2],126,UI.TEAL)
			UI.words(self,Vector2(x+160,y),GUIDE[i][col*2+1],29)
	UI.words(self, Vector2(120,787), "INSIDE AQUARIUS", 21, UI.ORANGE, UI.BOLD,3)
	UI.words(self, Vector2(120,833), "Drag to look around, scroll to zoom and double-click to reset. Click a crew portrait to follow their pulse.", 29, UI.WHITE, UI.BODY)


	var fill: Color = UI.TEAL if director.hands_on else UI.DIM
	draw_rect(Rect2(600,909,615,82),Color(UI.INK,0.88))
	draw_rect(Rect2(600,909,615,82),UI.RULE,false,2)
	UI.words(self,Vector2(639,950),"Interactive crew tasks",27,UI.WHITE)
	UI.words(self,Vector2(1010,950),"ON" if director.hands_on else "OFF",23,fill,UI.BOLD,2)
	draw_rect(Rect2(1090,935,80,30),Color(fill,0.35))
	draw_rect(Rect2(1132 if director.hands_on else 1093,938,35,24),fill)


func _toggle_procedures() -> void:
	director.hands_on = not director.hands_on
	queue_redraw()


func _training() -> void:
	_heading("Flight training","CREW TASKS    /    PRACTICE")
	for i in director.PROCEDURES.size():
		var offset: int = 359+i*90
		UI.rule(self,116,offset+50,1690)
		UI.words(self,Vector2(120,offset),"%02d" % (i+1),26,UI.ORANGE,UI.BOLD,2)
		UI.words(self,Vector2(205,offset),director.PROCEDURES[i][0],33,UI.WHITE,UI.BOLD)
		UI.words(self,Vector2(660,offset),director.PROCEDURES[i][1],26,UI.DIM,UI.BODY)
		var best: String = "Best   %d" % director.records[i] if director.records.has(i) else "Unflown"
		UI.words(self,Vector2(1397,offset),best,23,UI.TEAL if director.records.has(i) else UI.DIM,UI.MEDIUM)


func _results() -> void:
	_heading("Crew challenge","FLIGHT REPORT")
	UI.words(self,Vector2(116,391),"TOTAL SCORE",23,UI.TEAL,UI.BOLD,4)
	UI.words(self,Vector2(108,500),str(director.challenge_total()),126,UI.WHITE,UI.TALL)
	UI.words(self,Vector2(323,522),"/ 600",42,UI.DIM,UI.BOLD)
	var record: String = "New personal best" if director.new_best else "Personal best    %d" % director.best_run
	UI.words(self,Vector2(116,614),record,34,UI.ORANGE,UI.BOLD)
	UI.paragraph(self,Rect2(116,654,462,150),"Each task is worth 100 points. Skipped tasks earn zero. Practice any station in Flight training.",28,UI.DIM)
	for i in director.PROCEDURES.size():
		var y: int = 359+i*90
		var points: int = director.challenge_scores[i]
		var tint: Color = UI.TEAL if points>=75 else UI.ORANGE
		UI.rule(self,650,y+50,1159)
		UI.words(self,Vector2(650,y),"0%d" % (i+1),24,UI.ORANGE,UI.BOLD,3)
		UI.words(self,Vector2(730,y),director.PROCEDURES[i][0],32,UI.WHITE,UI.BOLD)
		draw_rect(Rect2(1117,y-6,480,12),UI.RULE)
		draw_rect(Rect2(1117,y-6,4.8*maxi(points,0),12),tint)
		UI.words(self,Vector2(1610,y),"%d / 100" % points if points>=0 else "Skipped",28,tint,UI.MEDIUM,0,198,HORIZONTAL_ALIGNMENT_RIGHT)


func _heading(title: String, code: String) -> void:
	UI.words(self,Vector2(116,240),title,74,UI.WHITE,UI.BOLD)
	UI.words(self,Vector2(1250,256),code,22,UI.ORANGE,UI.BOLD,4,555,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(self,116,303,1690)
