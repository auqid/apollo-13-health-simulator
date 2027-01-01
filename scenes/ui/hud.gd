extends CanvasLayer
## Flight instruments sit outside the cabin view. The clock and the consequence of the
## last decision are on the left, with the crew and Aquarius telemetry on the right.

const SimState := preload("res://sim/sim_state.gd")
const SimModel := preload("res://sim/sim_model.gd")
const Tuning := preload("res://sim/tuning.gd")
const UiStyle := preload("res://scenes/ui/ui_style.gd")
const Co2Bar := preload("res://scenes/ui/co2_bar.gd")
const CrewLook := preload("res://scenes/ui/crew_look.gd")
const HeartIcon := preload("res://scenes/ui/heart_icon.gd")
const FacePhoto := preload("res://scenes/ui/face_photo.gd")
const Trace := preload("res://scenes/ui/telemetry_trace.gd")
const InstrumentIcon := preload("res://scenes/ui/instrument_icon.gd")

const PANEL_LABEL := "Modern sensors on\na 1970 crew."
const VITAL_COLUMNS: Array[Dictionary] = [
	{"field": "hr", "header": "Heart", "unit": "bpm"},
	{"field": "spo2", "header": "SpO2", "unit": "%"},
	{"field": "rr", "header": "Breaths", "unit": "per min"},
	{"field": "body_temp_c", "header": "Temp", "unit": "°C"},
]
const TREND_EPSILON := 0.0001
const CLOCK_WIDTH := 346
const TELEMETRY_WIDTH := 586
const PANEL_GAP := 14
const INSET := 12
const ROW_Y := 7
const SECONDARY := Color("#b6c6d0")
const MUTED := Color("#95a8b6")

var _left: VBoxContainer
var _clock: Label
var _since: Label
var _panel: VBoxContainer
var _fade: Tween
var _cinematic: bool = false
var _spot_key: String = ""
var _spot_box: PanelContainer
var _spot_title: Label
var _spot_value: Label
var _spot_trend: Label
var _spot_last: float = NAN
var _history := Trace.History.new()
var _pulse := Trace.PulseStrip.new()
var _env_rows: Dictionary[String, PanelContainer] = {}
var _rows: Dictionary[String, Dictionary] = {}
var _cabin_temp: Label
var _co2: Label
var _pressure: Label
var _water: Label
var _power: Label
var _co2_bar := Co2Bar.new()
var _row_style: StyleBoxFlat
var _focus_style: StyleBoxFlat
var _hover_style: StyleBoxFlat
var _key_style: StyleBoxFlat
var _key_focus: StyleBoxFlat
var _heading_font := FontVariation.new()


func _ready() -> void:
	add_to_group("hud")
	layer = UiStyle.LAYER_HUD
	_heading_font.base_font = UiStyle.font(UiStyle.FONT_HUD_STRONG)
	_heading_font.spacing_glyph = 2
	_row_style = _make_row_style(false)
	_focus_style = _make_row_style(true)
	_hover_style = _make_row_style(false)
	_hover_style.bg_color = Color(UiStyle.PLACARD_WHITE, 0.08)
	_key_style = _make_key_style(false)
	_key_focus = _make_key_style(true)
	_build_clock()
	_build_panel()
	Game.state_changed.connect(_on_state_changed)
	Game.focus_changed.connect(_on_focus_changed)
	Director.hud_visibility_changed.connect(_on_hud_visibility_changed)
	_on_focus_changed(Game.focused_crew)
	_on_state_changed(Game.state)


func set_cinematic(on: bool) -> void:
	_cinematic = on
	# Stop sampling the pulse trace once the panel has faded out.
	if not on:
		_pulse.set_process(true)
	_update_input()
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	var alpha: float = 0.0 if on else 1.0
	for part: Control in [_left, _panel]:
		_fade.tween_property(part, "modulate:a", alpha, UiStyle.FADE_S)
	if on:
		_fade.chain().tween_callback(_pulse.set_process.bind(false))


## Begin a new sensor history on leaving the mission map. Empty clears the spotlight.
func set_spotlight(key: String) -> void:
	_spot_key = key if UiStyle.SPOTLIGHTS.has(key) else ""
	_spot_last = NAN
	_history.reset()
	_spot_box.visible = not _spot_key.is_empty()
	_update_input()
	for row_key in _env_rows:
		var focused: bool = row_key == _spot_key
		_env_rows[row_key].add_theme_stylebox_override("panel", _focus_style if focused else _row_style)
	if not _spot_key.is_empty():
		_spot_title.text = str(UiStyle.SPOTLIGHTS[_spot_key]["title"]).to_upper()
		_spot_trend.text = ""
		_update_spotlight(Game.state)


