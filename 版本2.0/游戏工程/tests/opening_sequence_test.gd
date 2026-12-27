extends SceneTree
var checks=0
var failures=0
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)

func run():
	var carriage=load("res://scenes/opening_carriage.tscn").instantiate()
	root.add_child(carriage);current_scene=carriage
	await process_frame
	carriage.set_process(false)
	carriage.automatic=true;carriage.sound.muted=true
	carriage.portraits_enabled=false
	carriage.sound.levels={"rain":0.25,"hooves":0.35,"music":0.15}
	var visited={}
	for i in range(1800):
		visited[carriage.line_index]=true;carriage.step(0.1)
		if carriage.completed: break
	check(visited.size()==18 and carriage.completed and carriage.continuation_pending,"full 18-cue road sequence reaches the gate handoff")
	carriage.set_process(true)
	await create_timer(2.2).timeout
	var gate=current_scene
	check(gate!=null and gate.scene_file_path.ends_with("opening_gate.tscn"),"real SceneTree scene change enters the formal gate sequence")
	if gate==null or not gate.scene_file_path.ends_with("opening_gate.tscn"):
		quit(1);return
	gate.set_process(false);gate.auto_continue_arrival=false
	check(gate.automatic and not gate.portraits_enabled and gate.sound.muted,"auto, portrait and mute preferences survive scene transition")
	check(gate.sound.levels=={"rain":0.25,"hooves":0.35,"music":0.15},"three user volume levels survive scene transition")
	check(not gate.sound.music.playing and not gate.sound.moving,"handoff does not restart the score or continue moving-hoof volume")
	visited.clear()
	for i in range(4500):
		visited[gate.line_index]=true;gate.step(0.05)
		if gate.completed: break
	check(visited.size()==32 and gate.completed,"same continuous run plays every gate cue and crosses into the courtyard")
	var party=root.get_meta("castle_arrival_party",{})
	check(party.get("party",[]).has("海尔") and party.get("haier_stops_at","")=="大厅门口","courtyard handoff retains silent Haier in the party until the hall entrance")
	check(not gate.portrait_frame.visible and not gate.dialogue.visible,"no stale portrait or line remains after crossing")
	var old_id=gate.get_instance_id()
	gate.end_panel.get_child(0).get_child(1).pressed.emit()
	await create_timer(0.6).timeout
	gate=current_scene
	check(gate!=null and gate.get_instance_id()!=old_id and gate.scene_file_path.ends_with("opening_gate.tscn"),"real replay button reloads the gate scene after audio cleanup")
	check(gate.line_index==0 and gate.stage.hit_count==0 and not gate.completed,"replay resets story, bridge and completion state")
	check(not root.has_meta("castle_arrival_party"),"replay clears stale courtyard arrival state")
	check(gate.automatic and gate.sound.muted and not gate.portraits_enabled,"replay retains user playback preferences")
	gate.set_process(false);gate.sound.shutdown();gate.effects.shutdown()
	await create_timer(0.2).timeout
	gate.queue_free();await process_frame
	check(not root.has_meta("opening_preferences"),"handoff preferences were consumed once")
	print("OPENING SEQUENCE RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
