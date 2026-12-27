extends SceneTree
const State = preload("res://scripts/course_state.gd")
var checks = 0
var failures = 0
var file_path = "user://course_test_%s.json" % Time.get_ticks_usec()
var visual = false
func _initialize(): run.call_deferred()
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func settle():
	await physics_frame
	await physics_frame
func key(code):
	var event = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventKey.new()
	event.physical_keycode = code
	Input.parse_input_event(event)
	await process_frame
func put(room,point):
	room.player.position = point
	await settle()
func photo(name):
	if not visual: return
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/course_"+name+".png") == OK,"capture "+name)
func finish_book(room):
	room.quest.interact("desk")
	room.quest.interact("bookshelf1")
	room.quest.choose("solo")
	room.quest.interact("desk")
	room.quest.interact("sibylla")
	room.course.activate()
func run():
	visual = "--visual" in OS.get_cmdline_user_args()
	for choice in ["prepare","record"]:
		var state = State.new()
		check(state.interact("lesson_plan") == "locked" and not state.choose(choice),"book completion gates course")
		state.activate()
		state.enter()
		check(not state.choose(choice),"must inspect before choosing")
		for target in State.EVIDENCE: check(state.interact(target) == target,"inspect "+target)
		state.interact("materials")
		check(state.seen.size() == 3,"repeat evidence does not duplicate")
		check(state.interact("lesson_plan") == "course_offer" and state.choose(choice),"choice requires all three findings")
		check(not state.choose(choice),"cannot choose twice")
		if choice == "prepare":
			check(state.interact("lesson_plan") == "need_spare","cannot complete before physical pickup")
			check(state.interact("materials") == "take_spare" and state.spare,"pickup gives spare")
			check(state.interact("materials") == "already_taken","pickup not repeatable")
			check(state.interact("lesson_plan") == "return_spare" and not state.spare,"delivery consumes carried spare")
		else: check(state.stage == "reviewed" and not state.spare,"recording does not fabricate preparation")
		check(state.interact("notice") == ("brown_prepared" if choice == "prepare" else "brown_recorded"),"future hook reads actual outcome")
		check(State.new().restore(state.serialize()),"course state round-trip")
	var room = load("res://scenes/course_gameplay.tscn").instantiate()
	root.add_child(room)
	await settle()
	check(room.location == "corridor" and room.area.props.size() == 4,"two-door corridor has no hidden room furniture")
	await put(room,Vector2(256,430))
	await key(KEY_E)
	check(room.dialog_key == "locked" and not room.course.door_open,"real classroom door is initially gated")
	await key(KEY_E)
	finish_book(room)
	await process_frame
	check(room.objective_label.text.contains("教室"),"completed archive exposes course objective")
	await key(KEY_E)
	check(room.area.course_door.busy and room.course.door_open,"course door animates independently")
	check(not room.door_open,"opening course door does not open study door")
	await create_timer(0.4).timeout
	Input.action_press("move_up")
	await create_timer(1.4).timeout
	Input.action_release("move_up")
	await create_timer(0.5).timeout
	check(room.location == "classroom" and room.course.stage == "inspecting","actual doorway movement enters independent classroom")
	check(not room.sibylla.visible and room.actor_locations[1] == "study","Sibylla stays in study instead of teleporting")
	check(room.area.props.has("lesson_plan") and not room.area.props.has("fireplace"),"classroom uses its own layout")
	await photo("classroom")
	for spec in [["lesson_plan",Vector2(450,360)],["materials",Vector2(144,330)],["student_work",Vector2(320,480)]]:
		await put(room,spec[1])
		await key(KEY_E)
		check(room.dialog_key == spec[0],"actual E inspects "+spec[0])
		await key(KEY_E)
	await put(room,Vector2(450,360))
	await key(KEY_E)
	check(room.dialog_key == "course_offer" and room.buttons.get_child_count() == 2,"three clues unlock a real two-choice panel")
	await photo("choice")
	await key(KEY_ESCAPE)
	check(room.course.choice == "" and room.course.stage == "inspecting","cancel does not decide for player")
	await key(KEY_E)
	await key(KEY_1)
	check(room.course.stage == "preparing","keyboard choice creates preparation action")
	await key(KEY_E)
	await put(room,Vector2(144,330))
	await key(KEY_E)
	await key(KEY_E)
	check(room.course.spare,"actual material cabinet gives carried spare")
	await put(room,Vector2(450,360))
	check(room.save_progress(file_path),"save classroom plus carried item")
	var saved = room.snapshot()
	await key(KEY_E)
	check(room.course.stage == "reviewed" and not room.course.spare,"teacher desk delivery changes actual result")
	await key(KEY_E)
	await put(room,Vector2(752,600))
	Input.action_press("move_down")
	await create_timer(1.5).timeout
	Input.action_release("move_down")
	await create_timer(0.4).timeout
	check(room.location == "corridor" and room.player.position.x == 256,"classroom returns to its own corridor door")
	check(room.area.course_door.is_open and not room.area.door.is_open,"independent door states persist")
	await put(room,Vector2(480,450))
	await key(KEY_E)
	check(room.dialog_key == "brown_prepared" and room.course.stage == "hunting_hook","corridor hook reacts to completed preparation")
	await photo("hook_prepared")
	await key(KEY_E)
	check(room.load_progress(file_path) and room.location == "classroom","load restores classroom rather than study")
	check(room.snapshot() == saved and room.course.spare,"load restores choice, evidence and carried item")
	var damaged = saved.duplicate(true)
	damaged.course.choice = "record"
	check(not room.valid_snapshot(damaged),"reject inconsistent course choice with preparation state")
	damaged = saved.duplicate(true)
	damaged.quest.stage = "noticed"
	check(not room.valid_snapshot(damaged),"reject classroom save before prerequisite")
	damaged = saved.duplicate(true)
	damaged.quest = []
	check(not room.valid_snapshot(damaged),"malformed prerequisite is safely rejected")
	var old = saved.duplicate(true)
	old.erase("course")
	old.location = "corridor"
	old.position = [752,430]
	var file = FileAccess.open(file_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var old_bytes = FileAccess.get_file_as_string(file_path)
	check(room.load_progress(file_path) and room.course.stage == "available","old completed archive save unlocks course without replay")
	check(FileAccess.get_file_as_string(file_path) == old_bytes,"compatibility load never rewrites old file")
	# 在实际场景中验证第二条路线及后续文本，而非只测状态函数。
	room.load_area("classroom")
	room.actor_locations[0] = "classroom"
	room.course.enter()
	room.update_actors()
	for target in State.EVIDENCE: room.course.interact(target)
	await put(room,Vector2(450,360))
	await key(KEY_E)
	await key(KEY_2)
	check(room.course.stage == "reviewed" and room.course.choice == "record","second key leaves material shortage unresolved")
	await key(KEY_E)
	room.load_area("corridor")
	room.actor_locations[0] = "corridor"
	room.update_actors()
	await put(room,Vector2(480,450))
	await key(KEY_E)
	check(room.dialog_key == "brown_recorded","future message differs for unresolved shortage")
	await photo("hook_recorded")
	await key(KEY_E)
	await key(KEY_J)
	await process_frame
	await process_frame
	check(room.body.text.contains("材料仍有缺口"),"journal preserves unresolved outcome")
	check(room.panel.position.y+room.panel.size.y <= 632,"combined record fits above control hints")
	await photo("journal")
	await key(KEY_J)
	await key(KEY_F6)
	await key(KEY_1)
	check(room.course.stage == "locked" and room.quest.stage == "start" and room.location == "corridor","restart resets both experiments with confirmation")
	room.queue_free()
	await process_frame
	for path in [file_path,file_path+".bak",file_path+".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("COURSE TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures == 0 else 1)
