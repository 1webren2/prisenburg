extends SceneTree
var s
var checks=0
var failures=0
var visual=false
func _initialize():run.call_deferred()
func check(ok,text):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",text)
func setup(phase,region,point):
	preload("res://scripts/debug/story_catalog.gd").fixture(s,phase,region,{"first":"etiquette","method":"steps"})
	s.stage.sibylla.position=point;s.automatic=false
func ticks(seconds):
	for i in range(ceili(seconds/0.04)):s.step(0.04)
func finish():
	for i in range(16000):
		if s.mode=="free":return
		s.step(0.04);s.advance_dialogue()
	check(false,"scene returns to free movement")
func photo(name):
	if not visual:return
	s.hud.sync();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/daily_"+name+".png")==OK,"render "+name)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	s=load("res://scenes/player_chapter.tscn").instantiate();root.add_child(s);await process_frame;s.set_process(false);s.checkpoint_ready=false;s.sound.muted=true
	setup("escort2","corridor2",Vector2(800,540));var corridor=s.stage;var hero=s.stage.sibylla;s.play_study();ticks(0.4)
	check(s.stage.corridor_backdrop==corridor and s.stage.sibylla==hero,"knocking keeps the actual corridor and actor instead of changing the shot")
	check(s.fade.color.a==0,"knocking does not restart a scene fade")
	await photo("same_corridor_knock");finish()
	setup("home_record","corridor2",Vector2(175,680));s.held=[KEY_S];ticks(0.24);s.held=[]
	check(s.mode=="transition","walking into the stair treads triggers without E")
	ticks(1);check(s.region=="corridor3" and s.mode=="free","automatic stairs arrive safely on the next floor")
	ticks(1);check(s.region=="corridor3","arrival cannot immediately bounce back down the stairs")
	var travel=[]
	for dir in [Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2.LEFT]:
		setup("record","bedroom",Vector2(650,950));var start=s.stage.sibylla.global_position
		for i in range(5):s.move_actor(s.stage.sibylla,dir,0.1,true)
		travel.append(s.stage.sibylla.global_position.distance_to(start))
	check(absf(travel.max()-travel.min())<0.05,"all four directions have equal on-screen movement distance "+str(travel))
	setup("record","bedroom",Vector2(585,685));s.interact();ticks(1.4);await photo("writing_chair");ticks(3.1)
	check(s.mode=="journal" and s.journal.visible and s.stage.writing,"journal opens as a whole book while the character sits writing")
	check(s.stage.desk.position.y==560 and s.stage.sibylla.position==s.stage.desk.position+Vector2(0,50),"desk is by the window and writing uses its chair")
	await photo("journal_book");s.journal.close();check(s.phase=="return_book" and s.facts.written,"closing the book completes the diary once")
	setup("sleep","bedroom",Vector2(505,900));check(s.nearest_target()=="bed","bed has a broad reachable interaction edge")
	s.interact();ticks(7.5)
	check(s.stage.resting and not s.stage.seated.visible and s.stage.daily_pose.kind=="sleep","rest uses only a head on the pillow under the bedcovers")
	await photo("sleeping");finish();check(s.phase=="dress","sleep still connects to the morning duty")
	setup("help_child","child_room",Vector2(540,855));var child=s.stage.get_meta("student")
	check(s.stage.nightgown.visible and not child.sprite.visible,"morning begins in a fully covered nightgown while dressing")
	await photo("nightgown");s.interact();ticks(1.5)
	check(not s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,child.position,child),"dressing has two separate natural body contacts")
	await photo("dressing");finish()
	check(s.phase=="lead_child" and s.facts.child_ready and child.position==Vector2(670,590),"hair care ends at the vanity before the escort begins")
	check(not s.blocked(child.position,child),"mirror position does not overlap the central table")
	check(str(s.Dialogues.data.blocks.help).contains("哥哥最喜欢我的头发了"),"original hair conversation is restored")
	await photo("at_mirror")
	var initial=child.position;s.held=[KEY_S];ticks(0.6);s.held=[KEY_D];ticks(0.45);s.held=[];ticks(2)
	check(child.position.distance_to(initial)>15,"child follows inside her room after the invitation")
	check(not s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,child.position,child),"following preserves body separation")
	await photo("following")
	setup("class_start","classroom",Vector2(580,780));s.interact()
	for i in range(1200):
		s.step(0.04);s.advance_dialogue()
		if s.prepared_lesson.stage_kind=="notes" and s.prepared_lesson.age>0.8:break
	check(s.stage.note_pose.visible and s.student_seat.visible and s.stage.wax_surface.terms>0,"etiquette builds up the notes while the pupil stays seated")
	await photo("etiquette_notes");finish();check(s.phase=="class_react","etiquette reaches the source refusal")
	for first in ["etiquette","doctrine"]:
		for method in ["steps","whole"]:
			setup("class_start","classroom",Vector2(580,780));s.lesson_plan={"first":first,"method":method};s.interact();finish()
			check(s.phase=="class_react" and s.stage.wax_surface.terms==6,"the etiquette lesson completes for both preparation settings: "+first+" / "+method)
	setup("lead_child","child_room",Vector2(685,665));var pupil=s.stage.get_meta("student");pupil.position=Vector2(670,590)
	var contact=false
	for turn in [[KEY_S,0.8],[KEY_D,0.7],[KEY_W,0.35],[KEY_S,0.35]]:
		s.held=[turn[0]]
		for i in range(ceili(turn[1]/0.04)):
			s.step(0.04);contact=contact or s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,pupil.position,pupil)
	s.held=[];ticks(1)
	check(not contact and not s.blocked(pupil.position,pupil),"follower avoids furniture and player during room turns")
	s.sound.shutdown();s.effects.shutdown();s.knock.stop();s.knock.stream=null;s.queue_free();await process_frame;await process_frame;await create_timer(0.1).timeout
	print("DAILY LIFE RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
