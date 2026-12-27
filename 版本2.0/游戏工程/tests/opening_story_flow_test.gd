extends SceneTree
var checks=0
var failures=0
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)

func run():
	var scene=load("res://scenes/opening_carriage.tscn").instantiate();root.add_child(scene);current_scene=scene
	await process_frame;scene.set_process(false);scene.automatic=true;scene.sound.muted=true;scene.portraits_enabled=false
	var total=0
	var playback_seconds=0.0
	for segment in ["opening_carriage.tscn","opening_gate.tscn","opening_arrival.tscn"]:
		check(scene.scene_file_path.ends_with(segment),"continuous run reaches "+segment)
		var visited={}
		for i in range(7000):
			visited[scene.line_index]=true;scene.step(0.1)
			playback_seconds+=0.1
			if scene.completed: break
		total+=visited.size()
		check(scene.completed,"all cues finish without skipping the staged actions in "+segment)
		scene.set_paused(true);scene.set_process(true)
		await create_timer(1.2).timeout
		check(current_scene==scene,"pause holds the completed scene at the transition boundary")
		scene.set_paused(false)
		await create_timer(1.8).timeout
		scene=current_scene
		scene.set_process(false)
	check(total==95,"full road, gate, court and hall play all 95 confirmed source cues")
	check(playback_seconds<420,"default autoplay reaches the room in under seven minutes with all cues: "+str(snappedf(playback_seconds,0.1))+" seconds")
	check(scene.scene_file_path.ends_with("player_chapter.tscn"),"normal opening hands over control inside the bedroom")
	if not scene.scene_file_path.ends_with("player_chapter.tscn"):
		quit(1);return
	check(scene.automatic and scene.sound.muted and not scene.portraits_enabled,"playback preferences survive entry into actual gameplay")
	check(scene.mode=="free" and scene.phase=="room" and not scene.objective.text.is_empty(),"bedroom gives control and a concrete first task instead of more automatic dialogue")
	var at=scene.stage.sibylla.position
	scene.step(21)
	check(scene.phase=="knock" and scene.mode=="free" and scene.stage.sibylla.position==at,"idle player receives the knock without being dragged to the door")
	scene.set_paused(true);var clock=scene.control_clock;scene.step(10)
	check(scene.control_clock==clock and current_scene==scene,"pause cannot advance either tutorial or region transfer")
	scene.set_paused(false)
	check(not scene.facts.get("clothes",false),"clothes visit cannot happen before player answers the door")
	check(scene.save_game("auto",false),"full opening writes a saved chapter")
	scene.sound.shutdown();scene.effects.shutdown();scene.knock.stop();scene.knock.stream=null
	await create_timer(0.2).timeout;scene.queue_free();await process_frame
	scene=load("res://scenes/opening_carriage.tscn").instantiate();root.add_child(scene);current_scene=scene
	await process_frame
	scene.set_paused(true)
	var resume: Button=null
	for node in scene.pause_panel.find_children("*","Button",true,false):
		if node.text=="读取上次进度":resume=node
	check(resume!=null,"opening pause menu offers the saved chapter")
	if resume!=null:
		resume.pressed.emit()
		await create_timer(0.7).timeout
		scene=current_scene
		check(scene.scene_file_path.ends_with("player_chapter.tscn") and scene.phase=="knock","opening resume restores the saved task without replaying the road")
		if scene.scene_file_path.ends_with("player_chapter.tscn"):
			scene.sound.shutdown();scene.effects.shutdown();scene.knock.stop();scene.knock.stream=null
	scene.queue_free();await process_frame
	print("STORY FLOW RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