func _build_clock() -> void:
	_left = _column(PANEL_GAP)
	_left.position = Vector2(UiStyle.MARGIN, UiStyle.MARGIN)
	_left.custom_minimum_size.x = CLOCK_WIDTH
	add_child(_left)
	var clock_box := _instrument(_left, 22)
	var clock_face := _column(2)
	var line := _line(8)
	var glyph := InstrumentIcon.new("clock")
	glyph.modulate = UiStyle.SENSOR_TEAL
	line.add_child(glyph)
	line.add_child(_heading("GET"))
	_clock = UiStyle.label("", UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_CLOCK, UiStyle.PLACARD_WHITE, true)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_clock)
	clock_face.add_child(line)
	_since = UiStyle.label("", UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, SECONDARY, true)
	clock_face.add_child(_since)
	clock_box.add_child(clock_face)

	_spot_box = _instrument(_left, 22)
	_spot_box.visible = false
	var dial := _column(4)
	_spot_title = _heading("")
	dial.add_child(_spot_title)
	var reading := _line(6)
	_spot_value = UiStyle.label("", UiStyle.FONT_HUD_STRONG, 44, UiStyle.PLACARD_WHITE, true)
	_spot_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reading.add_child(_spot_value)
	_spot_trend = UiStyle.label("", UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, SECONDARY)
	_spot_trend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_spot_trend.size_flags_vertical = Control.SIZE_FILL
	reading.add_child(_spot_trend)
	dial.add_child(reading)
	dial.add_child(_history)
	_spot_box.add_child(dial)


func _update_spotlight(state: SimState) -> void:
	if _spot_key.is_empty() or state == null:
		return
	var value: float = 0.0
	match _spot_key:
		"cabin_temp":
			value = state.env.cabin_temp_c
			_spot_value.text = "%.1f °C" % value
		"co2":
			value = state.env.co2_mmhg
			_spot_value.text = "%.1f mmHg" % value
		"water":
			value = state.env.water_pct
			_spot_value.text = "%d%%" % roundi(value)
		"power":
			value = state.env.power_margin
			_spot_value.text = "%d" % roundi(value)
		"splashdown":
			value = maxf(state.time.splashdown_get - state.time.current_get, 0.0)
			_spot_value.text = UiStyle.format_hours(value)
	if not is_nan(_spot_last) and absf(value - _spot_last) > TREND_EPSILON:
		_spot_trend.text = "Rising" if value > _spot_last else "Falling"
	_spot_last = value
	var warning: bool = _spot_key == "co2" and SimModel.co2_alarm(state)
	_set_color(_spot_value, UiStyle.CAUTION_AMBER if warning else UiStyle.PLACARD_WHITE)
	_history.observe(state.time.current_get, value, UiStyle.CAUTION_AMBER if warning else UiStyle.SENSOR_TEAL)


func _build_panel() -> void:
	_panel = _column(PANEL_GAP)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -(UiStyle.MARGIN + TELEMETRY_WIDTH)
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_top = UiStyle.MARGIN
	_panel.offset_bottom = UiStyle.MARGIN
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)

	var vital_box := _instrument(_panel, INSET)
	var crew := _column(5)
	var header := _padded_line(crew)
	var title := _heading("Crew telemetry")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_pulse)
	crew.add_child(UiStyle.divider())
	var headings := _padded_line(crew)
	var note := UiStyle.label(PANEL_LABEL, UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, MUTED)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headings.add_child(note)
	for spec in VITAL_COLUMNS:
		var titles := _column(0)
		titles.custom_minimum_size.x = UiStyle.VITAL_COLUMN_WIDTH
		for key: String in ["header", "unit"]:
			var ink: Color = SECONDARY if key == "header" else MUTED
			var cell := UiStyle.label(spec[key], UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, ink)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			titles.add_child(cell)
		headings.add_child(titles)
	for i in SimState.CREW_IDS.size():
		if i > 0:
			crew.add_child(UiStyle.divider())
		crew.add_child(_crew_row(SimState.CREW_IDS[i], i + 1))
	vital_box.add_child(crew)
	_build_environment()


