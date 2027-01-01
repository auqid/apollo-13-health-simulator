extends RefCounted
## Two short skills tests. Educational controls and tolerances, separate from history and vitals.
const Tuning := preload("res://sim/tuning.gd")
const DURATION := 14.0
const THROTTLE_LIMIT := 0.07
const SIGHT_LIMIT := 0.028
const GIMBAL_LIMIT := 0.095
const MAX_STEP := 1.0/120.0

var sight: bool
var angle := Vector2.ZERO
var velocity := Vector2.ZERO
var throttle: float = 0.0
var elapsed: float = 0.0
var steady: float = 0.0
var firing: bool = false
var complete: bool = false
var score: int = 0
var cutoff_error: float = 0.0
var phase_offset: float
var trace := PackedFloat32Array()


func _init(use_sight: bool, offset: float = 0.0) -> void:
	sight = use_sight
	phase_offset = offset
	angle = Vector2(0.055,-0.038).rotated(offset)
	throttle = 0.0


func target() -> float:
	# A shortened training profile with the two settings heard on the flight recording.
	return 0.40 if elapsed < 4.0 else 1.0


func aligned() -> bool:
	return angle.length() <= SIGHT_LIMIT if sight else absf(throttle-target()) <= THROTTLE_LIMIT


func ignite() -> bool:
	if firing or complete or not aligned():
		return false
	firing = true
	return true


func step(delta: float, stick: Vector2, lever: float = -1.0) -> void:
	if complete:
		return
	var left: float = delta
	while left > 0.00001 and not complete:
		var dt: float = minf(left,MAX_STEP)
		left -= dt
		if sight:
			# Damped angular velocity from attitude jets plus a small off-axis disturbance.
			var t: float = elapsed+phase_offset
			var drift := Vector2(sin(1.6*t+0.5)+0.4, cos(t*1.27+1.4)-0.2) if firing else Vector2.ZERO
			velocity += (stick.limit_length(1.0)*0.39 + drift*0.089 - velocity*3.7)*dt
			angle += velocity*dt
			if angle.length() > GIMBAL_LIMIT:
				angle = angle.limit_length(GIMBAL_LIMIT)
				velocity -= angle.normalized()*maxf(0.0,velocity.dot(angle.normalized()))
		else:
			throttle = move_toward(throttle,lever,1.8*dt) if lever >= 0 else clampf(throttle-stick.y*dt*0.62,0.0,1.0)
		if not firing:
			continue
		if elapsed < DURATION and aligned():
			steady += minf(dt,DURATION-elapsed)
		elapsed += dt
		if elapsed*10.0 > trace.size() and elapsed <= DURATION:
			trace.append(angle.length()/SIGHT_LIMIT if sight else absf(throttle-target())/THROTTLE_LIMIT)
		if elapsed >= DURATION+2.0:
			cut()


func cut() -> void:
	if not firing:
		return
	complete = true
	firing = false
	cutoff_error = elapsed-DURATION
	score = roundi(100.0*clampf(steady/DURATION,0.0,1.0)*(1.0-0.36*clampf(absf(cutoff_error)/2.0,0.0,1.0)))
