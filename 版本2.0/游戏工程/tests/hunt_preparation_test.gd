extends SceneTree
const State = preload("res://scripts/hunt_preparation.gd")
var checks = 0
var failures = 0
var path = "user://hunt_test_%s.json" % Time.get_ticks_usec()
var visual = false
func _initialize(): run.call_deferred()
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func key(code):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = InputEventKey.new()
	e.physical_keycode = code
	Input.parse_input_event(e)
	await process_frame
func put(room,at):
	room.player.position = at
	await physics_frame
	await physics_frame
func photo(name):
	if not visual: return
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/hunt_prep_"+name+".png") == OK,"capture "+name)
func prior_tasks(room):
	room.quest.interact("desk")
	room.quest.interact("bookshelf1")
	room.quest.choose("solo")
	room.quest.interact("desk")
	room.quest.interact("sibylla")
	room.course.activate()
	room.course.enter()
	for t in room.CourseState.EVIDENCE: room.course.interact(t)
	room.course.choose("record")
	room.course.interact("notice")
func run():
	visual = "--visual" in OS.get_cmdline_user_args()
	for route in ["forest","road"]:
		var state = State.new()
		check(not state.roster() and not state.take("rope") and not state.confirm(),"locked preparation rejects actions")
		state.activate()
		check(not state.confirm() and not state.take("rope"),"no route means no supplies or confirmation")
		check(state.choose_route(route),"route can be selected")
		check(not state.confirm(),"incomplete plan cannot confirm")
		state.roster()
		var correct = state.required_item()
		var wrong = "ration" if correct == "rope" else "rope"
		check(state.take(wrong) and state.stage == "packing" and not state.confirm(),"wrong resource does not satisfy route")
		check(state.take(correct) and state.stage == "ready","matching resource plus crew unlocks confirmation")
		check(state.take(correct) and state.item == correct,"repeat pickup replaces rather than accumulates")
		state.choose_route("road" if route == "forest" else "forest")
		check(state.stage == "packing","route change rechecks carried resource")
		state.choose_route(route)
		check(state.stage == "ready" and state.confirm(),"confirmed result requires restored readiness")
		check(not state.confirm() and not state.take(wrong) and not state.choose_route(route),"confirmed result cannot be settled or altered again")
		check(State.new().restore(state.serialize()),"completed plan round-trip")
	var invalid = State.new()
	check(not invalid.restore({"stage":"complete","route":"forest","crew":true,"item":"ration"}),"reject confirmed wrong resource")
	var room = load("res://scenes/hunt_preparation.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	check(room.hunt.stage == "locked","new trial begins with original prerequisites")
	prior_tasks(room)
	await process_frame
	# process_frame resumes before node _process, which activates the hook.
	await process_frame
	check(room.hunt.stage == "available","course hook activates preparation")
	await put(room,Vector2(480,450))
	await key(KEY_E)
	check(room.dialog_key == "hunt_route_offer" and room.buttons.get_child_count() == 2,"notice presents route choice")
	await photo("route")
	await key(KEY_ESCAPE)
	check(room.hunt.route == "","cancelling does not choose a route")
	await key(KEY_E)
	await key(KEY_1)
	check(room.hunt.route == "forest","keyboard selects forest route")
	await key(KEY_E)
	await key(KEY_E)
	check(room.dialog_key == "hunt_checklist","unfinished notice explains missing steps")
	await key(KEY_1)
	await put(room,Vector2(752,430))
	await key(KEY_E)
	await create_timer(0.4).timeout
	Input.action_press("move_up")
	await create_timer(1.4).timeout
	Input.action_release("move_up")
	await create_timer(0.5).timeout
	check(room.location == "study","preparation uses real study doorway")
	await put(room,Vector2(450,500))
	await key(KEY_E)
	check(room.dialog_key == "hunt_roster" and room.hunt.crew,"desk records explicit placeholder crew")
	await key(KEY_E)
	await put(room,Vector2(944,350))
	await key(KEY_E)
	check(room.dialog_key == "hunt_supply_offer","physical cabinet offers supplies")
	await photo("cabinet")
	await key(KEY_2)
	check(room.hunt.item == "ration" and room.hunt.stage == "packing","wrong supply remains incomplete in scene")
	await key(KEY_E)
	check(room.save_progress(path),"save incomplete plan with wrong resource")
	var saved = room.snapshot()
	await key(KEY_E)
	await key(KEY_1)
	await key(KEY_E)
	check(room.hunt.item == "rope" and room.hunt.stage == "ready","cabinet exchange makes plan ready")
	check(room.load_progress(path) and room.hunt.item == "ration" and room.hunt.stage == "packing","load restores actual wrong resource and readiness")
	await key(KEY_E)
	await key(KEY_1)
	await key(KEY_E)
	await put(room,Vector2(752,600))
	Input.action_press("move_down")
	await create_timer(1.5).timeout
	Input.action_release("move_down")
	await create_timer(0.4).timeout
	check(room.location == "corridor","ready plan returns through actual door")
	await put(room,Vector2(480,450))
	await key(KEY_E)
	check(room.dialog_key == "hunt_confirm_offer","ready plan gets explicit confirmation")
	await key(KEY_2)
	check(room.hunt.stage == "ready","confirmation can be postponed")
	await key(KEY_E)
	await key(KEY_1)
	check(room.hunt.stage == "complete" and room.location == "corridor","confirm records result without teleporting into nonexistent field")
	await photo("result")
	await key(KEY_E)
	check(room.save_progress(path),"save confirmed plan")
	var complete = room.snapshot()
	var damaged = complete.duplicate(true)
	damaged.hunt.item = "ration"
	check(not room.valid_snapshot(damaged),"save validator rejects impossible confirmation")
	damaged = complete.duplicate(true)
	damaged.course.stage = "reviewed"
	check(not room.valid_snapshot(damaged),"preparation cannot precede course hook")
	room.queue_free()
	await process_frame
	room = load("res://scenes/hunt_preparation.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	check(room.load_progress(path) and room.hunt.stage == "complete" and room.hunt.route == "forest","new scene restores confirmed result")
	await key(KEY_J)
	await process_frame
	await process_frame
	check(room.body.text.contains("讲义缺口仍未处理") and room.body.text.contains("已确认"),"journal retains earlier unresolved consequence alongside new result")
	check(room.panel.position.y >= 100 and room.panel.position.y+room.panel.size.y <= 632 and room.text_scroll.custom_minimum_size.y <= 310,"long combined journal stays on screen with bounded scrolling")
	await photo("journal")
	await key(KEY_J)
	# 兼容旧课程试验，不触及作者的真实存档。
	var old = complete.duplicate(true)
	old.erase("hunt")
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var bytes = FileAccess.get_file_as_string(path)
	check(room.load_progress(path) and room.hunt.stage == "available","old course save unlocks preparation without replay")
	check(FileAccess.get_file_as_string(path) == bytes,"compatibility load preserves old bytes")
	# 实际键盘验证第二条路线以及途中改线。
	await key(KEY_E)
	await key(KEY_2)
	await key(KEY_E)
	check(room.hunt.route == "road","second route is selectable in actual scene")
	room.hunt.roster()
	room.hunt.take("ration")
	await key(KEY_E)
	await key(KEY_1)
	await key(KEY_E)
	check(room.hunt.stage == "complete" and room.hunt.item == "ration","second route confirms its different required resource")
	await key(KEY_F6)
	await key(KEY_1)
	check(room.hunt.stage == "locked" and room.course.stage == "locked" and room.quest.stage == "start","restart resets all three loops without deleting save")
	room.queue_free()
	await process_frame
	for p in [path,path+".tmp",path+".bak"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	print("HUNT PREPARATION: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
