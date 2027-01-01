extends SceneTree
## Integration coverage for the real main scene, including shortcuts and pointer hit testing.
## godot --headless --path . --script res://tests/play_mission.gd
const Pilot := preload("res://sim/flight_control.gd")
var director: Node
var stage: CanvasLayer
var game: Node
var main: Node
var checks: int
var failures: int


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	director = root.get_node("Director")
	# Test flights must never overwrite a player's scores.
	director.record_file = ""
	director.records.clear()
	director.best_run = 0
	game = root.get_node("Game")
	create_timer(30).timeout.connect(quit.bind(2))
	run.call_deferred()


func expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL    ",message)


func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)


func click(point: Vector2) -> void:
	point += stage._frame.global_position
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)


func run() -> void:
	await process_frame
	await process_frame
	stage = get_first_node_in_group("stage_card")
	_mission()
	_challenge()
	# GDScript aborts the current function on runtime errors. Treat a truncated run as a failure.
	expect(checks >= 91, "Finished the crew tasks, debrief and challenge")
	print("Mission integration: %d checks, %d failures" % [checks,failures])
	# Allow the mixer to release queued voices before tearing down the audio server.
	main.queue_free()
	await create_timer(0.35).timeout
	quit(1 if failures>0 else 0)


func _mission() -> void:
	director._process(20.0)
	expect(director.phase=="intro","Menu waits for a pilot")
	click(Vector2(1510,79))
	expect(director.phase=="inspect","3D viewer opens")
	key(KEY_4)
	expect(stage.task._part==3,"Jump to the damaged bay")
	key(KEY_SPACE)
	expect(stage.task._intact,"Viewer can show the original panel")
	key(KEY_ESCAPE)
	expect(director.phase=="intro" and stage.launch.page=="title","Return from 3D viewer")
	click(Vector2(200,780))
	expect(stage.launch.page=="training","Open flight training with a mouse")
	click(Vector2(1660,540))
	expect(director.phase=="task","Pick the scrubber bench")
	key(KEY_4)
	expect(stage.task.mistakes==1,"Wrong item shows a hint and costs points")
	for code: Key in [KEY_3,KEY_6,KEY_2,KEY_5,KEY_1,KEY_4]:
		key(code)
	expect(stage.task._step==6,"Keyboard assembly")
	key(KEY_ENTER)
	expect(director.records.get(2)==90 and stage.launch.page=="training","Training remembers the exercise score")
	key(KEY_ESCAPE)
	expect(stage.launch.page=="title","Back from training")
	click(Vector2(230,645))
	expect(director.phase=="cutscene","Begin mission")
	for i in 5:
		expect(director.phase=="cutscene" and director.event_index==i,"Scene %d" % i)
		key(KEY_SPACE)
		expect(director.phase=="poll","Decision %d" % i)
		click(Vector2(1310 if i==1 else 400,510))
		expect(director.phase=="hold","Select by pointer")
		key(KEY_SPACE)
		if i==3:
			expect(director.phase=="timeskip","Course correction waits until its actual GET")
			key(KEY_SPACE)
			key(KEY_N)
		expect(director.phase=="task" and stage.task!=null,"Hands-on station %d" % i)
		var task: Node = stage.task
		key(KEY_P)
		expect(paused,"Can pause task")
		key(KEY_SPACE)
		expect(not paused,"Resume returns to task")
		match i:
			0,4:
				var solution: Array = [-1,0,1,1,0,-1] if i==0 else [-1,0,-1,1,-1,0,-1,1]
				for j in solution.size():
					click(Vector2(1218+96*solution[j],task._row_y(j)))
				expect(task._solved,"Balance all circuits")
				key(KEY_ENTER)
			1:
				key(KEY_SPACE)
				expect(not task.model.firing,"Interlock prevents ignition at zero throttle")
				click(Vector2(1472,585))
				expect(task.model.aligned(),"Single click sets the throttle")
				click(Vector2(280,560))
				expect(task.model.aligned(),"Clicking the spacecraft leaves throttle alone")
				key(KEY_SPACE)
				expect(task.model.firing,"Ignite at 40 percent")
				task.model.step(4.0,Vector2.ZERO)
				task.model.step(10.0,Vector2.ZERO,1)
				key(KEY_SPACE)
				expect(task.model.score>=95,"Throttle change and timely cutoff")
				task.retry()
				expect(not task.model.complete and task.model.elapsed==0.0,"Retry resets clock")
				click(Vector2(1670,80))
			2:
				for slot in [2,5,1,4,0,3]:
					click(task._tile(slot).get_center())
				expect(task._step==6,"Mouse assembly")
				click(Vector2(1500,935))
			3:
				expect(not task.model.ignite(),"Sight interlock")
				task.model.angle=Vector2.ZERO
				key(KEY_SPACE)
				for tick in 840:
					var pilot: Pilot = task.model
					pilot.step(1.0/60.0,-pilot.angle*44.0-pilot.velocity*5.0)
				key(KEY_SPACE)
				expect(task.model.score>95 and task.model.complete,"Corrected course with counterthrust")
				key(KEY_SPACE)
		expect(stage.task==null and director.task_scores.has(i),"Station closes and records score")
		if i==1:
			expect(director.phase=="cutscene","Fast return moves the jettison")
			director.skip()
		if i<4:
			expect(director.phase=="timeskip","Coast after task")
			if i!=3:
				director.skip()
			if i==0:
				key(KEY_C)
				expect(get_first_node_in_group("cabin").camera.preset=="co2_panel","Cycle camera")
				key(KEY_TAB)
				expect(paused and director.flight_map,"Map pauses clock")
				key(KEY_TAB)
				expect(not paused and not director.flight_map,"Return from map")
			director.skip_coast()
	expect(director.phase=="reentry","Last task enters reentry")
	key(KEY_SPACE)
	key(KEY_ENTER)
	expect(director.phase=="scorecard" and stage.debrief.shown==9,"Debrief reveals all nine comparisons")
	expect(is_equal_approx(game.state.time.current_get,119.0),"Fast-return landing time")
	click(Vector2(1550,954))
	expect(director.phase=="intro" and director.task_scores.is_empty(),"Fresh mission with training record retained")
	director.hands_on=false
	director.jump_to_state("e1_poll")
	director.choose("a")
	director.finish_choice_hold()
	expect(director.phase=="timeskip","Presenter mode bypasses crew tasks")
	director.hands_on=true
	director.jump_to_state("e4_timeskip")
	director.skip()
	game.seek(105.31)
	director._process(0.1)
	expect(director.phase=="task" and stage.task.sight,"Coasting automatically triggers the correction")
	director.restart_now()
	expect(director.phase=="intro" and get_first_node_in_group("cabin").camera.is_processing(),"Restart cleans up the optical view")