## Number keys and clicks use the same Game focus and audio mix. The status has a
## whole line of its own, so even "Breathing hard, shivering" stays visible.
func _crew_row(crew_id: String, shortcut: int) -> PanelContainer:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.gui_input.connect(_crew_input.bind(crew_id))
	row.mouse_entered.connect(_hover.bind(crew_id, true))
	row.mouse_exited.connect(_hover.bind(crew_id, false))
	var line := _line(INSET)
	var face := FacePhoto.new(UiStyle.FACE_SIZE)
	face.show_person(Game.events.get("people", {}), SimState.CREW_NAMES[crew_id])
	line.add_child(face)
	var who := _column(2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := _line(0)
	var identity := _line(9)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := UiStyle.label(str(shortcut), UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_LABEL)
	key.custom_minimum_size = Vector2(24, 26)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_child(key)
	var name_label := UiStyle.label(SimState.CREW_NAMES[crew_id], UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_NAME)
	identity.add_child(name_label)
	top.add_child(identity)
	who.add_child(top)
	var status := UiStyle.label("", UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, SECONDARY)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(status)
	line.add_child(who)
	var cells: Dictionary = {"row": row, "name": name_label, "status": status, "key": key, "face": face}
	for spec in VITAL_COLUMNS:
		var value := UiStyle.label("", UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_VITAL, UiStyle.PLACARD_WHITE, true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cells[spec["field"]] = value
		if spec["field"] != "hr":
			value.custom_minimum_size.x = UiStyle.VITAL_COLUMN_WIDTH
			top.add_child(value)
			continue
		var cell := _line(UiStyle.HEART_ICON_GAP)
		cell.custom_minimum_size.x = UiStyle.VITAL_COLUMN_WIDTH
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		var heart := HeartIcon.new()
		heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(heart)
		cell.add_child(value)
		top.add_child(cell)
		cells["heart"] = heart
	row.add_child(line)
	_rows[crew_id] = cells
	return row


func _build_environment() -> void:
	var cabin := _column(6)
	var header := _padded_line(cabin)
	var title := _heading("Cabin systems")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_heading("Aquarius", MUTED))
	cabin.add_child(UiStyle.divider())

	var gas := _column(2)
	var gas_reading := _line(18)
	gas_reading.add_child(UiStyle.label("CO2", UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_NAME))
	var limit := UiStyle.label("Safe limit %.1f mmHg" % Tuning.CO2_ALARM_MMHG, UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, SECONDARY)
	limit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gas_reading.add_child(limit)
	_co2 = UiStyle.label("", UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_VITAL, UiStyle.PLACARD_WHITE, true)
	gas_reading.add_child(_co2)
	gas.add_child(gas_reading)
	gas.add_child(_co2_bar)
	_add_readout(cabin, "co2", gas)
	cabin.add_child(UiStyle.divider())

	var air := _line(6)
	_cabin_temp = _env_cell(air, "Temperature", "cabin_temp")
	_pressure = _env_cell(air, "Pressure", "pressure")
	cabin.add_child(air)
	cabin.add_child(UiStyle.divider())
	var resources := _line(6)
	_water = _env_cell(resources, "Water left", "water")
	_power = _env_cell(resources, "Power margin", "power")
	cabin.add_child(resources)
	_instrument(_panel, INSET).add_child(cabin)


func _env_cell(parent: HBoxContainer, title: String, key: String) -> Label:
	var line := _line(14)
	var icon := InstrumentIcon.new(key)
	icon.modulate = SECONDARY
	line.add_child(icon)
	var text := _column(0)
	text.add_child(UiStyle.label(title, UiStyle.FONT_HUD, UiStyle.SIZE_LABEL, SECONDARY))
	var value := UiStyle.label("", UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_VITAL, UiStyle.PLACARD_WHITE, true)
	text.add_child(value)
	line.add_child(text)
	_add_readout(parent, key, line)
	return value


func _add_readout(parent: BoxContainer, key: String, contents: Control) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _row_style)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(contents)
	parent.add_child(row)
	_env_rows[key] = row


