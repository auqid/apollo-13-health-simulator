extends Control
## Original oblique drawing of one "mailbox". Local x and y span the perforated
## face. Depth runs from the cabin inlet at z=0 to the card and bag at z=1.
## Layout reference: NASA AS13-62-8929 and Apollo 13 mission operations report,
## https://www.nasa.gov/wp-content/uploads/static/history/alsj/a13/A13_MissionOpReport.pdf#page=128

const UI := preload("res://scenes/ui/flight_ui.gd")
const BASE := Vector2(-300, -102)
const ACROSS := Vector2(254, 86)
const DOWN := Vector2(0, 302)
const DEPTH := Vector2(158, -108)
const CYAN := Color("#96cbe4")
const DARK := Color("#0a1824")
const METAL := Color("#93a9bb")
const RIM := Color("#d2e1e8")
const CARD := Color("#e8ce92")
const RED := Color("#cf5644")

var _step: int = 0
var _time: float = 0.0
var _snap: float = 1.0
var _offset := Vector2.ZERO
var _part: int


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func assemble(count: int) -> void:
	_snap = 0.0 if count > _step else 1.0
	_step = count
	set_process(_snap < 1.0 or count == 6)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_snap = minf(1.0, _snap + delta * 3.6)
	set_process(_snap < 1.0 or _step == 6)
	queue_redraw()


func _draw() -> void:
	_begin(1, Vector2(56, -38))
	_arch()
	_begin(5, Vector2(64, 16))
	_hose()
	_begin(0, Vector2(-22, 18))
	_cartridge()
	_begin(2, Vector2(-46, 32))
	_plug()
	_begin(3, Vector2(28, -24))
	_bag()
	_begin(4, Vector2(-14, 10))
	_straps()
	draw_set_transform(Vector2.ZERO)
	_label(Vector2(-448,-274), _p(0.18,0,0.47), "LiOH FILTER", 0)
	_label(Vector2(282,-274), _p(0.84,0.16,1.6), "CARD ARCH", 1)
	_label(Vector2(-448,261), _p(0.5,0.5), "BYPASS", 2)
	_label(Vector2(286,261), Vector2(360,142), "SUIT LOOP", 5)
	if _step == 6:
		_airflow()


func _begin(part: int, lift: Vector2) -> void:
	_part = part
	var progress: float = _snap if part == _step - 1 else float(part < _step)
	_offset = lift * pow(1.0 - progress, 3.0)
	draw_set_transform(_offset)


func _p(x: float, y: float, z: float = 0.0) -> Vector2:
	return BASE + ACROSS * x + DOWN * y + DEPTH * z


func _ink(color: Color, fill: bool = false) -> Color:
	if _part < _step:
		return color
	var active: bool = _part == _step
	if fill:
		return color.lerp(UI.ORANGE, 0.5) * Color(1,1,1,0.45) if active else Color(CYAN,0.035)
	return Color(UI.ORANGE, color.a) if active else Color(CYAN, color.a * 0.38)


func _line(points: PackedVector2Array, color: Color, width: float = 2.0) -> void:
	draw_polyline(points, _ink(color), width, true)


func _panel(points: PackedVector2Array, fill: Color, edge: Color = RIM, width: float = 2.0) -> void:
	draw_colored_polygon(points, _ink(fill, true))
	points.append(points[0])
	_line(points, edge, width)


