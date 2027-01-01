extends RefCounted
## The two HUD plots use different clocks. The pulse strip runs in real seconds, while
## the decision plot advances only when the mission clock moves.

const UiStyle := preload("res://scenes/ui/ui_style.gd")
const HeartIcon := preload("res://scenes/ui/heart_icon.gd")


class PulseStrip extends Control:
	## A stylised single lead, with the R peak at the moment the selected heart beats.
	## The shape is illustrative. Only the rate is measured by the simulation.
	const SPAN_S := 2.25
	const SAMPLES := 256
	var source: HeartIcon
	var _points := PackedVector2Array()
	var _colors := PackedColorArray()


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(210, 36)
		_points.resize(SAMPLES)
		_colors.resize(SAMPLES)


	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()


	func _draw() -> void:
		if source == null:
			return
		var period: float = 60.0 / maxf(source.bpm, 1.0)
		for i in SAMPLES:
			var u: float = float(i) / float(SAMPLES - 1)
			var t: float = fposmod(source.phase * period + (u - 1.0) * SPAN_S + 0.2, period) - 0.2
			var y: float = 0.11 * _peak(t + 0.145, 0.029) - 0.17 * _peak(t + 0.032, 0.011)
			y += _peak(t, 0.012) - 0.36 * _peak(t - 0.034, 0.014) + 0.24 * _peak(t - 0.175, 0.044)
			_points[i] = Vector2(u * size.x, size.y * (0.68 - y * 0.62))
			_colors[i] = Color(source.color, 0.18 + 0.82 * u)
		draw_polyline_colors(_points, _colors, 2.0, true)
		draw_circle(_points[-1], 3.0, source.color, true, -1.0, true)


	func _peak(t: float, width: float) -> float:
		return exp(-0.5 * t * t / (width * width))


class History extends Control:
	## (mission time, sensor value) observed since the last decision. Retain the
	## whole interval when resampling so a long coast still fits on the plot.
	const MAX_SAMPLES := 512
	const MIN_SPAN_H := 0.25
	const INSET := 6.0
	var _samples := PackedVector2Array()
	var _ink: Color = UiStyle.SENSOR_TEAL


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = 60


	func reset() -> void:
		_samples.clear()
		queue_redraw()


	func observe(get_h: float, value: float, ink: Color) -> void:
		var sample := Vector2(get_h, value)
		if not _samples.is_empty() and sample == _samples[-1] and _ink == ink:
			return
		_ink = ink
		if not _samples.is_empty() and sample.x <= _samples[-1].x:
			if sample.x < _samples[-1].x:
				_samples.clear()
			else:
				_samples.resize(_samples.size() - 1)
		if _samples.size() >= MAX_SAMPLES:
			for i in range(0, MAX_SAMPLES, 2):
				_samples[i >> 1] = _samples[i]
			_samples.resize(MAX_SAMPLES >> 1)
		_samples.append(sample)
		queue_redraw()


	func _draw() -> void:
		if _samples.is_empty():
			return
		var extent: Vector2 = size - 2.0 * Vector2.ONE * INSET
		var low: float = _samples[0].y
		var high: float = low
		for sample in _samples:
			low = minf(low, sample.y)
			high = maxf(high, sample.y)
		var span_h: float = maxf(MIN_SPAN_H, _samples[-1].x - _samples[0].x)
		var span_y: float = maxf(1.0, high - low)
		var middle: float = 0.5 * (low + high)
		var plot := PackedVector2Array()
		for sample in _samples:
			var u: float = (sample.x - _samples[0].x) / span_h
			var v: float = 0.5 - (sample.y - middle) / span_y
			plot.append(Vector2(INSET, INSET) + extent * Vector2(u, v))
		for i in 3:
			var y: float = INSET + i * extent.y * 0.5
			draw_dashed_line(Vector2(INSET, y), Vector2(size.x - INSET, y), UiStyle.PANEL_LINE, 1.0, 4.0)
		if plot.size() >= 2:
			draw_polyline(plot, _ink, 2.5, true)
		draw_circle(plot[-1], 6.0, Color(_ink, 0.25), true, -1.0, true)
		draw_circle(plot[-1], 3.5, _ink, true, -1.0, true)
