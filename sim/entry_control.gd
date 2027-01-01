extends RefCounted
## A time-compressed bank-steering exercise. Distance is the simulated crossrange
## miss, in km. Speed and altitude are cues for the exercise, not flight telemetry.
const DURATION := 18.0
const ZONE := 5.0
const SPAN := 25.0
var elapsed: float
var bank: float
var offset: float
var drift: float
var steady: float
var phase: float
var firing: bool
var complete: bool
var score: int


func _init(variation: float = 0.0) -> void:
	phase = variation
	offset = 8.0 if cos(phase) >= 0.0 else -8.0


func progress() -> float:
	return clampf(elapsed/DURATION,0.0,1.0)


func step(delta: float, axis: float) -> void:
	if not firing or complete:
		return
	var remaining: float = delta
	while remaining > 0.00001:
		var dt: float = minf(remaining,1.0/120.0)
		remaining -= dt
		elapsed += dt
		# Roll servos slew to the command. Lift deflects the ground track and
		# progressively loses authority as the vehicle slows near chute deploy.
		var authority: float = 1.0 - 0.52*smoothstep(0.7,1.0,progress())
		var disturbance: float = 5.5*sin(elapsed*1.32+phase) + 3.5*cos(elapsed*0.68+phase) + 2.1
		bank = move_toward(bank,clampf(axis,-1,1),dt*2.9)
		drift += (sin(bank*1.13)*21.0*authority + disturbance - 1.67*drift)*dt
		offset = clampf(offset+drift*dt,-SPAN,SPAN)
		if absf(offset) >= SPAN and drift*offset>0:
			drift = 0
		if absf(offset) <= ZONE:
			steady += dt
		if elapsed >= DURATION-0.00001:
			elapsed = DURATION
			complete = true
			firing = false
			var accuracy: float = 1.0-smoothstep(1.0,ZONE*2.5,absf(offset))
			score = roundi(65.0*minf(steady/(DURATION-1.5),1.0)+35.0*accuracy)
			break
