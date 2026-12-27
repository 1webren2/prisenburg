extends SceneTree
var checks=0
var failures=0
var visual=false
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)
func photo(scene,label: String):
	if not visual: return
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/opening_study_"+label+".png")==OK,"render "+label)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var scene=load("res://scenes/opening_study.tscn").instantiate();root.add_child(scene)
	await process_frame;scene.set_process(false);scene.sound.muted=true;scene.automatic=true
	check(scene.story.lines.size()==12,"twelve approved dialogue cues, separately attributed and source-traceable")
	var texts=scene.story.lines.map(func(c): return c.text)
	check(not texts.any(func(t): return t.contains("不会看")),"record submission no longer contradicts a promise not to read it")
	check(scene.stage.location=="corridor" and scene.stage.haier.visible,"Haier accompanies Sibylla to the study")
	check(scene.stage.performed.is_empty(),"approach waits for its words")
	var seen={}
	var took=false
	var exit_clear=true
	var formation_clear=true
	var door_spacing=true
	var planted=true
	var contacts_seen={}
	var knock_samples=0
	var props_stowed=true
	var actors_clear=true
	var stowed_samples=0
	var normal_pose_after_receipt=true
	var book_stays_on_desk=true
	var received_before_marker=false
	var aubrey_stationary=true
	var closed_before_arrival=true
	var door_touched=false
	var door_operation_valid=true
	var entry_close_valid=true
	var pose_feet_fixed=true
	var native_pose_used=false
	var knock_art_contacts=0
	var last_art=""
	for i in range(12000):
		var cue=scene.story.lines[scene.line_index]
		var p=int(cue.source_paragraph)
		if not seen.has(cue.id):
			seen[cue.id]=true
			if p==184:
				check(scene.stage.completed_actions==["approach","knock_study"],"knock finishes before the invitation")
				check(scene.stage.haier.facing==3,"waiting companion faces Sibylla and the door rather than the right wall")
				check(scene.speaker_label.text=="奥布里〔门内〕" and not scene.portrait_frame.visible,"offscreen invitation has Aubrey's name without showing him in the corridor")
				await photo(scene,"door")
			if p==185:
				check(scene.stage.location=="study" and not scene.stage.haier.visible and scene.stage.aubrey.visible,"only Sibylla enters, Aubrey is inside")
				check(scene.stage.sibylla.path.is_empty(),"dialogue waits until Sibylla reaches her place")
				check(scene.stage.sibylla.position==scene.stage.CONVERSATION_SPOT and scene.stage.sibylla.position.x==scene.stage.aubrey.position.x,"Sibylla addresses Aubrey directly across the desk centerline")
				check(scene.stage.book.get_parent()==scene.stage.desk and scene.stage.book.position.y-22>=-scene.stage.desk.height/scene.stage.D,"book starts on the calibrated desk surface")
			if p==186:
				check(scene.portrait_frame.visible and scene.portrait.texture.atlas.resource_path.ends_with("aubrey_cutout.png"),"Aubrey has the correct transparent portrait")
			if cue.id=="study_191":
				var old_index=scene.line_index
				scene.advance_dialogue();scene.advance_dialogue()
				check(scene.line_index==old_index and scene.stage.action_busy(),"rapid reveal cannot skip the receipt marker")
			if cue.id=="study_191_instruction":
				check(scene.stage.book_owner=="sibylla" and scene.stage.completed_actions.has("give_book"),"book has reached Sibylla before Aubrey explains where to write")
				check(cue.speaker=="奥布里" and cue.text.contains("放回我的桌边") and scene.portrait_frame.visible,"submission instruction is spoken by Aubrey with his portrait")
			if cue.id=="study_192_reply":
				check(cue.speaker=="西比拉" and cue.text=="是，大人。" and not scene.stage.completed_actions.has("leave_study"),"Sibylla acknowledges the instruction before leaving")
			if cue.id=="study_192":
				check(scene.stage.book_owner=="sibylla" and not scene.stage.book.visible,"thick book remains owned but stowed before departure")
				took=true
		if p==188 and scene.shown>=cue.text.length() and not seen.has("room"):
			seen["room"]=true;await photo(scene,"assignment")
		if cue.id=="study_191_instruction" and scene.shown>=cue.text.length() and not seen.has("book"):
			seen["book"]=true;await photo(scene,"book")
		if scene.stage.current_action=="knock_study" and not seen.has("pause"):
			seen["pause"]=true
			var saved=scene.stage.clock;scene.set_paused(true);scene.step(2)
			check(scene.stage.clock==saved,"pause freezes the knock and scene transition");scene.set_paused(false)
		if scene.stage.current_action=="approach":
			formation_clear=formation_clear and (scene.stage.sibylla.position-scene.stage.haier.position).is_equal_approx(scene.stage.ESCORT_OFFSET)
		if scene.stage.location=="corridor":
			var delta=scene.stage.sibylla.position-scene.stage.haier.position
			door_spacing=door_spacing and Vector2(delta.x,delta.y*scene.stage.D).length()>=48
		if scene.stage.knock_pose:
			knock_samples+=1
			planted=planted and scene.stage.sibylla.position.is_equal_approx(scene.stage.KNOCK_STAND) and scene.stage.sibylla.path.is_empty()
			if scene.stage.knock_contacts>0:
				contacts_seen[scene.stage.knock_contacts]=true
			if scene.stage.knock_age>=0.88 and not seen.has("knock"):
				seen["knock"]=true
				var fist=scene.stage.sibylla.position+scene.stage.arm_wrist
				var contact=scene.stage.door.to_local(scene.stage.to_global(fist))
				check(Geometry2D.is_point_in_polygon(contact,scene.stage.door.opening()),"knocking fist contacts the actual timber opening, not empty air")
				await photo(scene,"knock_contact")
		if scene.stage.pose_s.visible:
			var spec=scene.stage.pose_s.data.poses[scene.stage.pose_s.pose_name]
			pose_feet_fixed=pose_feet_fixed and scene.stage.pose_s.to_global(Vector2(spec.foot[0],spec.foot[1])).distance_to(scene.stage.sibylla.global_position)<0.1
			native_pose_used=native_pose_used or not scene.stage.sibylla.sprite.visible
			if scene.stage.knock_pose:
				var art=scene.stage.pose_s.pose_name
				if art=="sibylla_knock" and last_art!="sibylla_knock": knock_art_contacts+=1
				last_art=art
		if scene.stage.current_action=="leave_study":
			if scene.stage.exit_phase=="approach":
				closed_before_arrival=closed_before_arrival and scene.stage.door.open_fraction==0 and scene.stage.door_target==0
				if not seen.has("departing"): seen["departing"]=true;await photo(scene,"departure_door_closed")
			if scene.stage.exit_phase in ["touch","opening"]:
				door_touched=true
				door_operation_valid=door_operation_valid and scene.stage.sibylla.position==scene.stage.EXIT_HANDLE and scene.stage.hand.visible
			if scene.stage.exit_phase=="cross": exit_clear=exit_clear and scene.stage.door.open_fraction>=0.99
		var st=scene.stage
		if st.entry_phase=="closing" and st.current_action=="enter_study":
			entry_close_valid=entry_close_valid and st.sibylla.position==Vector2(800,520) and st.hand.visible
			if not seen.has("latch_art"):
				seen["latch_art"]=true
				check(st.pose_s.visible and st.pose_s.pose_name=="sibylla_latch","operating the door uses a full-body latch pose")
				await photo(scene,"latch_pose")
		if st.location=="study" and st.sibylla.visible and st.aubrey.visible:
			aubrey_stationary=aubrey_stationary and st.aubrey.position==st.AUBREY_DESK and st.aubrey.path.is_empty()
			var separation=st.sibylla.position-st.aubrey.position
			actors_clear=actors_clear and Vector2(separation.x,separation.y*st.D).length()>=38
		if st.location=="study":
			book_stays_on_desk=book_stays_on_desk and st.book.get_parent()==st.desk and st.book.position==Vector2(35,-76)
			if st.book_owner=="desk":
				props_stowed=props_stowed and st.book.visible
				if st.current_action=="give_book": received_before_marker=true
			else:
				stowed_samples+=1
				props_stowed=props_stowed and not st.book.visible
				if not st.hand.visible:
					normal_pose_after_receipt=normal_pose_after_receipt and st.sibylla.sprite.visible and not st.pose_s.visible
		if st.current_action=="give_book":
			if st.exchange_phase in ["accept","stowed"] and not seen.has("exchange_"+st.exchange_phase):
				seen["exchange_"+st.exchange_phase]=true
				await photo(scene,"exchange_"+st.exchange_phase)
		scene.step(0.1)
		if scene.completed: break
	check(scene.completed and scene.visited_cues.size()==12 and took,"complete twelve-cue scene reaches the diary-writing boundary")
	check(scene.stage.completed_actions==["approach","knock_study","enter_study","nod","give_book","leave_study","close_study"],"all interactions complete once, in author order")
	check(scene.stage.door.open_fraction==0 and not scene.stage.sibylla.visible,"departure completes before the study door closes")
	check(exit_clear,"departure path waits for the study door to open")
	check(formation_clear,"escort maintains its projected offset throughout both straight segments and the turn")
	check(door_spacing,"door approach and waiting slots keep both silhouettes separated")
	check(planted and knock_samples>=18,"knock animation runs for its full duration only after feet stop")
	check(contacts_seen.size()==2 and scene.stage.knock_contacts==2 and not scene.stage.hand.visible,"two deliberate contacts complete and the arm returns to rest")
	check(scene.stage.book_owner=="sibylla" and scene.end_panel.visible,"book retained at ending; writing scene remains pending")
	check(scene.stage.exchange_history==["accept","stowed","done"],"receipt stows the book without carrying poses or walking detours")
	check(aubrey_stationary,"Aubrey stays at his desk throughout the conversation and handoff")
	check(closed_before_arrival and door_touched,"door stays closed until Sibylla reaches and touches it")
	check(door_operation_valid,"door operation stays at the handle until it opens")
	check(entry_close_valid,"Sibylla closes the entry door while still beside it, before walking to the desk")
	check(pose_feet_fixed and native_pose_used,"dedicated interaction artwork replaces the idle sprite while retaining its foot anchor")
	check(scene.stage.pose_a.visible and not scene.stage.aubrey.sprite.visible,"Aubrey uses a dedicated seated pose rather than a standing body behind the desk")
	check(knock_art_contacts==2,"two actual contact drawings are separated by a raised-arm recovery drawing")
	check(scene.stage.pose_a_upper.region_rect.size.y<scene.stage.pose_a.region_rect.size.y,"only seated upper body and hands overlay the tabletop, not the legs")
	check(props_stowed and stowed_samples>10 and received_before_marker,"book stays visible on the desk until receipt, then stays hidden through the ending")
	check(book_stays_on_desk,"book never floats between actors or follows the recipient")
	check(normal_pose_after_receipt,"recipient uses ordinary idle and walk sprites after receipt, except while operating the door")
	check(actors_clear,"giver and receiver remain separated while approaching, exchanging and stepping back")
	await photo(scene,"ending")
	scene.sound.shutdown();scene.effects.shutdown();scene.knock.stop();scene.knock.stream=null
	await create_timer(0.2).timeout;scene.queue_free();await process_frame
	print("STUDY RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