func _cartridge() -> void:
	_panel([_p(0,0),_p(0,0,1),_p(1,0,1),_p(1,0)], METAL, RIM, 3)
	_panel([_p(1,0),_p(1,0,1),_p(1,1,1),_p(1,1)], Color("#44596b"), RIM, 3)
	for z: float in [0.035,0.09,0.84,0.94]:
		_line([_p(0,0,z),_p(1,0,z),_p(1,1,z)], Color("#273847"),4)
		_line([_p(0,0,z+0.012),_p(1,0,z+0.012),_p(1,1,z+0.012)],RIM)
	for i in 8:
		var y: float = 0.1 + i * 0.055
		_line([_p(1,y,0.19),_p(1,y,0.73)], Color("#243746"),5)
		_line([_p(1,y+0.008,0.19),_p(1,y+0.008,0.73)], METAL,1.6)
	_panel([_p(1,0.62,0.18),_p(1,0.62,0.74),_p(1,0.87,0.74),_p(1,0.87,0.18)], RIM)
	for i in 6:
		var y: float = 0.65 + i * 0.034
		_line([_p(1,y,0.23),_p(1,y,0.66 if i%3 != 0 else 0.45)], DARK,3)
	_panel([_p(0,0),_p(1,0),_p(1,1),_p(0,1)], METAL.lightened(0.2), RIM,3)
	for margin: float in [0.018,0.036]:
		_line([_p(margin,margin),_p(1-margin,margin),_p(1-margin,1-margin),
			_p(margin,1-margin),_p(margin,margin)], Color("#3f5261"),1.6)
	for u: int in 2:
		for v: int in 2:
			var corner: Vector2 = _p(0.066 + u * 0.45,0.066 + v * 0.45)
			var w: Vector2 = ACROSS * 0.418
			var h: Vector2 = DOWN * 0.418
			_panel([corner,corner+w,corner+w+h,corner+h], DARK, Color("#536778"),3)
			# Woven metal screens, intentionally coarser than a photographic mesh.
			for i in range(1,12):
				var t: float = float(i)/12.0
				_line([corner+w*t,corner+w*t+h],Color(METAL,0.86),1.6)
				_line([corner+h*t,corner+h*t+w],Color(RIM,0.8),1.6)
	_panel([_p(0.5,0.31),_p(0.69,0.5),_p(0.5,0.69),_p(0.31,0.5)],METAL)
	draw_circle(_p(0.5,0.5), 27, DARK, true,-1,true)
	draw_circle(_p(0.5,0.5), 28, _ink(RIM),false,3,true)


func _arch() -> void:
	var far := PackedVector2Array()
	var near := PackedVector2Array()
	for i in 33:
		var a: float = i * PI / 32.0
		var y: float = (1.0 - cos(a))*0.5
		var z: float = 1.0 + sin(a)*0.72
		far.append(_p(0.04,y,z))
		near.append(_p(0.96,y,z))
	# The visible end of the arch opens toward the hose.
	_panel(near, Color("#293440"), CARD)
	for i in 10:
		var cover := PackedVector2Array([far[i],near[i],near[i+1],far[i+1]])
		draw_colored_polygon(cover, _ink(CARD.darkened(i * 0.025),true))
		_line([far[i],far[i+1]],CARD)
		if i in [2,3,6,7,8]:
			_line([far[i].lerp(near[i],0.1),far[i].lerp(near[i],0.83)],Color("#685736"),2.5)
	_line([far[10],near[10]],CARD)
	_line(near,CARD,5)
	_line([near[0],near[-1]],CARD,3)


func _plug() -> void:
	var center: Vector2 = _p(0.5,0.5)
	draw_circle(center, 24, _ink(Color("#f0eada"),true),true,-1,true)
	draw_circle(center, 26, _ink(RIM),false,2,true)
	for i in 4:
		var x: Vector2 = Vector2.RIGHT.rotated(i * PI * 0.5)
		var y: Vector2 = x.orthogonal()
		_line([center + x * 20,center + x * 6 + y * 9,center + y * 6],Color("#817869"),2)


func _bag() -> void:
	var shell := PackedVector2Array([_p(0,0,0.12),Vector2(-126,-224),Vector2(-86,-218),
		Vector2(-36,-288),Vector2(45,-263),Vector2(165,-211),Vector2(247,-174),
		Vector2(236,-82),Vector2(254,-53),Vector2(248,11),Vector2(217,57),
		Vector2(126,190),_p(1,1,0.12),_p(1,0,0.12)])
	_panel(shell,Color("#94cbe842"),CYAN,2.4)
	var wrinkles := PackedVector2Array([_p(0.33,0,0.12),Vector2(-70,-150),_p(0.65,0,0.12),
		Vector2(95,-140),Vector2(183,-115),Vector2(151,-64),Vector2(103,-33),
		Vector2(95,71),Vector2(110,144),Vector2(81,172),_p(1,0.9,0.22)])
	for i in range(1,11):
		var a: Vector2 = shell[i]
		var b: Vector2 = wrinkles[i]
		_line([a,b],Color(CYAN,0.7),2)
		draw_colored_polygon([a,b,shell[i+1].lerp(b,0.65)], _ink(Color("#d7f2ff26"),true))
	_line([Vector2(229,-178),Vector2(218,-85),Vector2(230,-48)],RIM,3)


