extends "res://tests/continuity_revision_test.gd"
func _initialize():
	super._initialize();result_label="NARRATIVE"
func extra_checks():
	await super.extra_checks()
	setup("home_record","corridor2",Vector2(175,710));s.fade.color.a=0;s.stair_armed=true;s.held=[KEY_S];s.step(0.04);s.held=[]
	check(s.mode=="transition" and s.region=="corridor2","stairs retain the old region during fade-out")
	ticks(0.2);check(s.fade.color.a>0.4 and s.region=="corridor2","outgoing stairs fade before replacing architecture")
	ticks(0.22);check(s.region=="corridor3" and s.fade.color.a>0.95,"region changes behind full black")
	ticks(0.5);check(s.mode=="free" and s.fade.color.a==0,"fade-in finishes before movement returns")
	setup("wait_child","corridor3",Vector2(560,540));s.facts.child_ready=false;s.wait_clock=3;s.interact();read_all()
	check(not str(s.story).contains("你赶到床边帮她") and not s.facts.child_ready,"entry text discovers the tangle without pre-completing the help task")
	for auto_mode in [false,true]:
		setup("class_react","classroom",Vector2(740,650));s.automatic=auto_mode
		s.say(s.Dialogues.data.blocks.class_intervention,"class_intervention")
		for i in range(8000):
			if s.story.lines[s.line_index].speaker=="奥布里":break
			s.step(0.04)
			if not auto_mode:s.advance_dialogue()
		check(s.performance.concealed() and not s.stage.aubrey.visible,"Aubrey entry starts behind a closed door: "+str(auto_mode))
		var line=s.line_index
		for i in range(20):s.advance_dialogue()
		check(s.line_index==line,"rapid input cannot overtake the entry: "+str(auto_mode))
		ticks(3.0)
		check(s.stage.aubrey.visible and s.stage.aubrey.path.is_empty(),"Aubrey reaches the conversation before his line proceeds: "+str(auto_mode))
		s.automatic=false;read_all();ticks(5)
		check(s.phase=="class_continue","intervention returns to seated learning: "+str(auto_mode))
		setup("class_continue","classroom",Vector2(580,780));s.say(s.Dialogues.data.blocks.lesson_end,"lesson_end")
		for i in range(2000):
			if s.story.lines[s.line_index].text.begins_with("你僵住"):break
			s.step(0.04);s.advance_dialogue()
		line=s.line_index
		for i in range(10):s.advance_dialogue()
		check(s.line_index==line,"father topic retains a physical hesitation even under repeated clicks")
		for i in range(2000):
			if s.story.lines[s.line_index].speaker=="海尔":break
			s.step(0.04);s.advance_dialogue()
		ticks(1.3)
		check(not s.stage.haier.visible and s.stage.doors[820].open_fraction==0,"lunch reminder remains outside the closed door")
		for i in range(2000):
			if s.performance.action=="student_door":break
			s.step(0.04);s.advance_dialogue()
		var open_too_soon=false
		for i in range(250):
			s.step(0.04)
			if s.stage.doors[820].open_fraction>0 and s.stage.student.position.distance_to(Vector2(800,535))>4:open_too_soon=true
			if not s.performance.busy():break
		check(not open_too_soon and s.stage.haier.visible,"pupil reaches the handle before opening and revealing Haier")
		read_all();ticks(6)
		check(not s.stage.student.visible and not s.stage.haier.visible,"pupil and maid leave without an indoor Haier detour")
	setup("prepare","bedroom",Vector2(585,725));act();s.planning.confirm()
	check(s.mode=="message" and s.line_index==0 and s.stage.writing,"preparation thinking is presented at the desk before writing")
	ticks(0.8);s.shown=s.story.lines[0].text.length();s.advance_dialogue()
	check(s.line_index==1 and s.stage.preparation_tablet.visible and s.stage.preparation_candle.visible,"the writing paragraph has the tablet and candle on the desk")
	ticks(1.5);check(s.stage.daily_pose.visible and s.stage.daily_pose.key>0,"the seated character visibly writes during the paragraph")
	read_all();check(s.phase=="sleep" and s.stage.modulate.r<0.8,"completed preparation ends with the lamp fading and a sleep task")
