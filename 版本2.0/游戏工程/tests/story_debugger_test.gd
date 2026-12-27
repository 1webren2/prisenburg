extends SceneTree
var failures=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func run():
	var hub=load("res://scenes/story_debugger.tscn").instantiate();root.add_child(hub);current_scene=hub
	await process_frame
	check(hub.entries.size()>150,"catalog covers all currently implemented narrative cues and tasks")
	hub.search.text="phase/lunch_pickup";hub.filter_entries()
	check(hub.details.text.contains("2026-12-05") and hub.details.text.contains("新增节点") and hub.details.text.contains("lunch_return") and hub.details.text.contains("删除节点 · 无"),"lunch entry shows the dated node additions and accurate removal status")
	hub.search.text="phase/morning_done";hub.filter_entries()
	check(hub.details.text.contains("原节点编号保留") and hub.details.text.contains("调整与接续"),"the old endpoint shows its continuation and retained identity")
	hub.search.text="block/finished/1";hub.filter_entries()
	check(hub.details.text.contains("移除「用餐与后续生活事件尚未接入」"),"the replaced notice is logged as a change to an existing node")
	var retired={"date":"2026-12-05","text":"test only","removed":[{"id":"retired/test","text":"后续改接到邻接节点"}]}
	hub.changes.append(retired)
	hub.changes_button.pressed.emit()
	check(hub.details.text.contains("修改日志") and hub.details.text.contains("删除节点\n  retired/test"),"all changes remains able to display deleted nodes missing from the live catalog")
	hub.changes.pop_back()
	hub.search.text="";hub.filter_entries()
	var store=load("res://scripts/play/play_save.gd")
	check(store.storage_root().ends_with("/debug/"),"debug save IO is redirected even without the launcher environment")
	var original=FileAccess.get_file_as_bytes(store.ROOT+"auto.json") if FileAccess.file_exists(store.ROOT+"auto.json") else PackedByteArray()
	var ids={}
	for e in hub.entries:
		check(not ids.has(e.id),"unique entry "+e.id);ids[e.id]=true
		var ok=await hub.launch(e,{"first":"etiquette","method":"steps"})
		check(ok,"reconstruct "+e.id)
		var g=hub.game()
		if g==null:continue
		g.set_process(false);g.sound.muted=true;g.sound.update_mix()
		if ok and e.type in ["phase","planning"]:check(store.valid(g.snapshot()),"fixture is a coherent playable checkpoint "+e.id)
		if e.id=="planning":check(g.mode=="choice","planning entry opens the actual planning panel")
		if e.type=="lesson":check(g.mode=="lesson" and not g.prepared_lesson.moving(),"lesson entry reaches a physical teaching stage")
		if e.type=="cue" and ok:check(g.story.lines[g.line_index].id==e.cue,"cue matches the actual runtime story")
		if failures>8:break
	var g=hub.game()
	if g!=null:
		g.set_paused(false);hub.open_menu();check(g.paused and hub.overlay.visible,"F8 menu freezes game timers")
		hub.close_menu();check(not g.paused and not hub.overlay.visible,"closing the debugger resumes the same game")
		g.set_process(false);g.sound.shutdown()
		if "effects" in g:g.effects.shutdown()
		g.queue_free()
	var after=FileAccess.get_file_as_bytes(store.ROOT+"auto.json") if FileAccess.file_exists(store.ROOT+"auto.json") else PackedByteArray()
	check(after==original,"jumping never modifies the normal automatic save")
	if "--visual" in OS.get_cmdline_user_args():
		hub.overlay.show();hub.badge.hide();hub.groups.select(1);hub.filter_entries();await process_frame;await process_frame;RenderingServer.force_draw()
		check(root.get_texture().get_image().save_png("res://artifacts/story_debugger.png")==OK,"render debugger window")
	hub.queue_free();await process_frame;await process_frame;await create_timer(0.1).timeout
	print("DEBUGGER RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