func _straps() -> void:
	for t: float in [0.28,0.72]:
		var across := PackedVector2Array([_p(0,t),_p(1,t),_p(1,t,0.55)])
		var over := PackedVector2Array([_p(t,0,0.55),_p(t,0),_p(t,1)])
		for band: PackedVector2Array in [across,over]:
			_line(band, Color("#19263466"),23)
			_line(band, Color("#cdd3d9cf"),19)
			_line(band, Color("#fcfcfd55"),3)
	for z: float in [0.19,0.44]:
		_line([_p(0,0,z),_p(1,0,z),_p(1,1,z)], Color("#8f99a8dc"),24)
		_line([_p(0,0,z-0.062),_p(1,0,z-0.062),_p(1,1,z-0.062)], Color("#d5dce2b0"),2)


func _hose() -> void:
	var path := PackedVector2Array()
	var a := Vector2(146,-26)
	var b := Vector2(475,-42)
	var c := Vector2(300,170)
	var d := Vector2(449,172)
	for i in 49:
		path.append(a.bezier_interpolate(b,c,d,float(i)/48.0))
	if _part >= _step:
		_line(path,Color(CYAN,0.12),56)
	else:
		draw_polyline(path, Color("#7b8994"),58,true)
		draw_polyline(path, RIM,50,true)
	for i in path.size()-1:
		var axis: Vector2 = (path[i+1]-path[i]).normalized()
		draw_arc(path[i],29,axis.angle()-PI*0.5,axis.angle()+PI*0.5,16,_ink(Color("#657b89")),2,true)
	_panel([a+Vector2(-10,-32),a+Vector2(52,-32),a+Vector2(52,32),a+Vector2(-10,32)],RED)
	_panel([a+Vector2(54,-38),a+Vector2(90,-38),a+Vector2(90,38),a+Vector2(54,38)],METAL)
	_panel([d+Vector2(-30,-33),d+Vector2(12,-33),d+Vector2(12,33),d+Vector2(-30,33)],METAL)
	_line([d+Vector2(-20,-34),d+Vector2(-20,34)],RIM,5)


func _label(at: Vector2, target: Vector2, text: String, index: int) -> void:
	var tint: Color = UI.ORANGE if _step == index else UI.TEAL if _step > index else UI.DIM
	var start: Vector2 = at + Vector2(0,22)
	var elbow: Vector2 = start + Vector2(120 if at.x<0 else -40,0)
	draw_polyline([start if at.x < 0 else start+Vector2(150,0),elbow,target],Color(tint,0.62),1.8,true)
	draw_circle(target,4,tint,true,-1,true)
	UI.words(self,at,text,21,tint,UI.BOLD,2)


func _airflow() -> void:
	for i in 5:
		var f: float = fmod(_time * 0.6 + float(i)/5.0,1.0)
		var pt := Vector2(-439,114).lerp(Vector2(-242,0),f)
		var c := Color(UI.TEAL, sin(f*PI))
		draw_polyline([pt+Vector2(-13,-3),pt,pt+Vector2(-4,13)],c,4,true)
		var outlet: Vector2 = Vector2(153,-26).bezier_interpolate(Vector2(475,-42),Vector2(300,170),Vector2(449,172),f)
		draw_circle(outlet,6,Color(DARK,c.a),true,-1,true)
		draw_circle(outlet,4,c,true,-1,true)


