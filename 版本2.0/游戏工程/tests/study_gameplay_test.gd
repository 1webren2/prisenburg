extends SceneTree

const State = preload("res://scripts/study_loop_state.gd")
var checks = 0
var failures = 0
var save_path = "user://study_loop_test_%s.json" % Time.get_ticks_usec()
var visual = false

func _initialize(): run.call_deferred()
func check(ok: bool,title: String):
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
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
func photograph(name: String):
	if not visual: return
	await process_frame
	# 静止场景或后台窗口可能不再自动绘制；显式完成截图这一帧。
	RenderingServer.force_draw()
	check(get_root().get_texture().get_image().save_png("res://artifacts/gameplay_"+name+".png") == OK,"capture "+name)
func put(room,point: Vector2):
	room.player.position = point
	await settle()
func write_json(path,data):
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
func run():
	visual = "--visual" in OS.get_cmdline_user_args()
	for approach in ["together","solo"]:
		var state = State.new()
		check(state.interact("bookshelf0") == "shelf_early" and state.stage == "start","out-of-order shelf cannot advance")
		check(not state.choose(approach),"choice requires discovering missing record")
		state.interact("desk")
		check(state.interact("sibylla") == "npc_hint" and not state.choose(approach),"NPC gives a hint, not premature choice")
		check(state.interact("bookshelf0") == "shelf_wrong_bookshelf0" and state.stage == "noticed","wrong A-01 shelf does not give record")
		check(state.interact("bookshelf2") == "shelf_wrong_bookshelf2" and state.stage == "noticed","wrong C-03 shelf does not give record")
		check(state.interact("bookshelf1") == "shelf_found" and state.stage == "collected","only B-02 shelf gives correct record")
		check(state.journal().contains("已排除") and state.inspected.size() == 3,"journal retains discovered evidence")
		check(state.interact("sibylla") == "npc_offer" and state.choose(approach),"choice follows collection")
		check(not state.choose(approach),"cannot repeat choice")
		check(state.interact("bookshelf2") == "shelf_repeat" and state.stage == "chosen","repeated collection gives no duplicate")
		check(state.interact("desk") == "desk_"+approach and state.stage == "returned","desk response reflects approach")
		check(state.interact("desk") == "desk_returned" and state.stage == "returned","already filed record is not filed twice")
		check(state.period() == "上午","exploration does not spend time")
		check(state.interact("sibylla") == "npc_complete_"+approach and state.period() == "午后","report changes reaction and period")
		check(state.interact("sibylla") == "npc_repeat_"+approach and state.stage == "complete","later interaction reads completed state")
		var restored = State.new()
		check(restored.restore(state.serialize()) and restored.activity() == state.activity(),"quest and activity serialize together")
	var state = State.new()
	check(not state.restore({"stage":"complete","approach":""}),"reject inconsistent completed quest")
	check(not state.restore({"stage":"unknown","approach":"solo"}),"reject unknown stage")
	check(State.CONTENT.data.status == "experimental_non_canon","temporary text is explicitly non-canon")
	for old_stage in State.STAGES:
		var old_state = State.new()
		var a = "" if old_stage in ["start","noticed"] else "solo"
		check(old_state.restore_legacy({"stage":old_stage,"approach":a}),"legacy stage migrates: "+old_stage)
		check(State.new().restore(old_state.serialize()),"migrated stage validates: "+old_stage)
		if old_stage == "chosen":
			check(old_state.interact("bookshelf1") == "shelf_found" and old_state.stage == "chosen" and old_state.approach == "solo","legacy early choice is preserved when record is found")
	var invalid_state = State.new()
	check(not invalid_state.restore({"stage":"chosen","approach":"solo","inspected":[]}),"reject missing evidence on carried record")
	check(not invalid_state.restore({"stage":"noticed","approach":"","inspected":["bookshelf0","bookshelf0"]}),"reject duplicate evidence")
	var room = load("res://scenes/study_gameplay.tscn").instantiate()
	root.add_child(room)
	await settle()
	check(room.location == "corridor" and room.quest.stage == "start","gameplay opens in corridor with an explicit goal")
	await put(room,Vector2(752,430))
	await key(KEY_E)
	check(room.area.door.busy and room.door_open,"actual E input opens visible hinged door")
	await create_timer(0.4).timeout
	Input.action_press("move_up")
	await create_timer(1.4).timeout
	Input.action_release("move_up")
	await create_timer(0.5).timeout
	check(room.location == "study" and not room.transitioning,"actual walking enters the independent study")
	await put(room,Vector2(450,500))
	await key(KEY_E)
	check(room.dialog_open and room.dialog_key == "desk_start" and room.quest.stage == "noticed","actual interaction discovers clue")
	var before = room.player.position
	Input.action_press("move_left")
	await create_timer(0.2).timeout
	Input.action_release("move_left")
	check(room.player.position == before,"dialogue blocks movement without leaking input")
	await photograph("clue")
	await key(KEY_E)
	await key(KEY_J)
	check(room.dialog_key == "journal" and room.body.text.contains("B-02"),"J exposes recorded clue without advancing task")
	await photograph("journal")
	await key(KEY_J)
	await put(room,Vector2(144,330))
	await key(KEY_E)
	check(room.dialog_key == "shelf_wrong_bookshelf0" and room.quest.stage == "noticed","actual wrong cabinet does not progress")
	await key(KEY_E)
	await put(room,Vector2(244,330))
	await key(KEY_E)
	check(room.dialog_key == "shelf_found" and room.quest.stage == "collected","actual B-02 cabinet yields record")
	await key(KEY_E)
	await put(room,Vector2(600,520))
	await key(KEY_E)
	check(room.dialog_key == "npc_offer" and room.buttons.get_child_count() == 2,"nearby NPC presents two choices")
	await photograph("choice")
	await key(KEY_ESCAPE)
	check(not room.dialog_open and room.quest.stage == "collected","cancel choice leaves task recoverable")
	await key(KEY_E)
	await key(KEY_1)
	check(room.quest.approach == "together" and room.dialog_key == "chosen_together","keyboard choice advances selected approach only")
	await put(room,Vector2(570,438))
	await key(KEY_ENTER)
	await create_timer(1.2).timeout
	check(room.sibylla.position.distance_to(room.quest.npc_position()) > 4,"moving NPC waits when player occupies destination")
	check(not Rect2(room.sibylla.position-Vector2(28,22),Vector2(56,32)).grow(-0.2).intersects(Rect2(room.player.position-Vector2(28,22),Vector2(56,32))),"moving NPC cannot pass through player body")
	await put(room,Vector2(450,500))
	await key(KEY_E)
	check(room.dialog_key == "npc_arriving" and room.quest.stage == "chosen","cooperative return waits for NPC actually reaching desk")
	await key(KEY_E)
	await put(room,Vector2(620,520))
	await create_timer(1.2).timeout
	check(room.sibylla.position.distance_to(room.quest.npc_position()) < 4,"NPC walks to task activity location")
	await put(room,Vector2(244,330))
	await key(KEY_E)
	check(room.dialog_key == "shelf_repeat" and room.quest.stage == "chosen","already collected record cannot be duplicated")
	await key(KEY_E)
	await put(room,Vector2(450,500))
	check(room.save_progress(save_path),"save mid-task outside dialog")
	var saved = room.snapshot()
	await key(KEY_E)
	check(room.dialog_key == "desk_together" and room.quest.stage == "returned","returning reads cooperative choice")
	check(not room.save_progress(save_path),"cannot save unstable dialogue state")
	await key(KEY_E)
	await put(room,Vector2(620,490))
	await key(KEY_E)
	check(room.quest.stage == "complete" and room.quest.period() == "午后","report completes real scene loop")
	await photograph("complete")
	await key(KEY_E)
	check(room.save_progress(save_path),"save completed task")
	check(FileAccess.file_exists(save_path+".bak"),"previous save retained on replacement")
	var completed = room.snapshot()
	var damaged = completed.duplicate(true)
	damaged.version = 999
	write_json(save_path,damaged)
	check(not room.load_progress(save_path) and room.snapshot() == completed,"invalid save cannot partially mutate scene")
	damaged = completed.duplicate(true)
	damaged.position = [450,420]
	check(not room.valid_snapshot(damaged),"reject save inside desk footprint")
	damaged.position = [752,655]
	check(not room.valid_snapshot(damaged),"reject door threshold save")
	damaged.position = completed.position
	damaged.npc_position = completed.position
	check(not room.valid_snapshot(damaged),"reject overlapping actors")
	damaged.npc_position = [450,420]
	check(not room.valid_snapshot(damaged),"reject NPC inside furniture")
	damaged = completed.duplicate(true)
	damaged.position = ["bad",490]
	check(not room.valid_snapshot(damaged),"reject nonnumeric coordinates")
	var old_save = saved.duplicate(true)
	old_save.version = 1
	old_save.quest = {"stage":"collected","approach":"together"}
	write_json(save_path,old_save)
	var old_bytes = FileAccess.get_file_as_string(save_path)
	check(room.load_progress(save_path) and room.quest.stage == "chosen" and room.quest.approach == "together","legacy carried record and choice migrate")
	check(FileAccess.get_file_as_string(save_path) == old_bytes,"legacy load does not rewrite source file")
	write_json(save_path,saved)
	room.queue_free()
	await process_frame
	room = load("res://scenes/study_gameplay.tscn").instantiate()
	root.add_child(room)
	await settle()
	check(room.load_progress(save_path),"new scene instance loads saved progress")
	check(room.snapshot() == saved and room.quest.stage == "chosen","restart restores room, positions, door, costume, choice and carried record")
	check(room.objective_label.text != "", "objective UI remains present after reload")
	await put(room,Vector2(450,500))
	await key(KEY_E)
	check(room.quest.stage == "returned","loaded inventory can be delivered exactly once")
	await key(KEY_E)
	# 第二种选择也经场景接线验证；不复用上一个选择的任务状态。
	room.quest = State.new()
	room.quest.interact("desk")
	room.quest.interact("bookshelf1")
	room.sibylla.position = Vector2(540,480)
	await put(room,Vector2(600,520))
	await key(KEY_E)
	await key(KEY_2)
	check(room.quest.approach == "solo","second choice uses independent approach")
	await key(KEY_E)
	check(room.sibylla.position == Vector2(540,480),"solo approach leaves NPC at initial activity")
	await put(room,Vector2(244,330))
	await key(KEY_E)
	await key(KEY_E)
	await put(room,Vector2(450,500))
	await key(KEY_E)
	check(room.dialog_key == "desk_solo" and room.quest.stage == "returned","solo route has distinct delivery reaction")
	await key(KEY_E)
	await put(room,Vector2(600,520))
	await key(KEY_E)
	check(room.dialog_key == "npc_complete_solo" and room.quest.activity() == "复核归档记录","solo report triggers distinct follow-up activity")
	await key(KEY_E)
	await create_timer(1.2).timeout
	check(room.sibylla.position.distance_to(room.quest.npc_position()) < 4,"solo completion also changes NPC location")
	await photograph("free_play")
	await key(KEY_J)
	await process_frame
	await process_frame
	check(room.body.text.contains("归档") and room.body.text.contains("独自归档"),"completed journal explains chosen approach and result")
	check(room.panel.position.y+room.panel.size.y <= 632,"long journal remains above control hints")
	await photograph("journal_complete")
	await key(KEY_J)
	await key(KEY_F6)
	check(room.dialog_key == "restart_offer" and room.quest.stage == "complete","restart requires an explicit choice")
	await key(KEY_2)
	check(room.quest.stage == "complete" and not room.dialog_open,"restart can be cancelled")
	var stored_text = FileAccess.get_file_as_string(save_path)
	await key(KEY_F6)
	await key(KEY_1)
	check(room.quest.stage == "start" and room.location == "corridor" and not room.door_open,"restart returns to initial corridor state")
	check(FileAccess.get_file_as_string(save_path) == stored_text,"restart leaves existing disk save untouched")
	room.queue_free()
	await process_frame
	for path in [save_path,save_path+".tmp",save_path+".bak"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("STUDY GAMEPLAY: %s checks, %s failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
