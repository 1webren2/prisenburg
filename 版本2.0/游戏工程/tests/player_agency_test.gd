extends SceneTree
var checks=0
var failures=0
var s
var visual=false
var result_label="AGENCY"
func _initialize():run.call_deferred()
func check(value,label):
	checks+=1
	if not value:failures+=1
	print("PASS: " if value else "FAIL: ",label)
func act():
	s.interact()
	for i in range(250):
		if s.mode not in ["travel","work","transition"]:break
		advance_time(0.04)
func advance_time(delta):
	s.step(delta)
func ticks(seconds):
	for i in range(ceili(seconds/0.05)):advance_time(0.05)
func walk(point):
	for wait_frame in range(60):
		if s.mode!="transition":break
		advance_time(0.04)
	var starting_region=s.region
	for i in range(1800):
		if s.mode!="free":break
		if s.region!=starting_region:break
		var delta=point-s.stage.sibylla.position
		if delta.length()<5:break
		var d=Vector2(signf(delta.x),0) if absf(delta.x)>4 else Vector2(0,signf(delta.y))
		s.held=[KEY_D if d.x>0 else KEY_A] if d.x!=0 else [KEY_S if d.y>0 else KEY_W]
		advance_time(0.04)
	s.held=[]
func read_all():
	for i in range(24000):
		if s.mode=="free":return
		advance_time(0.06)
		if s.mode!="free":s.advance_dialogue()
	check(false,"reading returns to player control")