## Small standalone drawings for the six inventory slots and the object under the cursor.
static func thumbnail(c: CanvasItem, part: int, center: Vector2, scale_factor: float) -> void:
	c.draw_set_transform(center,0.0,Vector2.ONE * scale_factor)
	match part:
		0:
			c.draw_colored_polygon([Vector2(-53,-22),Vector2(-11,-44),Vector2(56,-33),Vector2(14,-11)],RIM)
			c.draw_colored_polygon([Vector2(14,-11),Vector2(56,-33),Vector2(56,21),Vector2(14,44)],METAL)
			c.draw_colored_polygon([Vector2(-53,-22),Vector2(14,-11),Vector2(14,44),Vector2(-53,33)],Color("#bacbd4"))
			for i in 8:
				var y: float = -4+i*4.5
				c.draw_line(Vector2(19,y),Vector2(51,y-17),DARK,1.6,true)
				var x: float = -46 + i*7.5
				c.draw_line(Vector2(x,-16+i*1.26),Vector2(x,29+i*1.26),DARK,3,true)
			c.draw_line(Vector2(-53,6),Vector2(13,17),RIM,6,true)
			c.draw_circle(Vector2(-20,11),10,RIM,true,-1,true)
			c.draw_circle(Vector2(-20,11),6,DARK,true,-1,true)
		1:
			c.draw_set_transform(center,-0.16,Vector2.ONE*scale_factor)
			c.draw_rect(Rect2(-53,-33,106,66),CARD)
			c.draw_rect(Rect2(-54,-34,108,68),RIM,false,2)
			for i in 6:
				c.draw_circle(Vector2(-44,-24+i*10),2.5,DARK,true,-1,true)
				c.draw_rect(Rect2(-32,-25+i*9,65 if i%3 else 40,4 if not i else 2),DARK)
			c.draw_rect(Rect2(20,20,26,7),RED)
		2:
			for i in 3:
				var y: float = 13-i*13
				c.draw_colored_polygon([Vector2(-57,y),Vector2(-30,y-18),Vector2(18,y-13),
					Vector2(18,y+12),Vector2(-57,y+10)],METAL if i%2 else RIM)
				c.draw_line(Vector2(-50,y+2),Vector2(-50,y+8),DARK,3,true)
			c.draw_polyline([Vector2(44,-35),Vector2(44,11),Vector2(19,28)],Color("#e9e4d5"),27,true)
			c.draw_circle(Vector2(19,28),13.5,Color("#e9e4d5"),true,-1,true)
			for y in [-32,-25]:
				c.draw_line(Vector2(30,y),Vector2(58,y),RED,3,true)
		3:
			var bag := PackedVector2Array([Vector2(-53,-33),Vector2(-9,-28),Vector2(41,-39),
				Vector2(36,-10),Vector2(50,36),Vector2(0,30),Vector2(-45,39),Vector2(-41,10),Vector2(-53,-33)])
			c.draw_colored_polygon(bag.slice(0,-1),Color(CYAN,0.38))
			c.draw_polyline(bag,CYAN,2.5,true)
			for i in 4:
				var a: Vector2 = bag[i*2]
				c.draw_colored_polygon([a,Vector2(a.x*0.32,a.y*0.4),bag[i*2+1]],Color(CYAN,0.45))
			c.draw_polyline([Vector2(-50,-26),Vector2(-9,-21),Vector2(38,-32)],RIM,2,true)
		4:
			for i in 2:
				c.draw_set_transform(center+Vector2(0,20-i*29)*scale_factor,0.0,Vector2(1,0.5)*scale_factor)
				c.draw_circle(Vector2.ZERO,48,METAL if not i else RIM,true,-1,true)
				if not i:
					c.draw_rect(Rect2(-48,-58,96,58),METAL)
					c.draw_rect(Rect2(-30,-58,11,54),Color(RIM,0.65))
			c.draw_circle(Vector2.ZERO,30,Color("#8e7348"),true,-1,true)
			c.draw_circle(Vector2(0,5),24,DARK,true,-1,true)
			c.draw_circle(Vector2.ZERO,32,Color.WHITE,false,2,true)
		5:
			var a := Vector2(-49,26)
			var z := Vector2(50,24)
			var points := PackedVector2Array()
			for i in 22:
				points.append(a.bezier_interpolate(Vector2(-44,-57),Vector2(44,-57),z,float(i)/21.0))
			c.draw_polyline(points,RIM,24,true)
			for i in 21:
				var axis: Vector2 = (points[i+1]-points[i]).normalized().orthogonal()
				c.draw_line(points[i]-axis*12,points[i]+axis*12,METAL,3,true)
			c.draw_rect(Rect2(-65,12,32,22),RED)
			c.draw_rect(Rect2(34,10,32,22),METAL)
			for x in [-65,34]:
				c.draw_rect(Rect2(x,12,32,5),RIM)
	c.draw_set_transform(Vector2.ZERO)
