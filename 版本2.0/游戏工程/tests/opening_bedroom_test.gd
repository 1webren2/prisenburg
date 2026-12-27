extends SceneTree
var checks=0
var failures=0
var visual=false
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)

func photo(scene,label: String,hide_ui=false):
	if not visual: return
	if hide_ui: scene.chapter.get_parent().hide()
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/bedroom_door_v1_"+label+".png")==OK,"render "+label)
	if hide_ui: scene.chapter.get_parent().show()

func paths_clear(stage) -> bool:
	for person in [stage.sibylla,stage.haier]:
		var start=person.position
		for target in person.path:
			if not is_zero_approx(start.x-target.x) and not is_zero_approx(start.y-target.y): return false
			for i in range(51):
				var point=start.lerp(target,i/50.0)
				for support in stage.footprints:
					if support.grow(8).has_point(point): return false
			start=target
	return true

func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var scene=load("res://scenes/opening_bedroom.tscn").instantiate();root.add_child(scene)
	await process_frame;scene.set_process(false);scene.auto_continue_study=false;scene.sound.muted=true;scene.automatic=false
	check(scene.story.nodes.size()==9 and scene.story.nodes.all(func(n): return not n.has("choices")),"all bedroom responses are a linear conversation without choice menus")
	check(scene.story.nodes[4].lines.map(func(c): return c.source_paragraph)==[149.0,150.0,152.0,153.0,154.0],"bedside conversation goes directly from sitting down to Haier's words without an attribution-only click")
	check(scene.story.nodes[5].lines.size()==1 and scene.story.nodes[5].lines[0].source_paragraph==156,"personal-servant question connects directly to its answer without 'Sibylla asked'")
	check(scene.stage.seated.visible and scene.stage.luggage_owner=="lap","opening keeps Sibylla seated in the existing empty-handed pose")
	check(scene.stage.seat_contact(scene.stage.seated,"sibylla").distance_to(scene.stage.seat_surface(scene.stage.ADULT_SEAT))<0.1,"seated pelvis is registered directly to the mattress support plane")
	var boots=scene.stage.seated.to_global(Vector2(300,824))
	check(absf(boots.y-scene.stage.sibylla.global_position.y)<2,"adult boots reach the floor rather than float beside the bed")
	check(scene.stage.Prop.BED_DEPTH==210 and scene.stage.Prop.BED_WIDTH==100,"bed has one complete depth and width rather than two mismatched atlas fragments")
	check(scene.stage.y_sort_enabled and scene.stage.door.z_index==scene.stage.haier.z_index and scene.stage.door.get_parent()==scene.stage.haier.get_parent(),"door jamb and Haier share foot-depth sorting instead of a permanent foreground overlay")
	check(not scene.stage.clothes.visible and not scene.stage.luggage.visible,"ordinary items are not visibly attached to their seated or standing owners")
	for i in range(10): scene.step(0.1)
	await photo(scene,"bed_contact",true)
	scene.shown=scene.story.lines[0].text.length();scene.advance_dialogue()
	check(scene.story.lines[scene.line_index].source_paragraph==113 and scene.stage.seated.visible and scene.stage.performed.is_empty(),"entering the furniture narration does not stand her up before those words appear")
	var seen={}
	var route_clear=true
	var ordinary_props_clear=true
	var stowed_samples=0
	var clothes_placed=false
	var luggage_placed=false
	var marker_checked=false
	for i in range(3000):
		scene.step(0.05)
		route_clear=route_clear and paths_clear(scene.stage)
		if not marker_checked and scene.stage.current_action=="stand_up":
			marker_checked=true
			var text=scene.story.lines[scene.line_index].text
			var marker=text.find("你站起身")+"你站起身".length()
			check(int(scene.shown)==marker and scene.stage.luggage_owner=="sibylla" and not scene.stage.luggage.visible,"standing occurs at its sentence marker with luggage stowed")
			var saved_clock=scene.stage.clock;var saved_position=scene.stage.sibylla.position
			scene.set_paused(true);scene.step(2)
			check(scene.stage.clock==saved_clock and scene.stage.sibylla.position==saved_position,"pause freezes an in-progress interaction as well as the text")
			scene.set_paused(false)
		if scene.action_cursor==3 and not scene.stage.action_busy() and scene.shown>=scene.story.lines[scene.line_index].text.length(): break
	check(marker_checked and scene.stage.completed_actions==["stand_up","put_luggage","inspect_cabinet"],"standing, putting luggage down and touching the cabinet finish in narrated order")
	check(scene.stage.luggage_owner=="bed" and scene.stage.luggage.get_parent()==scene.stage.bed,"luggage stays on its bed support after the handoff")
	check(scene.stage.fixtures.cabinet.get_meta("touched",false) and scene.stage.hand.visible,"cabinet inspection reaches the actual furniture before the next voice")
	await photo(scene,"cabinet_touch")
	scene.automatic=true
	for i in range(12000):
		var cue=scene.story.lines[scene.line_index]
		var p=int(cue.source_paragraph)
		route_clear=route_clear and paths_clear(scene.stage)
		if not seen.has(p):
			seen[p]=true
			if p==117: check(not scene.stage.haier.visible and scene.stage.door.open_fraction==0,"Haier is still outside while the opening-door words begin")
			if p==118:
				check(scene.stage.clothes_owner=="haier","clothing is not taken before its narration is read")
				check(cue.text=="你接过衣服，笑了笑。" and cue.read_seconds<5,"shortened clothes cue retains the smile and has a shorter automatic reading interval")
				var gap=scene.stage.door.width*(1-cos(scene.stage.door.open_fraction*1.22))
				check(gap>20 and scene.stage.sibylla.position.x==scene.stage.haier.position.x,"doorway interaction remains aligned with the clear aperture")
			if p==134: check(cue.text.contains("语气轻柔") and cue.text.contains("准备将门关上"),"removing the speech tag preserves her soft tone and the door-closing intention")
			if p==135: check(scene.stage.completed_actions.has("close_door") and not scene.stage.performed.has("hold_door"),"Haier does not hold the door until the shortened narration reaches its action marker")
			if p==141: check(scene.stage.clothes_owner=="desk" and scene.stage.clothes.get_parent()==scene.stage.desk,"clothes rest on the desk before Haier's entrance is described")
			if p==154:
				check(cue.text.contains("药师和管家先生住") and not cue.text.split("而三楼")[1].contains("管家"),"spoken room allocation now puts Brown on floor two")
			if p==156: check(149.0 in scene.visited_cues,"quarters question precedes the personal-servant question")
			if p==160: check(156.0 in scene.visited_cues and not (157.0 in scene.visited_cues),"Haier's no directly answers the personal-servant question without a redundant narration")
			if p==179: check(scene.stage.haier.visible and scene.stage.door.open_fraction>0.9,"Haier remains at the open door for Aubrey's message after saying goodbye")
		if p==117 and scene.stage.completed_actions.has("crack_door") and not seen.has("door"):
			seen["door"]=true;await photo(scene,"door_crack")
		if p==118 and scene.shown>=cue.text.length() and not seen.has("clothes"):
			seen["clothes"]=true
			check(scene.stage.completed_actions.count("take_clothes")==1 and scene.stage.clothes_owner=="sibylla","take-clothes marker still records receipt exactly once before the next voice")
			await photo(scene,"take_clothes")
		if scene.stage.clothes_owner in ["haier","sibylla"]:
			ordinary_props_clear=ordinary_props_clear and not scene.stage.clothes.visible
			if scene.stage.clothes_owner=="sibylla": stowed_samples+=1
		else:
			clothes_placed=true
			ordinary_props_clear=ordinary_props_clear and scene.stage.clothes.visible and scene.stage.clothes.get_parent()==scene.stage.desk
		if scene.stage.luggage_owner=="bed":
			luggage_placed=true
			ordinary_props_clear=ordinary_props_clear and scene.stage.luggage.visible and scene.stage.luggage.get_parent()==scene.stage.bed
		else:
			ordinary_props_clear=ordinary_props_clear and not scene.stage.luggage.visible
		if p==135 and scene.shown>=cue.text.length() and not seen.has("held"):
			seen["held"]=true
			check(scene.stage.completed_actions.count("hold_door")==1,"new hold-door wording still finishes its action exactly once")
			await photo(scene,"hold_door")
		if scene.stage.current_action=="haier_enters" and scene.stage.haier.position.y>scene.stage.door.position.y+45 and scene.stage.haier.position.y<scene.stage.door.position.y+65 and not seen.has("crossing_in"):
			seen["crossing_in"]=true
			check(scene.stage.haier.position.x==scene.stage.door.position.x and scene.stage.door.open_fraction>0.99,"entering child crosses the open doorway down its clear central axis")
			await photo(scene,"crossing_in")
		if scene.stage.current_action=="escort_out" and scene.stage.haier.position.y>scene.stage.door.position.y+45 and scene.stage.haier.position.y<scene.stage.door.position.y+65 and scene.stage.haier.position.x==scene.stage.door.position.x and not seen.has("crossing_out"):
			seen["crossing_out"]=true
			check(scene.stage.door.open_fraction>0.99,"departing child passes the open threshold before the farewell closure")
			await photo(scene,"crossing_out")
		if p==154 and scene.shown>=cue.text.length() and not seen.has("sitting"):
			seen["sitting"]=true
			check(scene.stage.adult_sitting and scene.stage.child_sitting,"both characters actually sit for the bedside conversation")
			check(scene.stage.seat_contact(scene.stage.seated_empty,"sibylla").distance_to(scene.stage.seat_surface(scene.stage.ADULT_SEAT))<0.1,"empty-handed adult pose shares the same mattress contact anchor")
			check(scene.stage.seat_contact(scene.stage.haier_seated,"haier").distance_to(scene.stage.seat_surface(scene.stage.CHILD_SEAT))<0.1,"child pelvis is supported by the mattress while her feet hang")
			await photo(scene,"floor_dialogue")
			await photo(scene,"sitting_together",true)
		scene.step(0.1)
		if scene.completed: break
	check(scene.completed and scene.visited_cues.size()==45,"automatic reading completes all 45 cues without a response menu")
	check(not (151.0 in scene.visited_cues) and not (157.0 in scene.visited_cues),"both removed attribution-only cues are absent from actual playback")
	check(133.0 in scene.visited_cues and not (130.0 in scene.visited_cues),"linear scene uses the original farewell-and-interruption version")
	check(route_clear,"all actual actor routes remain cardinal and clear of the complete bed and other furniture")
	check(ordinary_props_clear and stowed_samples>10 and clothes_placed and luggage_placed,"ordinary items stay stowed while owned and appear only on the narrated bed or desk support")
	check(seen.has("crossing_in") and seen.has("crossing_out"),"both actual threshold crossings were inspected rather than skipped")
	check(scene.stage.clothes_owner=="desk" and scene.stage.clothes.position.is_equal_approx(Vector2(0,-40/scene.stage.D)),"garments remain on the usable near side of the desk top")
	check(not scene.stage.haier.visible and scene.stage.door.open_fraction==0,"final goodbye closes the door after the study reminder")
	check(scene.end_panel.visible,"completed room episode ends at the study-instruction chapter card")
	await photo(scene,"farewell")
	var before=scene.stage.completed_actions.duplicate()
	scene.step(10)
	check(scene.stage.completed_actions==before,"finished interactions do not replay when the ending remains visible")
	scene.sound.shutdown();scene.effects.shutdown();scene.knock.stop();scene.knock.stream=null
	await create_timer(0.2).timeout;scene.queue_free();await process_frame
	# Seek-and-fast-click path: all actions from one narration must still queue.
	var fast=load("res://scenes/opening_bedroom.tscn").instantiate();root.add_child(fast)
	await process_frame;fast.set_process(false);fast.sound.muted=true
	fast.shown=fast.story.lines[0].text.length();fast.advance_dialogue()
	fast.advance_dialogue();fast.advance_dialogue()
	check(fast.story.lines[fast.line_index].source_paragraph==113 and fast.stage.queue.size()==3,"fast text reveal queues every interaction and cannot skip into the next line")
	for i in range(300): fast.step(0.05)
	check(fast.stage.completed_actions==["stand_up","put_luggage","inspect_cabinet"],"fast clicking preserves the same ordered physical result")
	fast.sound.shutdown();fast.effects.shutdown();fast.knock.stop();fast.knock.stream=null
	await create_timer(0.2).timeout;fast.queue_free();await process_frame
	print("BEDROOM RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
