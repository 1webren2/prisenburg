extends "res://tests/narrative_revision_test.gd"
func _initialize():
	super._initialize();result_label="LESSON PLAN"
func extra_checks():
	await super.extra_checks()
	var plans=[]
	for first in ["etiquette","doctrine"]:
		for method in ["steps","whole"]:plans.append({"first":first,"method":method})
	for plan in plans:
		setup("prepare","bedroom",Vector2(585,725));s.facts.prepared=false;s.lesson_plan=s.LessonPlan.DEFAULT.duplicate();act()
		check(s.mode=="choice" and not s.facts.prepared,"planning opens before writing")
		if plan==plans[0]:await photo("lesson_planning")
		s.planning.draft=plan.duplicate();s.planning.refresh();s.planning.confirm();read_all()
		check(s.phase=="sleep" and s.lesson_plan==plan,"night choice becomes the completed lesson plan: "+str(plan))
		check(s.save_game("slot2",false),"prepared plan can be saved")
		s.lesson_plan=s.LessonPlan.DEFAULT.duplicate();s.load_game("slot2")
		check(s.lesson_plan==plan,"loading restores both plan decisions")
		setup("class_start","classroom",Vector2(580,780));s.lesson_plan=plan.duplicate();s.interact()
		var overlaps=false;var wrong_pose=false;var samples=0;var photos={};var spoken=[]
		var auto_mode=plan.method=="whole";s.automatic=auto_mode
		for i in range(20000):
			if s.mode!="lesson":break
			s.step(0.04);samples+=1
			if s.mode!="lesson":break
			overlaps=overlaps or s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,s.stage.student.position,s.stage.student)
			if not s.prepared_lesson.moving():
				var kind=s.prepared_lesson.stage_kind
				wrong_pose=wrong_pose or not s.student_seat.visible or s.stage.student.sprite.visible
				if not kind.is_empty() and s.line_index==spoken.size():spoken.append(s.story.lines[s.line_index].text)
				var ready_to_capture = s.prepared_lesson.age>0.95 if kind=="notes" else s.shown>=s.reading_limit()
				if kind=="corrects_again":ready_to_capture=ready_to_capture and s.prepared_lesson.age>=0.4
				if plan==plans[0] and kind in ["opening","notes","corrects_again"] and ready_to_capture and not photos.has(kind):
					photos[kind]=true;await photo("lesson_"+kind)
			if not auto_mode:s.advance_dialogue()
		check(samples>60 and s.mode=="message" and s.after_message=="class_refusal","a complete lesson precedes refusal under auto/fast reading")
		check(not overlaps and not wrong_pose,"the pupil stays seated during the conversation and both standing spaces are clear")
		check(not s.student_seat.visible and not s.stage.student.path.is_empty(),"the pupil stands and heads for the door on her refusal line")
		check(s.stage.lesson_chair.position==s.stage.SEAT and s.stage.lecture_spot().x==s.stage.SEAT.x and s.stage.lecture_spot().y<s.stage.desk.position.y and s.stage.SEAT.y>s.stage.desk.position.y,"board and teacher face the pupil across her desk, with an actual chair behind her")
		check(s.blocked(s.stage.SEAT,s.stage.sibylla) and not s.blocked(s.stage.SEAT,s.stage.student),"the chair blocks foot traffic but the pupil can get up and return to the same seat")
		check(spoken==s.prepared_lesson.lesson_lines(plan).map(func(line):return line[1]),"the planned etiquette exchange plays in order under either reading mode")
		check(spoken[-6].contains("您的哥哥" if plan.first=="etiquette" else "怎么称呼我") and spoken[-6].begins_with("我们先说头一行" if plan.method=="steps" else "先想想"),"both decisions change the recall question the pupil hears")
		check(spoken[-4].contains("能起来一会儿吗") and spoken[-3].begins_with("请坐好") and spoken[-1].begins_with("兄长"),"recall, refusal to grant a break and correction precede the outburst")
		check(s.stage.wax_surface.terms==6 and s.stage.wax_surface.order[0]==(0 if plan.first=="etiquette" else 1) and s.stage.wax_surface.by_row==(plan.method=="steps"),"both previous-night choices are reflected on the wax tablet")
		read_all();check(s.phase=="class_react","prepared class rejoins the existing door conflict")
	for point in [Vector2(475,596),Vector2(475,670),Vector2(662.6274,627.3726),Vector2(790,725)]:
		setup("class_start","classroom",point)
		s.lesson_plan={"first":"etiquette","method":"steps"}
		if point.x>=790:
			var event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			event.position=s.stage.desk.get_global_transform_with_canvas()*Vector2(0,-28/s.stage.D)
			s._unhandled_input(event)
			check(s.props.pending=="lesson","clicking the lesson desk approaches it from beyond keyboard range")
			for i in range(140):
				if s.props.pending=="":break
				s.step(0.04)
		else:
			check(s.nearest_target()=="lesson","the lesson can be started from desk approach "+str(point))
			s.interact()
		var overlap=false
		for i in range(1600):
			if s.mode!="lesson":break
			s.step(0.04)
			overlap=overlap or s.bodies_overlap(s.stage.sibylla.position,s.stage.sibylla,s.stage.student.position,s.stage.student)
			s.advance_dialogue()
		check(s.mode=="message" and s.after_message=="class_refusal" and not overlap,"side approach completes the first lesson without crossing the pupil: "+str(point))
	setup("class_start","classroom",Vector2(475,596));s.interact()
	s.stage.collision_test=func(_point,_actor):return true
	ticks(1.5)
	check(s.mode=="free" and s.phase=="class_start" and s.student_seat.visible,"a blocked lesson restores control and an actionable starting state")
	setup("sleep","bedroom",Vector2(585,725));var legacy=s.snapshot();legacy.erase("lesson_plan")
	check(s.Store.valid(legacy) and s.Store.write("slot2",legacy),"legacy saves without a plan remain valid")
	s.lesson_plan={"first":"doctrine","method":"whole"};s.load_game("slot2")
	check(s.lesson_plan==s.LessonPlan.DEFAULT,"legacy load receives a stable default plan")
	var invalid=s.snapshot();invalid.lesson_plan={"first":"unknown","method":"steps"}
	check(not s.Store.valid(invalid),"invalid plan values cannot corrupt a save")
	setup("prepare","bedroom",Vector2(585,725));var original=s.lesson_plan.duplicate();s.planning.open();s.planning.draft.first="doctrine";s.planning.panel.hide();s.free_control()
	check(s.lesson_plan==original,"closing planning without confirmation does not change the committed plan")