func photo(name):
	if not visual:return
	s.fade.color.a=0;s.hud.sync();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/agency_"+name+".png")==OK,"render "+name)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	s=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(s);await process_frame;s.set_process(false);s.sound.muted=true
	check(s.mode=="free" and s.phase=="room","bedroom starts in genuine player control with a concrete objective")
	check(not s.stage.adult_sitting and s.stage.sibylla.sprite.visible,"adult begins standing with accepted sprite")
	check(not s.stage.haier.visible,"Haier has not appeared inside the room before knocking")
	check(s.blocked(Vector2(270,800),s.stage.sibylla),"room walls reject movement beyond the actual floor")
	check(s.blocked(Vector2(408,760),s.stage.sibylla),"bed footprint blocks feet rather than only drawing a prop")
	check(s.blocked(Vector2(760,100),s.stage.sibylla),"closed doorway cannot bypass the north wall")
	var idle=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(idle);idle.set_process(false);idle.step(21)
	check(idle.phase=="knock" and idle.mode=="free","idle first-time player receives the timed knock without losing control")
	idle.step(30);check(idle.phase=="knock" and not idle.facts.get("clothes",false),"ignoring the knock neither duplicates arrival nor silently delivers clothes")
	idle.sound.shutdown();idle.effects.shutdown();idle.knock.stop();idle.knock.stream=null;idle.queue_free();await process_frame
	act();check(s.facts.get("luggage",false) and s.stage.luggage_owner=="bed","player places luggage on actual support")
	var before=s.stage.sibylla.position;s.held=[KEY_W,KEY_A];ticks(0.2);s.held=[]
	check(s.stage.sibylla.position.x<before.x and is_equal_approx(s.stage.sibylla.position.y,before.y),"last held key selects cardinal motion, without diagonal drift")
	ticks(2.2);check(s.phase=="knock" and s.facts.haier_arrived,"first useful action triggers a single safe knock")
	s.set_paused(true);var clock=s.control_clock;ticks(5);check(s.control_clock==clock,"pause freezes arrival and control timers");s.set_paused(false)
	walk(Vector2(510,910));walk(Vector2(760,910));walk(Vector2(760,550));act()
	check(s.mode=="scene","player opens the door to start the clothes visit")
	read_all();check(s.phase=="meet" and s.mode=="free","summons ends in player control before leaving the bedroom")
	check(s.facts.clothes and s.facts.summoned and not s.stage.haier.visible,"clothes received and Haier waits outside rather than remaining in the room")
	await photo("room_after_visit")
	walk(Vector2(760,560));act();ticks(1.3);walk(Vector2(760,475));read_all()
	check(s.region=="corridor3" and s.phase=="escort3","walking over the threshold meets Haier and starts escort")
	check(s.stage.haier.visible,"guide really exists in the corridor")
	check(s.save_game("slot1",false),"stable escort checkpoint can be saved")
	var saved=s.snapshot();s.facts.test_flag=true;s.load_game("slot1")
	check(s.phase==saved.phase and not s.facts.has("test_flag"),"loading restores quest and facts rather than retaining future state")
	for i in range(16000):
		if s.phase not in ["escort3","escort2"]:break
		if s.mode!="free":break
		if s.escort_waypoints.is_empty():
			walk(Vector2(175,730) if s.phase=="escort3" else Vector2(800,540));act();continue
		var offset=s.stage.haier.position-s.stage.sibylla.position
		if offset.length()>65:
			var d=Vector2(signf(offset.x),0) if absf(offset.x)>10 else Vector2(0,signf(offset.y))
			s.held=[KEY_D if d.x>0 else KEY_A] if d.x!=0 else [KEY_S if d.y>0 else KEY_W]
		else:s.held=[]
		advance_time(0.04)
	s.held=[]
	check(s.mode=="scene" and s.region=="corridor2","real movement follows the guide across floors into the study cue")
	read_all();check(s.phase=="home_record" and s.mode=="free","existing study scene returns a concrete recording task")
	check(s.facts.book,"book is logically received without floating carry art")
	await photo("after_study")
	walk(Vector2(800,730));walk(Vector2(175,730));act();walk(Vector2(820,700));walk(Vector2(820,540));act()
	check(s.region=="bedroom" and s.phase=="record","known stairs and bedroom door provide a playable return route")
	walk(Vector2(760,725));walk(Vector2(585,725));walk(Vector2(585,685));act();read_all()
	check(s.diary==["day1_195","day1_196","day1_197","day1_198","day1_199"] and s.phase=="return_book","diary deterministically selects only approved first-day paragraphs")
	act();check(s.facts.get("book_packed",false) and not s.stage.book_available(),"clickable desk collects the written book into inventory before leaving")
	check(s.save_game("slot2",false),"recorded but not returned progress can be saved")
	walk(Vector2(760,725));walk(Vector2(760,540));act();ticks(1.3);walk(Vector2(760,475))
	walk(Vector2(820,730));walk(Vector2(175,730));act();walk(Vector2(800,730));walk(Vector2(800,540));act()
	check(s.region=="study_return","returning the diary enters the empty study")
	walk(Vector2(800,740));walk(Vector2(500,740));act()
	check(s.phase=="home_prepare" and s.facts.returned and s.stage.book.visible,"one event moves the book from inventory to its supported desk position")
	act();check(s.phase=="home_prepare","repeated interaction cannot duplicate delivery")
	walk(Vector2(800,740));walk(Vector2(800,540));act();walk(Vector2(800,730));walk(Vector2(175,730));act();walk(Vector2(820,730));walk(Vector2(820,540));act()
	walk(Vector2(760,725));walk(Vector2(585,725));walk(Vector2(585,685));act();s.planning.confirm();read_all()
	check(s.phase=="sleep" and s.facts.prepared,"approved preparation has a visible task completion and sleep objective")
	walk(Vector2(585,825));walk(Vector2(490,825));act();read_all()
	check(s.phase=="dress","morning immediately gives an understandable teaching duty")
	walk(Vector2(505,900));walk(Vector2(505,550));walk(Vector2(370,550));act()
	check(s.phase=="wake" and s.outfit=="vest","wardrobe changes the actual model before the wake-up task")
	walk(Vector2(505,700));walk(Vector2(760,700));walk(Vector2(760,550));act();ticks(1.3);walk(Vector2(760,475));walk(Vector2(560,540));act();read_all();ticks(2.1);act();read_all()
	check(s.region=="child_room" and s.phase=="help_child","door response and short wait lead to the child's room without a dead end")
	walk(Vector2(760,920));walk(Vector2(540,920));walk(Vector2(540,855));act();read_all()
	check(s.phase=="lead_child" and s.facts.child_ready,"care is a clothed short scene, then a new escort task")
	walk(Vector2(685,920));walk(Vector2(760,920));walk(Vector2(760,540));act();walk(Vector2(300,550));ticks(5);act()
	check(s.region=="classroom" and s.phase=="class_start","player brings the child to the classroom, not a disconnected demo")
	await photo("classroom")
	walk(Vector2(800,800));walk(Vector2(580,780));act()
	check(s.mode=="lesson","classroom follows the previous night plan without another choice")
	read_all()
	check(s.phase=="class_react","canonical refusal changes the objective rather than reporting quest failure")
	ticks(4);walk(Vector2(800,780));walk(Vector2(800,580));act();read_all()
	walk(Vector2(800,800));ticks(4)
	check(s.phase=="class_continue","Aubrey's intervention returns an actionable continuation")
	walk(Vector2(800,800));walk(Vector2(580,780));act();read_all();act();read_all()
	check(s.phase=="morning_done" and s.facts.lesson,"morning closes truthfully at the current implemented endpoint")
	check(not s.stage.lesson_book.visible and not s.stage.lesson_materials.visible,"packing the lesson clears both the book and teaching materials from the desk")
	var store=load("res://scripts/play/play_save.gd");var data=s.snapshot();data.position=[NAN,0]
	check(not store.valid(data),"non-finite save coordinates are rejected")
	data=s.snapshot();data.phase="future_unknown";check(not store.valid(data),"unknown future quest states cannot corrupt the current run")
	data=s.snapshot();data.facts.returned=false;check(not store.valid(data),"later tasks cannot load without their required earlier delivery")
	data=s.snapshot();data.diary.append("day1_195");check(not store.valid(data),"diary duplication is rejected instead of generating another copy")
	check(s.save_game("slot3",false) and s.save_game("slot3",false),"replacing a slot preserves a valid previous backup")
	if failures>0:
		print("AGENCY EARLY FAILURES: ",failures);s.sound.shutdown();s.effects.shutdown();quit(1);return
	var corrupt=FileAccess.open(store.ROOT+"slot3.json",FileAccess.WRITE);corrupt.store_string("{broken");corrupt.close()
	check(store.read_slot("slot3").phase=="morning_done","damaged current slot recovers the last valid backup")
	s.mode="message";check(not s.save_game("slot3",false),"cannot serialize a half-finished narrative action");s.mode="free"
	check(not s.objective.text.is_empty(),"every completed segment still has an explicit objective or endpoint")
	await photo("morning_end")
	s.sound.shutdown();s.effects.shutdown();s.knock.stop();s.knock.stream=null;s.queue_free();await process_frame;await process_frame;await create_timer(0.2).timeout
	print(result_label+" RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
