extends SceneTree
var s
var checks=0
var failures=0
var visual=false
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func setup(p,r,at):
	s.mode="free";s.phase=p;s.facts={"luggage":true,"haier_arrived":true,"clothes":true,"summoned":true,"book":true,"written":true,"returned":true,"prepared":true,"night_complete":true,"teacher":true,"child_ready":true};s.diary=["day1_195","day1_196","day1_197","day1_198","day1_199"];s.outfit="vest";s.set_region(r,at);s.free_control()
func ticks(t):
	for i in range(ceili(t/0.04)):s.step(0.04)
func settle():
	for i in range(300):
		if s.mode not in ["travel","work","transition"]:return
		s.step(0.04)
func read_to_end():
	for i in range(800):
		if s.mode=="free":return
		s.step(0.05);s.advance_dialogue()
func photo(name):
	if not visual:return
	s.hud.sync();s.fade.color.a=0;await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/repair_"+name+".png")==OK,"render "+name)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	s=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(s);await process_frame;s.set_process(false);s.sound.muted=true
	for p in ["wait_child","lead_child"]:
		setup(p,"corridor3",Vector2(820,540));s.interact()
		check(s.mode=="travel" and s.region=="corridor3","door opens before changing region during "+p)
		ticks(0.25);check(s.stage.doors[820].open_fraction>0,"door leaf visibly moves before handoff")
		settle();s.stage.sibylla.position=Vector2(760,540);s.interact();ticks(1.3)
		check(s.portal_open and s.stage.door.open_fraction>0.9,"returning home never traps the player during "+p)
		s.stage.sibylla.position=Vector2(760,480);s.step(0.04);ticks(1)
		check(s.region=="corridor3" and s.phase==p,"same task survives leaving the room again")
	setup("help_child","child_room",Vector2(760,540));s.interact();settle()
	check(s.region=="corridor3","player may back out before helping Isabelle")
	s.interact();settle();read_to_end();check(s.region=="child_room" and s.phase=="help_child","help task can be resumed after backing out")
	setup("record","bedroom",Vector2(500,480));s.portal_open=true;s.stage.door.open_fraction=1;s.stage.door_target=1;s.step(0.04)
	check(s.region=="bedroom" and s.blocked(Vector2(500,480),s.stage.sibylla),"north wall cannot act as an exit away from the actual door")
	setup("record","bedroom",Vector2(740,1200));s.step(0.04);await process_frame
	var foot=s.stage.sibylla.get_global_transform_with_canvas().origin.y if visual else s.stage.sibylla.global_position.y-s.camera.position.y+s.get_viewport_rect().size.y/2
	check(foot<s.get_viewport_rect().size.y-20,"camera keeps the room's walkable lower edge on screen")
	check(s.camera.zoom==Vector2.ONE,"rooms and corridor retain the same character scale")
	s.mode="free";s.phase="room";s.facts={};s.diary=[];s.set_region("bedroom",Vector2(505,820));s.control_clock=0;ticks(21);s.stage.sibylla.position=Vector2(490,825);s.interact()
	check(s.facts.get("luggage",false),"luggage can be placed after the knock has interrupted the initial task")
	s.phase="room";s.update_ui();var goal=s.objective.text;var key=InputEventKey.new();key.pressed=true;key.physical_keycode=KEY_J;s._unhandled_input(key)
	check(s.story.lines[0].text==goal,"J journal and HUD use exactly the same current objective")
	s.free_control()
	var rule=load("res://scripts/play/diary_rules.gd");var entries=load("res://data/play/first_day.json").data.diary
	check(rule.select_entries(entries,{"book":true,"luggage":true}).size()==5,"experienced first-day facts include all approved paragraphs")
	check(rule.select_entries(entries,{"book":true}).size()==4,"diary does not claim luggage was placed when it was not")
	check(rule.select_entries(entries,{}).size()==3,"diary omits the commission before a book was received")
	setup("class_react","classroom",Vector2(833,540));check(s.nearest_target()=="child","pupil takes priority over adjacent exit during the refusal task")
	s.interact();check(not s.stage.aubrey.visible,"Aubrey is absent while the child is still explaining her refusal")
	for i in range(120):
		if s.story.lines[s.line_index].speaker=="奥布里" and not s.performance.concealed():break
		s.step(0.05);s.advance_dialogue()
	check(s.stage.aubrey.visible,"Aubrey enters on his first authored line")
	read_to_end();check(s.phase=="class_return" and not s.stage.student.path.is_empty(),"pupil walks back instead of teleporting into the seat")
	s.stage.sibylla.position=Vector2(845,800);ticks(5)
	check(s.phase=="class_continue" and s.student_seat.visible,"seated pose appears only after the route finishes")
	setup("class_start","classroom",Vector2(760,620));s.stage.student.position=Vector2(700,620);s.stage.student.walk_to([Vector2(820,620)])
	var nearest=1000.0
	for i in range(40):s.step(0.04);nearest=minf(nearest,s.stage.student.position.distance_to(s.stage.sibylla.position))
	check(nearest>=26.9,"authored NPC route never passes through the stationary player")
	s.stage.sibylla.position=Vector2(850,800);ticks(2)
	check(s.stage.student.path.is_empty(),"blocked NPC resumes once the player yields")
	setup("class_start","classroom",Vector2(760,620));s.stage.student.position=Vector2(700,620);s.stage.student.walk_to([Vector2(820,620)]);s.step(0.8)
	check(s.stage.student.position.distance_to(s.stage.sibylla.position)>=26.9 and s.stage.student.position.x<760,"long frame cannot tunnel an NPC through the player")
	setup("class_start","classroom",Vector2(580,780));s.interact();check(s.mode=="lesson","lesson uses the prepared teaching approach")
	for i in range(700):
		if s.prepared_lesson.stage_kind=="opening":break
		s.step(0.04)
	check(s.stage.sibylla.position.distance_to(s.stage.lecture_spot())<1 and s.student_seat.visible,"the teacher opens the class by the board while the pupil watches from her seat")
	read_to_end();check(s.phase=="class_react" and s.stage.wax_surface.terms==6,"prepared etiquette lesson leads into the canonical refusal")
	setup("prepare","bedroom",Vector2(585,725));s.interact();settle();s.planning.confirm();check(s.mode=="message" and s.stage.writing,"preparation begins at the desk")
	ticks(1.4);await photo("desk_activity");settle();read_to_end()
	setup("return_book","corridor2",Vector2(800,540));s.facts.returned=false;s.interact();settle()
	check(not s.facts.returned and s.stage.book.visible==false,"entering the study does not claim or perform a premature delivery")
	setup("meet","corridor3",Vector2(820,540));s.face_pair(s.stage.sibylla,s.stage.haier)
	check(s.stage.sibylla.facing==3 and s.stage.haier.facing==2,"meeting characters naturally face each other")
	setup("prepare","bedroom",Vector2(775,690));s.interact();settle();check(s.facts.water_can and s.facts.water,"player takes and fills a reusable watering can")
	s.set_region("corridor3",Vector2(430,755));s.interact();check(s.mode=="work","watering has a visible action rather than an instant flag")
	ticks(0.8);await photo("watering");settle()
	check(s.facts.get("plant_3_0",false) and not s.facts.get("plant_3_1",false),"each individual pot has its own completion state")
	s.set_region("corridor2",Vector2(430,755));check(not s.stage.watered[0],"watering upstairs does not silently water downstairs")
	s.set_region("bedroom",Vector2(805,750));key.physical_keycode=KEY_R;s._unhandled_input(key);check(not s.facts.water_can,"returning the can uses the same washstand reach as filling it")
	setup("help_child","child_room",Vector2(760,850));check(s.stage.bed.scale.x>1.4,"Isabelle has a larger bed with a separate room layout")
	await photo("isabelle_room")
	var store=load("res://scripts/play/play_save.gd");setup("morning_done","classroom",Vector2(740,850));s.facts.lesson=true;store.write("auto",s.snapshot())
	var fresh=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(fresh);fresh.set_process(false);fresh.step(21)
	check(fresh.autosave_slot=="preview" and store.read_slot("auto").phase=="morning_done","new tutorial preserves the previous automatic continue point")
	fresh.sound.shutdown();fresh.effects.shutdown();fresh.knock.stop();fresh.knock.stream=null;fresh.queue_free();await process_frame
	var invalid=s.snapshot();invalid.phase="class_react";invalid.region="bedroom";check(not store.valid(invalid),"save validator rejects a classroom task inside the bedroom")
	s.sound.shutdown();s.effects.shutdown();s.knock.stop();s.knock.stream=null;await create_timer(0.2).timeout;s.queue_free();await process_frame;await process_frame
	print("REPAIRS RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
