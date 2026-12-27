extends BaseButton
## Keyboard shortcuts stay with the director. The same commands are available by pointer.
const UI := preload("res://scenes/ui/flight_ui.gd")
var caption: String
var icon: String
var kind: String
var _amount: float = 0.0


static func make(parent: Control, rect: Rect2, label: String, glyph: String, mode: String, action: Callable) -> BaseButton:
	var button := new()
	button.position = rect.position
	button.size = rect.size
	button.caption = label
	button.icon = glyph
	button.kind = mode
	button.name = label if label != "" else glyph if glyph != "" else mode
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	var bio: Node = parent.get_tree().get_first_node_in_group("bio_audio") if parent.is_inside_tree() else null
	if bio != null:
		button.button_down.connect(bio.relay)
	button.mouse_entered.connect(button._animate)
	button.mouse_exited.connect(button._animate)
	button.set_process(false)
	parent.add_child(button)
	return button


func _animate() -> void:
	set_process(true)


func _process(delta: float) -> void:
	var target: float = 1.0 if is_hovered() else 0.0
	_amount = move_toward(_amount, target, delta * 7.0)
	queue_redraw()
	if _amount == target:
		set_process(false)


func _draw() -> void:
	var mid: float = size.y * 0.5
	var tint := UI.WHITE.lerp(UI.ORANGE, _amount)
	var down: bool = get_draw_mode() == DRAW_PRESSED
	match kind:
		"primary", "outline":
			var fill: Color = UI.ORANGE.lerp(Color("#ffa373"), _amount)
			if kind == "outline":
				fill = Color(UI.INK, 0.74)
				draw_rect(Rect2(Vector2.ZERO, size), fill)
				draw_rect(Rect2(Vector2.ZERO, size), Color(tint, 0.5 + 0.5*_amount), false, 1.8)
			else:
				tint = Color("#11151a")
				draw_rect(Rect2(Vector2.ZERO, size), fill.darkened(0.16) if down else fill)
			UI.words(self, Vector2(30, mid-1), caption.to_upper(), 24, tint, UI.BOLD, 3)
			UI.symbol(self, icon, Vector2(size.x-45 + _amount*6, mid), tint)
		"menu":
			UI.symbol(self, icon, Vector2(16,mid), Color(UI.DIM).lerp(UI.ORANGE,_amount), 0.95)
			UI.words(self, Vector2(52+_amount*7,mid-1), caption, 29, tint, UI.MEDIUM)
		"bare", "tool":
			if kind == "tool":
				draw_rect(Rect2(Vector2.ZERO,size),Color("#08111a",0.9))
				draw_rect(Rect2(Vector2.ZERO,size),Color(tint,0.19+0.45*_amount),false,1.4)
			if caption == "":
				UI.symbol(self, icon, size*0.5, tint, 0.86 if kind == "tool" else 1.0)
			else:
				UI.symbol(self, icon, Vector2(26,mid), tint, 0.76)
				UI.words(self, Vector2(50,mid-1), caption, 21, tint, UI.BOLD, 1)