func _on_state_changed(state: SimState) -> void:
	_clock.text = UiStyle.format_get(state.time.current_get)
	var since_h: float = state.time.current_get - Tuning.EXPLOSION_GET
	_since.text = "%s since the explosion" % UiStyle.format_hours(since_h) if since_h >= 0.0 else "Before the explosion"
	for crew_id in SimState.CREW_IDS:
		var member: SimState.CrewMember = state.crew[crew_id]
		var cells: Dictionary = _rows[crew_id]
		cells["hr"].text = "%d" % roundi(member.hr)
		cells["spo2"].text = "%d" % roundi(member.spo2)
		cells["rr"].text = "%d" % roundi(member.rr)
		cells["body_temp_c"].text = "%.1f" % member.body_temp_c
		var fever: bool = member.body_temp_c >= Tuning.FEVER_CAPTION_C
		_set_color(cells["body_temp_c"], UiStyle.CAUTION_AMBER if fever else UiStyle.PLACARD_WHITE)
		cells["status"].text = CrewLook.status(member, state.env)
		var warning: bool = CrewLook.is_warning(member, state.env)
		_set_color(cells["status"], UiStyle.CAUTION_AMBER if warning else SECONDARY)
		cells["face"].react(member, state.env)
		cells["heart"].bpm = member.hr
		cells["heart"].color = UiStyle.CAUTION_AMBER if member.hr >= Tuning.CREW_HEART_RACING_BPM else UiStyle.SENSOR_TEAL
	_cabin_temp.text = "%.1f °C" % state.env.cabin_temp_c
	_co2.text = "%.1f mmHg" % state.env.co2_mmhg
	_set_color(_co2, UiStyle.CAUTION_AMBER if SimModel.co2_alarm(state) else UiStyle.PLACARD_WHITE)
	_co2_bar.co2_mmhg = state.env.co2_mmhg
	_pressure.text = "%.2f psi" % state.env.pressure_psi
	_water.text = "%d%%" % roundi(state.env.water_pct)
	_power.text = "%d" % roundi(state.env.power_margin)
	_update_spotlight(state)


func _update_input() -> void:
	# Keep camera gestures in the cabin, and let all events through to decisions and shots.
	var active: bool = not _cinematic and not _spot_key.is_empty()
	var mode: Control.MouseFilter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	for panel: Control in [_left, _panel]:
		panel.mouse_filter = mode
		panel.mouse_force_pass_scroll_events = false
	for id in _rows:
		_rows[id]["row"].mouse_filter = mode
		_rows[id]["row"].mouse_force_pass_scroll_events = false


func _crew_input(event: InputEvent, crew_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Game.set_focus(crew_id)


func _hover(crew_id: String, hovered: bool) -> void:
	if crew_id != Game.focused_crew:
		_rows[crew_id]["row"].add_theme_stylebox_override("panel", _hover_style if hovered else _row_style)


func _on_focus_changed(crew_id: String) -> void:
	for id in _rows:
		var cells: Dictionary = _rows[id]
		var focused: bool = id == crew_id
		cells["row"].add_theme_stylebox_override("panel", _focus_style if focused else _row_style)
		cells["key"].add_theme_stylebox_override("normal", _key_focus if focused else _key_style)
		_set_color(cells["key"], UiStyle.INSTRUMENT_BLACK if focused else SECONDARY)
		_set_color(cells["name"], UiStyle.SENSOR_TEAL if focused else UiStyle.PLACARD_WHITE)
	_pulse.source = _rows[crew_id]["heart"]


func _on_hud_visibility_changed(shown: bool) -> void:
	visible = shown


func _set_color(target: Label, ink: Color) -> void:
	if target.get_theme_color("font_color") != ink:
		target.add_theme_color_override("font_color", ink)


func _instrument(parent: VBoxContainer, inset: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := UiStyle.panel_box()
	style.bg_color = Color(UiStyle.INSTRUMENT_BLACK, 0.92)
	style.set_content_margin_all(14)
	style.content_margin_left = inset
	style.content_margin_right = inset
	style.shadow_size = 8
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _make_row_style(focused: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.FOCUS_FILL if focused else Color.TRANSPARENT
	box.border_color = UiStyle.SENSOR_TEAL
	box.border_width_left = UiStyle.FOCUS_BAR_WIDTH if focused else 0
	box.content_margin_left = INSET
	box.content_margin_right = INSET
	box.content_margin_top = ROW_Y
	box.content_margin_bottom = ROW_Y
	return box


func _make_key_style(focused: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.SENSOR_TEAL if focused else Color.TRANSPARENT
	box.border_color = UiStyle.SENSOR_TEAL if focused else Color(SECONDARY, 0.5)
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	return box


func _heading(text: String, ink: Color = UiStyle.SENSOR_TEAL) -> Label:
	var label := UiStyle.label(text.to_upper(), UiStyle.FONT_HUD_STRONG, UiStyle.SIZE_LABEL, ink)
	label.add_theme_font_override("font", _heading_font)
	return label


func _padded_line(parent: VBoxContainer) -> HBoxContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", INSET)
	margin.add_theme_constant_override("margin_right", INSET)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := _line(0)
	margin.add_child(line)
	parent.add_child(margin)
	return line


func _line(gap: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", gap)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _column(gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return column