func _challenge() -> void:
	click(Vector2(220,730))
	expect(director.challenge and director.phase=="task","Start directly in a challenge")
	for i in 6:
		var task: Node = stage.task
		expect(director.challenge_scores.size()==i,"Direct transition to task %d" % i)
		if i in [0,4]:
			# Enumerate subsets to prove both randomized boards are actually winnable.
			var solutions: int = 0
			for mask in (1 << task._rows.size()):
				var draw: int = 0
				for row in task._rows.size():
					if task._rows[row][2] and mask & (1 << row):
						draw += task._rows[row][1]
				if draw == task._capacity[0]:
					solutions += 1
					for row in task._rows.size():
						var side: int = -1 if mask & (1 << row) else 1
						click(Vector2(1218+96*(side if task._rows[row][2] else 0),task._row_y(row)))
					break
			expect(solutions>0 and task._solved,"Shuffled circuits have a legal assignment")
			key(KEY_ENTER)
		elif i==2:
			for part in 6:
				click(task._tile(task._tray.find(part)).get_center())
			expect(task._step==6,"Shuffled parts can be assembled")
			key(KEY_ENTER)
		else:
			click(Vector2(1660,80))
	expect(stage.launch.page=="results" and not director.challenge,"Challenge ends at flight report")
	expect(director.best_run==300 and director.new_best,"Skipped tasks score zero")
	click(Vector2(1710,948))
	expect(director.challenge and director.challenge_scores.is_empty(),"Fly again clears only this run")
	director.restart_now()
	director.practice(3)
	director.jump_to_state("e2_poll")
	expect(not director.training and not director.challenge,"Jump exits practice cleanly")
	director.jump_to_state("reentry")
	director._start_plasma()
	expect(director.phase=="task" and not stage.task.practice,"Reentry leads into bank controls")
	var entry: Node = stage.task
	key(KEY_SPACE)
	for i in 1081:
		entry.model.step(1.0/60.0,clampf(-0.25*entry.model.offset-0.17*entry.model.drift,-1,1))
	expect(entry.model.complete and entry.model.score>=90,"Entry can reach the recovery zone")
	key(KEY_SPACE)
	expect(director.phase=="reentry" and director._radio_blackout and director.task_scores.has(5),"Entry hands off to blackout")
	director.restart_now()
