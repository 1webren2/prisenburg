extends "res://tests/staging_revision_test.gd"
func _initialize():
	super._initialize();result_label="CONTINUITY"
func extra_checks():
	await super.extra_checks()
	setup("escort2","corridor2",Vector2(840,590));s.stage.haier.show();s.stage.haier.position=Vector2(855,550);s.escort_waypoints=[];s.interact()
	check(s.mode=="free","off-axis study knock is rejected instead of hitting outside the door")
	setup("prepare","corridor3",Vector2(870,570));s.interact();ticks(0.3)
	check(s.stage.doors[820].open_fraction==0 and s.stage.sibylla.position.x<870,"side-door interaction approaches the actual handle before opening")
	settle_travel();check(s.region=="bedroom","approach and physical threshold crossing still reach the selected room")
	setup("return_book","corridor2",Vector2(800,540));s.interact();ticks(0.6)
	check(s.stage.doors[800].open_fraction==0 and is_instance_valid(s.door_pose),"returning the book knocks against the closed door before opening")
	check(not s.notice.text.contains("没有回应"),"no-response message is not shown before the wait")
	settle_travel();check(s.region=="study_return","knock and wait complete into the empty study")
	setup("wait_child","corridor3",Vector2(560,540));s.facts.child_ready=false;s.wait_clock=3;s.interact()
	check(s.region=="corridor3" and s.mode=="message" and s.story.lines[0].text.contains("必须进去"),"announcement is spoken while still outside the child's room")
	read_all();check(s.region=="child_room" and s.stage.nightgown.visible,"child is in her linen garment on first entry")
	s.stage.sibylla.position=Vector2(430,600);s.interact()
	for i in range(280):
		if s.mode=="message":break
		s.step(0.04)
	var child=s.stage.get_meta("student")
	check(s.mode=="message" and s.line_index==0 and child.position==s.stage.BED_EDGE and s.stage.nightgown.kind=="nightgown","Isabelle complains about her clothes before they are fixed at the bed edge")
	for i in range(100):
		s.step(0.04);s.advance_dialogue()
		if is_instance_valid(s.stage.helper_pose):break
	check(is_instance_valid(s.stage.helper_pose) and s.stage.helper_pose.visible,"clothing adjustment is performed by both actors at the bedside during the dialogue")
	await furniture_photo("help_in_world")
	var supported=false;var paired=false;var clipped=false;var walked_south=false
	for i in range(900):
		s.step(0.04)
		if s.mode=="work" and s.work.kind=="groom" and s.stage.hand_poses.size()==2:
			var is_stepping=s.stage.guided_legs.size()==4
			supported=supported or (is_stepping and s.stage.nightgown.visible and s.stage.nightgown.lift>0)
			paired=paired or (not is_stepping and child.moving and s.stage.sibylla.moving and s.stage.hand_poses[0].visible and s.stage.hand_poses[1].visible)
			clipped=clipped or s.blocked(s.stage.sibylla.position,s.stage.sibylla) or (not is_stepping and s.blocked(child.position,child))
			walked_south=walked_south or child.position.y>s.stage.BEDSIDE.y+1
		if s.mode=="message" and s.performance.action=="comb":break
		s.advance_dialogue()
	check(supported and paired and not clipped and not walked_south,"assisted descent becomes a direct two-person walk with room for both actors")
	check(s.performance.action=="comb" and child.position==s.stage.MIRROR_SPOT,"the mirror narration begins on arrival and cues the combing action")
	read_all()
	check(s.phase=="lead_child" and not s.stage.nightgown.visible and not is_instance_valid(s.stage.helper_pose),"dressing and combing are complete before the lead-to-class task starts")
	setup("sleep","bedroom",Vector2(490,825));s.facts.luggage=false;s.stage.luggage.hide();s.interact()
	check(s.phase=="sleep" and s.mode=="work","bed interaction does not instantly jump to the morning task")
	check(s.work.kind=="unpack" and not s.notice.text.contains("海尔稍后会来"),"a bag skipped in the opening is handled in one bedtime interaction")
	for i in range(240):
		if s.stage.resting:break
		s.step(0.04)
	check(s.stage.resting and not s.stage.adult_sitting and s.phase=="sleep","Sibylla lies under the duvet before night fades")
	ticks(1.5);check(s.fade.color.a>0.8,"rest is separated from the next day by a full fade")
	await furniture_photo("rest_transition");ticks(2);read_all();check(s.phase=="dress","morning duties arrive only after the rest transition")
	setup("meet","bedroom",Vector2(473,760));s.stage.sibylla.position=Vector2(473,760);s.stage.haier.position=Vector2(473,820);s.stage.haier.show();s.stage.finish_op="seat_both";s.stage._finish_operation()
	var pos=s.stage.seated.position;s.stage._start("sibylla_nod");s.stage.advance(0.2)
	check(s.stage.seated.position!=pos and s.stage.seated.visible,"nod animates the visible seated Sibylla")
	s.stage.advance(0.8);check(s.stage.seated.position==pos,"seated nod restores the planted resting anchor")
	pos=s.stage.haier_seated.position;s.stage._start("haier_glance");s.stage.advance(0.2)
	check(s.stage.haier_seated.position!=pos and s.stage.haier_seated.visible,"seated Haier has a visible response instead of changing a hidden sprite")
	await furniture_photo("seated_response")
	setup("return_book","corridor2",Vector2(500,790));s.facts.book_packed=true
	click_door(s.stage.doors[800]);settle_travel()
	check(s.region=="study_return" and s.mode=="free","clicking the actual study door routes around the planter and reaches the study")
	setup("escort2","corridor2",Vector2(800,552));s.escort_waypoints=[];s.stage.haier.position=Vector2(855,550)
	click_door(s.stage.doors[800])
	check(s.mode=="scene" and s.stage.sibylla.position==Vector2(800,552),"clicking the door panel knocks in place in the original corridor")
	setup("home_prepare","corridor3",Vector2(820,620));s.stage.haier.position=Vector2(820,540);s.stage.haier.show()
	s.interact("home");settle_travel()
	check(s.mode=="free" and s.phase=="home_prepare" and s.region=="corridor3","blocked approach gives back control without advancing the task")
	setup("escort3","corridor3",Vector2(230,735));s.escort_waypoints=[];s.stage.haier.position=s.ESCORT_LANDING
	s.interact();check(s.mode=="free","E beside the staircase cannot change floors outside the treads")
	setup("escort3","corridor3",Vector2(240,715));s.stage.haier.position=Vector2(190,620)
	s.escort_waypoints=[Vector2(175,620),Vector2(175,730)]
	s.held=[KEY_A];ticks(0.5);s.held=[];ticks(4)
	check(s.region=="corridor2" and s.phase=="escort2","standing on the stair before Haier arrives works even with the old escort route")
	setup("escort3","corridor3",Vector2(193,725));s.stage.haier.position=Vector2(190,620)
	s.escort_waypoints=[Vector2(s.ESCORT_LANDING.x,620),s.ESCORT_LANDING]
	check(s.save_game("slot2",false) and s.load_game("slot2"),"waiting on the treads can be restored from a save")
	ticks(4)
	check(s.region=="corridor2" and s.phase=="escort2","loading on the stairs preserves the pending landing rendezvous")
	setup("help_child","corridor3",Vector2(820,560));s.facts.child_ready=false
	s.interact();settle_travel()
	check(s.region=="bedroom" and s.phase=="help_child" and s.save_game("slot2",false),"an allowed detour during the help task can be saved")
	check(s.load_game("slot2") and s.region=="bedroom" and s.phase=="help_child","loading the detour retains the pending task")
	s.interact();ticks(1.3);walk(Vector2(760,475));walk(Vector2(560,550));s.interact();settle_travel()
	check(s.region=="child_room" and s.phase=="help_child","reloaded detour resumes at Isabelle's room")
func click_door(door):
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=door.get_global_transform_with_canvas()*Vector2(0,-57/door.D)
	s._unhandled_input(event)
func settle_travel():
	for i in range(300):
		if s.mode!="travel":return
		s.step(0.04)
