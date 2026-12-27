extends "res://scripts/opening_bedroom.gd"
const DiaryRules=preload("res://scripts/play/diary_rules.gd")
const ChildRoom=preload("res://scripts/play/child_room.gd")
const VisitRoom=preload("res://scripts/play/bedroom_visit_stage.gd")
const Furniture=preload("res://scripts/play/furniture_layout.gd")
const Area=preload("res://scripts/play/house_area.gd")
const Store=preload("res://scripts/play/play_save.gd")
const Study=preload("res://scripts/play/study_room.gd")
const Dialogues=preload("res://data/play/chapter_dialogues.json")
const Notes=preload("res://data/play/first_day.json")
const Lunch=preload("res://data/play/lunch.json")
const LunchHall=preload("res://scripts/play/lunch_hall.gd")
const LaundryRoom=preload("res://scripts/play/laundry_room.gd")
const LunchGarden=preload("res://scripts/play/lunch_garden.gd")
const LUNCH_STAIRS=Rect2(927,714,72,82)
var phase="room"
var region="bedroom"
var mode="free"
var facts={}
var diary=[]
var outfit="everyday"
var held=[]
var control_clock=0.0
var wait_clock=0.0
var after_message=""
var scene_result=""
var objective: Label
var prompt: Label
var notice: Label
var save_status: Label
var return_room_button: Button
var morning_ambience=false
var notice_age=0.0
var current_target=""
var checkpoint_ready=false
var startup=true
var can_move=true
var portal_open=false
var escort_waypoints=[]
var scene_sequence=0
var loading=false
var fade_age=0.0
var steps_distance=0.0
var student_seat: Sprite2D
var autosave_slot="auto"
var pending_travel={}
var work={}
var water_action: Node2D
var frame_tick=0.0
var waiting_student={}
var door_pose: Sprite2D
var performance=preload("res://scripts/play/chapter_performance.gd").new()
var region_transition={}
const LessonPlan=preload("res://scripts/play/lesson_plan.gd")
var lesson_plan=LessonPlan.DEFAULT.duplicate()
var planning=LessonPlan.new()
var prepared_lesson=preload("res://scripts/play/prepared_lesson.gd").new()
var follower=preload("res://scripts/play/path_follower.gd").new()
var follow_stage
var stair_armed=false
var journal
var props=preload("res://scripts/play/prop_interaction.gd").new()
const KEYS={KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN,KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT}
const STAIR_ENTRY=Rect2(140,714,72,82)
const STAIR_APPROACH=Rect2(134,700,82,104)
const ESCORT_LANDING=Vector2(237,680)
const OBJECTIVES={
	"room":"先放下行李 · 到床边按 E", "knock":"给海尔开门 · 到门口按 E",
	"meet":"出门与海尔会合", "escort3":"跟上海尔 · 前往二楼书房", "escort2":"跟上海尔 · 前往书房",
	"home_record":"回到三楼房间，记录今天的事", "record":"在书桌前记录今天的事",
	"return_book":"把厚本放回二楼书房的桌边", "home_prepare":"回房准备明天的课",
	"prepare":"在书桌前准备明天的课", "sleep":"课程已备好 · 上床休息",
	"dress":"今天要为伊莎贝尔上课 · 换上教师服", "wake":"到隔壁叫伊莎贝尔起床",
	"wait_child":"再问问伊莎贝尔是否需要帮助", "help_child":"帮助伊莎贝尔整理好衣服",
	"lead_child":"带伊莎贝尔去三楼外侧的教室", "class_start":"到课桌前开始第一堂礼仪课", "class_show":"选择本节课的示范方式", "class_try":"回应伊莎贝尔", "class_return":"等伊莎贝尔回座后继续上课",
	"class_react":"到门边回应伊莎贝尔", "class_continue":"回到桌边，继续今天的课",
	"class_pack":"收好课桌上的教典，再收左侧小桌的蜡版", "morning_done":"离开教室，回房换女仆服",
	"lunch_change":"到衣柜前换女仆服", "lunch_down":"下楼去一楼大厅", "lunch_pickup":"去餐桌旁找海尔",
	"lunch_outside":"带海尔从大厅南主门去外院", "lunch_meal":"到树荫下坐下吃饭",
	"lunch_return":"与海尔回大厅", "lunch_done":"午间的留饭与玩偶剧情已结束 · 可保存或打开菜单"}

func _ready():
	props.game=self
	performance.game=self
	planning.game=self;prepared_lesson.game=self
	auto_continue_study=false
	super._ready()
	get_window().title="普里森堡 · 西比拉的第一夜与次日"
	objective=hud.label("",19);hud.add_child(objective);objective.position=Vector2(32,66)
	prompt=hud.label("",18);hud.add_child(prompt);prompt.position=Vector2(32,108)
	notice=hud.label("",17);hud.add_child(notice);notice.position=Vector2(32,140)
	return_room_button=hud.button("R  直接回房",return_room_after_book);hud.add_child(return_room_button)
	return_room_button.position=Vector2(32,176);return_room_button.hide()
	var task_skin=StyleBoxFlat.new();task_skin.bg_color=Color(0.06,0.09,0.10,0.91);task_skin.content_margin_left=12;task_skin.content_margin_top=6;task_skin.content_margin_right=12;task_skin.content_margin_bottom=6
	for item in [objective,prompt,notice]:item.add_theme_stylebox_override("normal",task_skin)
	var saves=hud.column(hud.tabs);saves.name="进度"
	saves.add_child(hud.button("保存到槽一  F5",func():save_game("slot1")))
	saves.add_child(hud.button("读取槽一  F9",func():load_game("slot1")))
	for slot in ["slot2","slot3"]:
		var title={"slot2":"槽二","slot3":"槽三"}[slot]
		saves.add_child(hud.button("保存到"+title,func():save_game(slot)))
		saves.add_child(hud.button("读取"+title,func():load_game(slot)))
	saves.add_child(hud.button("继续自动检查点",func():load_game("auto")))
	saves.add_child(hud.button("继续独立试玩",func():load_game("preview")))
	save_status=hud.label("",16);save_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;saves.add_child(save_status)
	set_region("bedroom",Vector2(505,820))
	startup=false;checkpoint_ready=true;update_ui()
	journal=preload("res://scripts/play/journal_book.gd").new();hud.add_child(journal);journal.hide()
	var resume="--continue-play" in OS.get_cmdline_user_args() or get_tree().root.has_meta("resume_formal_game")
	get_tree().root.remove_meta("resume_formal_game")
	if not resume and Store.read_slot("auto")!=null:
		autosave_slot="preview"
		toast("已有继续进度。本次另开试玩，旧继续点不会被覆盖。")
	if resume:load_game("auto")
	elif autosave_slot=="preview":toast("已保留原继续点；本次是独立试玩。方向键移动，E交互。")
	else:toast("方向键 / WASD 移动，靠近物件按 E。F5 保存，F9 读取。")
	if "--opening-smoke" in OS.get_cmdline_user_args():get_tree().create_timer(1).timeout.connect(request_quit)

func refresh_portrait():
	if portrait_frame==null:return
	var who=story.lines[line_index].speaker
	var files={"西比拉":"sibylla","海尔":"haier","奥布里":"aubrey","伊莎贝尔":"isabelle","布朗管家":"brown"}
	portrait_frame.visible=portraits_enabled and mode!="free" and files.has(who)
	if not portrait_frame.visible:return
	if who=="西比拉" and outfit=="servant":
		var servant=preload("res://assets/portraits/opening/sibylla_servant_v2.png")
		var servant_crop=AtlasTexture.new()
		servant_crop.atlas=servant;servant_crop.region=Rect2(0,4,servant.get_width(),servant.get_width()*1.35)
		portrait.texture=servant_crop
		return
	var tex=load("res://assets/portraits/opening/"+files[who]+"_cutout.png")
	var crop=AtlasTexture.new();crop.atlas=tex;crop.region=Rect2(0,0,tex.get_width(),minf(tex.get_height(),tex.get_width()*1.35));portrait.texture=crop

func set_region(id,point):
	var previous_region=region
	performance.reset()
	props.cancel()
	# An old stage can await deletion for a frame during debugger jumps.
	# Its action sprite must never be reused by the next room.
	water_action=null
	follow_stage=null;stair_armed=false
	if mode!='travel':pending_travel={}
	if stage!=null:
		if not loading and region=="corridor3" and phase=="lead_child":waiting_student={"position":stage.student.position}
		world.remove_child(stage);stage.queue_free()
	region=id;
	if notice!=null:notice.hide();notice.text="";notice_age=0
	portal_open=false;held.clear();room_last_positions.clear();room_travel=[0.0,0.0];last_performed=0
	if id in ["bedroom","child_room"]:
		stage=ChildRoom.new() if id=="child_room" else VisitRoom.new();world.add_child(stage);stage._stand_adult()
		stage.luggage_owner="bed" if facts.get("luggage",false) else "sibylla"
		if facts.get("luggage",false):stage.finish_op="luggage_bed";stage._finish_operation()
		if facts.get("clothes",false):stage.clothes_owner="desk";stage.clothes.reparent(stage.desk,false);stage.clothes.position=Vector2(0,-40/stage.D);stage.clothes.show()
		stage.haier.hide()
		if id=="child_room":
			stage.luggage.hide();stage.clothes.hide()
			var child=stage.actor("res://assets/characters/isabelle/walk_child_v4.png",stage.BEDSIDE if facts.get("child_ready",false) else stage.BED_EDGE,"res://assets/characters/isabelle/standing_child_v3.png");stage.set_meta("student",child)
			stage.show_tangle(child,facts.get("child_ready",false))
	elif id=="study_return":
		stage=Study.new();world.add_child(stage);stage.enter_room();stage.sibylla.path.clear();stage.haier.hide();stage.aubrey.hide();stage.pose_a.hide();stage.pose_a_upper.hide();stage.hand.hide();stage.door_target=0;stage.door.open_fraction=0
		stage.book.visible=facts.get("returned",false)
	elif id=="lunch_hall" or id=="lunch_garden":
		stage=LunchHall.new() if id=="lunch_hall" else LunchGarden.new()
		world.add_child(stage)
		if id=="lunch_hall":
			stage.tray.visible=phase=="lunch_pickup"
			if phase=="lunch_done":stage.haier.position=LunchHall.RETURN_HAIER;stage.haier.face(3)
			if previous_region=="laundry_room" and phase=="lunch_outside":
				stage.haier.position=LunchHall.HallPlan.WASH_HALL_RETURN+Vector2(61,7)
		else:
			stage.tray.bread=phase!="lunch_return"
			stage.tray.porridge=phase!="lunch_return"
	elif id=="laundry_room":
		stage=LaundryRoom.new()
		world.add_child(stage)
		stage.haier.visible=phase=="lunch_outside"
	else:
		stage=Area.new();stage.kind=id;world.add_child(stage);stage.collision_test=blocked
		for i in range(2):stage.set_plant_watered(i,facts.get(plant_key(i),false))
		if phase in ["escort3","escort2","meet"]:
			stage.haier.show();stage.haier.position=point+Vector2(-65,25)
		if phase in ["lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"]:
			stage.student.show();stage.student.position=Vector2(clampf(point.x+65,180,960),clampf(point.y+50,530,770))
			if id=="corridor3" and phase=="lead_child" and not waiting_student.is_empty():stage.student.position=waiting_student.position
		if id=="classroom":
			if phase=="morning_done":stage.student.hide()
			stage.student.position=stage.SEAT if phase!="class_react" else Vector2(800,540)
			make_student_seat()
			stage.lesson_book.visible=phase not in ["class_start","morning_done"]
			stage.lesson_materials.visible=phase!="morning_done"
			stage.teacher_book.visible=phase!="morning_done"
			if phase in ["class_try","class_react","class_return","class_continue","class_pack"]:
				stage.show_lesson_notes(lesson_plan,6)
	stage.sibylla.position=point;stage.sibylla.path.clear();stage.sibylla.face(1)
	for person in scene_actors().values():configure_body(person)
	Furniture.install(stage,id)
	if id=="bedroom":stage.sync_belongings(facts,phase)
	apply_outfit()
	place_player(point)
	camera.position=Vector2(576,350);camera.zoom=Vector2.ONE
	if region=="lunch_hall":
		stage.update_visibility(0.0)
		LunchHall.HallPlan.frame_player(camera,stage.sibylla,0.0)
	elif region=="laundry_room":
		stage.frame(camera)
	fade_age=0.0;fade.color.a=1
	update_ui()
	if checkpoint_ready and not loading and not startup and mode=="free" and phase not in ["escort3","escort2"]:save_game(autosave_slot,false)

func make_student_seat():
	# The marker records occupancy independently of the chair's floor position.
	student_seat=Sprite2D.new();stage.student.add_child(student_seat)
	set_pupil_seated(phase in ["class_start","class_try","class_continue"])

func set_pupil_seated(seated: bool):
	student_seat.visible=seated
	stage.student.sprite.visible=not seated
	stage.lesson_chair.dress_seat(seated)
	if seated:stage.student.face(1)

func apply_outfit():
	stage.sibylla.select_atlas("res://assets/characters/sibylla/walk_"+outfit+"_v7.png");stage.sibylla.speed=105
	stage.sibylla.face(stage.sibylla.facing)

func set_phase(value,save=true):
	phase=value;control_clock=0;held.clear();update_ui()
	if save and checkpoint_ready and mode=="free":save_game(autosave_slot,false)

func free_control():
	performance.reset();region_transition={}
	mode="free";completed=false;held.clear();stage.sibylla.path.clear()
	dialogue.hide();portrait_frame.hide();end_panel.hide();hud.source="";hud.layout_key=[]
	if prompt!=null:prompt.text=""
	stage.sibylla.face(stage.sibylla.facing);update_ui()

func toast(text):
	if notice==null:return
	notice.text=text;notice_age=5;notice.show()
	if paused and save_status!=null:save_status.text=text

func update_ui():
	if objective==null:return
	return_room_button.visible=mode=="free" and not paused and phase=="home_prepare" and region=="study_return"
	objective.text=current_objective()
	var morning=phase.begins_with("lunch_") or phase in ["dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"]
	if morning!=morning_ambience or sound.indoor_rain_target<0:
		morning_ambience=morning
		sound.indoor_mix(0.0 if morning else 0.14,0.56 if morning else 0.0)
		if morning and not sound.music.playing:sound.music.play()
		elif not morning:sound.music.stop()
	chapter.text=("第二天" if morning else "第一天")+" · "+{"bedroom":"西比拉的房间","child_room":"伊莎贝尔的房间","corridor3":"三楼走廊","corridor2":"二楼走廊","study_return":"书房","classroom":"教室","lunch_hall":"一楼大厅","lunch_garden":"外院树荫","laundry_room":"洗衣房"}.get(region,"书房")

func say(items,result=""):
	performance.reset()
	mode="message";after_message=result;completed=false;held.clear();scene_sequence+=1
	var lines=[]
	for i in range(items.size()):
		var item=items[i];var who=item[0];var text=item[1]
		lines.append({"id":"play_"+str(scene_sequence)+"_"+str(i),"source_paragraph":0,"speaker":who,"text":text,"kind":"narration" if who in ["旁白","手记","事务"] else "dialogue","read_seconds":maxf(2.4,text.length()/7.0+1.2)})
	story={"lines":lines};current_node={"title":chapter.text,"lines":lines};show_line(0);dialogue.show()
	if performance.concealed():dialogue.hide();portrait_frame.hide()

func show_line(index):
	super.show_line(index)
	if not startup and mode=="message":
		var line=story.lines[index]
		performance.begin(performance.cue(after_message,index,line.speaker,line.text))

func play_visit():
	elapsed=maxf(elapsed,1.0)
	mode="scene";scene_result="visit_done";completed=false;held.clear()
	story=JSON.parse_string(FileAccess.get_file_as_string("res://data/play/bedroom_visit.json"))
	stage.sibylla.face(1);stage.haier.hide();stage.haier.position=Vector2(760,452)
	enter_node(story.entry);dialogue.show()

func play_study():
	elapsed=maxf(elapsed,1.0)
	mode="scene";scene_result="study_done";completed=false;held.clear()
	var at=stage.sibylla.position;var guide=stage.haier.position
	var corridor=stage;stage=Study.new();world.add_child(stage);stage.keep_corridor(corridor)
	stage.sibylla.position=at;stage.haier.position=guide
	story=JSON.parse_string(FileAccess.get_file_as_string("res://data/play/study_visit.json"))
	# The approach has already been performed by the player. Keep the original
	# cue and the physical knock, but do not replay the walk to the room.
	story.nodes[0].lines[0].actions=story.nodes[0].lines[0].actions.filter(func(a):return a.event not in ["approach","knock_study"])
	stage.enqueue("knock_study")
	enter_node(story.entry);dialogue.show();room_last_positions.clear();last_performed=0

func advance_dialogue():
	if startup:return
	if mode=="journal":
		if not paused:journal.close()
		return
	if not paused and mode=="lesson":prepared_lesson.input_continue();return
	if paused or mode in ["free","work","travel","choice","transition"]:return
	if mode=="scene":super.advance_dialogue();return
	if performance.concealed():return
	if hud.reveal_or_page():return
	if shown<story.lines[line_index].text.length():shown=story.lines[line_index].text.length();hud.sync();return
	if performance.busy():hint_label.text="稍候 · 动作演出中";return
	hud.capture_history()
	if line_index+1<story.lines.size():show_line(line_index+1);return
	var result=after_message;free_control();finish_message(result)

func finish_message(result):
	match result:
		"escort":
			set_phase("escort3",false);escort_waypoints=[Vector2(750,620),Vector2(ESCORT_LANDING.x,620),ESCORT_LANDING]
		"diary":
			diary=DiaryRules.select_entries(Notes.data.diary,facts).map(func(e):return e.id);facts.written=true;facts.book_packed=false;stage.sync_belongings(facts,"return_book");set_phase("return_book",false)
		"prep":facts.prepared=true;set_phase("sleep",false)
		"groom_start":
			start_work("groom",0.0)
			stage.begin_guided_walk()
		"morning":set_phase("dress",false)
		"child_response":wait_clock=0;set_phase("wait_child",false)
		"help":facts.child_ready=true;set_phase("lead_child",false)
		"enter_child":travel_door("child_room",Vector2(760,540),560)
		"class_refusal":
			set_phase("class_react",false);set_pupil_seated(false)
			if stage.student.position.distance_to(Vector2(800,540))>5 and stage.student.path.is_empty():
				stage.pupil_to_door(Vector2(800,540))
		"class_intervention":
			stage.exit_active=true;stage.doors[820].open_fraction=1
			stage.aubrey.walk_to([Vector2(842,475),Vector2(820,475)])
			set_pupil_seated(false);stage.pupil_to_seat();set_phase("class_return",false)
		"lesson_end":
			facts.lesson=true;set_phase("class_pack",false);set_pupil_seated(false)
			stage.exit_active=true;stage.haier_arriving=false;stage.doors[820].open_fraction=1
			stage.student.walk_to([Vector2(800,475)])
			# Haier stays outside, leaving only after the pupil crosses.
			stage.haier.path.clear()
		"finished":
			stage.lesson_book.hide()
			stage.lesson_materials.hide()
			stage.teacher_open_book.hide();stage.wax_surface.hide()
			set_phase("morning_done",false)
		"lunch_hall":
			set_phase("lunch_outside",false)
		"lunch_toy":
			start_work("lunch_stand",0.47)
	update_ui()
	if result=="prep":stage.end_writing()
	if mode=="free":save_game(autosave_slot,false)

func finish_scene():
	var result=scene_result;free_control()
	if result=="visit_done":
		facts.clothes=true;facts.summoned=true;set_phase("meet",false)
		stage._stand_adult();stage.haier.hide();stage.sibylla.position=Vector2(690,560)
		save_game(autosave_slot,false)
	elif result=="study_done":
		facts.book=true;set_phase("home_record",false);transition_region("corridor2",Vector2(800,550))

func transition_region(destination,point,escort=false,meet=false):
	mode="transition";held.clear();dialogue.hide();portrait_frame.hide()
	region_transition={"destination":destination,"point":point,"clock":0.0,"changed":false,"escort":escort,"meet":meet}

func advance_region_transition(delta):
	region_transition.clock+=delta
	var t=region_transition.clock
	var descending: bool=region_transition.destination=="lunch_hall" and region_transition.point==LunchHall.STAIR_ENTRY
	if not region_transition.changed:
		fade.color.a=minf(1,t/0.35)
		if t<0.4:return
		set_region(region_transition.destination,region_transition.point)
		if descending:
			stage.sibylla.walk_to([LunchHall.ARRIVAL])
			stage.sibylla.face(0)
		elif region=="lunch_hall" and stage.sibylla.position.distance_to(LunchHall.HallPlan.WASH_HALL_RETURN)<20:
			stage.sibylla.face(0)
		if region_transition.escort:
			stage.haier.position=Vector2(240,620);escort_waypoints=[Vector2(800,620),Vector2(855,620),Vector2(855,550)]
		region_transition.changed=true;region_transition.clock=0;return
	fade.color.a=maxf(0,1-t/0.45)
	if descending:
		stage.advance(delta)
		stage.update_visibility(delta)
		LunchHall.HallPlan.frame_player(camera,stage.sibylla,delta)
	if t<0.45 or (descending and not stage.sibylla.path.is_empty()):return
	var meet=region_transition.meet
	free_control();fade_age=1;fade.color.a=0
	if meet:face_pair(stage.sibylla,stage.haier);say(Dialogues.data.blocks.escort,"escort")
	else:save_game(autosave_slot,false)

func _input(event):
	if startup:return
	if event is InputEventKey and not event.echo:
		var key=event.physical_keycode
		if KEYS.has(key):
			held.erase(key)
			if event.pressed and mode=="free" and not paused:held.append(key)
			if event.pressed:props.cancel()
	if mode!="free":super._input(event)

func _unhandled_input(event):
	if not startup and not paused and mode=="free" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var point=stage.get_global_transform_with_canvas().affine_inverse()*event.position
		var target=props.hit(point)
		if target!="":props.request(target);get_viewport().set_input_as_handled()
		return
	if startup or not event is InputEventKey or not event.pressed or event.echo:return
	var key=event.physical_keycode
	if mode=="journal" and key==KEY_ESCAPE:journal.close();get_viewport().set_input_as_handled();return
	if key==KEY_ESCAPE:set_paused(not paused);get_viewport().set_input_as_handled();return
	if paused:return
	if key==KEY_F5:save_game("slot1");get_viewport().set_input_as_handled();return
	if key==KEY_F9:load_game("slot1");get_viewport().set_input_as_handled();return
	if mode=="free":
		if key==KEY_R and phase=="home_prepare" and region=="study_return":
			return_room_after_book();get_viewport().set_input_as_handled()
		elif key==KEY_R and region=="bedroom" and facts.get("water_can",false):
			if props.reachable("water"):
				return_watering_can()
			else:
				toast("靠近洗漱台后按 R 归还水壶。")
			get_viewport().set_input_as_handled()
		elif key==KEY_E:interact();get_viewport().set_input_as_handled()
		elif key==KEY_J:say([["事务",current_objective()]])
	elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:advance_dialogue();get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:held.clear()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:request_quit()

func set_paused(value):
	held.clear();super.set_paused(value)
	update_ui()

func _process(delta):
	if startup:return
	step(delta)

func step(delta):
	if startup or paused:return
	objective.visible=mode=="free"
	prompt.visible=mode=="free" and not paused
	frame_tick+=delta
	if region=="lunch_hall" and mode!="transition":
		stage.update_visibility(delta)
		LunchHall.HallPlan.frame_player(camera,stage.sibylla,delta)
	if mode=="transition":advance_region_transition(delta);return
	if mode=="travel":advance_travel(delta);return
	if mode=="work":advance_work(delta);return
	if mode=="choice":return
	if region=="laundry_room":
		stage.frame(camera)
	elif region!="lunch_hall":
		camera.position.y=maxf(350,stage.sibylla.global_position.y-get_viewport_rect().size.y/2+52)
		camera.force_update_scroll()
	fade_age+=delta;fade.color.a=maxf(0,1-fade_age/0.45)
	notice_age=maxf(0,notice_age-delta)
	if notice_age==0:notice.text="";notice.hide()
	if mode=="scene":
		super.step(delta)
		if stage.has_method("update_action_art"):stage.update_action_art();fade.color.a=maxf(fade.color.a,stage.transition_alpha)
		if completed:finish_scene()
		return
	if mode=="free" and props.pending!="":props.advance(delta);update_ui();return
	stage.advance(delta)
	if mode=="lesson":prepared_lesson.advance(delta);return
	if region=="classroom" and phase in ["class_return","class_start"] and not student_seat.visible:
		update_pupil_seating(delta)
	if region=="classroom" and stage.aubrey.visible and stage.aubrey.path.is_empty() and stage.aubrey.position.y<520:stage.aubrey.hide();stage.exit_active=false
	if region=="classroom" and stage.haier_arriving and stage.haier.path.is_empty():stage.haier_arriving=false;stage.exit_active=false;stage.haier.face(3)
	if region=="classroom" and phase in ["class_pack","morning_done"]:
		for person in [stage.student,stage.haier]:
			if person.visible and person.path.is_empty() and person.position.y<500:person.hide()
		if not stage.student.visible and not stage.haier.visible:student_seat.hide();stage.exit_active=false
	if mode=="message":
		performance.advance(delta)
		if performance.concealed():dialogue.hide();portrait_frame.hide();return
		refresh_portrait()
		dialogue.show();shown=minf(shown+delta*reading_speed(),reading_limit());line_age+=delta
		if automatic and line_age>=reading_time():advance_dialogue()
		return
	dialogue.hide();portrait_frame.hide();end_panel.hide();control_clock+=delta;wait_clock+=delta
	if region in ["corridor2","corridor3"] and not STAIR_APPROACH.has_point(stage.sibylla.position):stair_armed=true
	var direction=KEYS[held.back()] if not held.is_empty() else Vector2.ZERO
	if phase=="lead_child" and follow_stage==stage:follower.yield_for(direction,delta)
	var lunch_companion=phase in ["lunch_outside","lunch_meal","lunch_return"]
	if lunch_companion and follow_stage==stage:follower.yield_for(direction,delta)
	move_actor(stage.sibylla,direction,delta,true)
	if region=="lunch_hall" and LunchHall.HallPlan.WASH_FROM_HALL.has_point(stage.sibylla.position):
		transition_region("laundry_room",LaundryRoom.ENTRY)
		return
	if region=="laundry_room" and LaundryRoom.EXIT.has_point(stage.sibylla.position):
		transition_region("lunch_hall",LunchHall.HallPlan.WASH_HALL_RETURN)
		return
	if region=="classroom" and is_instance_valid(student_seat):stage.student.sprite.visible=not student_seat.visible
	if phase=="room" and (facts.get("luggage",false) and control_clock>2 or control_clock>=20):arrive_haier()
	if phase=="knock" and control_clock>=30 and not stage.has_meta("knock_reminded"):
		stage.set_meta("knock_reminded",true);toast("海尔还在门外等着。走到门口，按 E 应门。")
	if phase in ["escort3","escort2"]:advance_escort(delta)
	if phase=="lead_child" and region in ["corridor3","child_room"]:
		var child=scene_actors().student
		if follow_stage!=stage:
			follow_stage=stage;follower.bind_to(stage.sibylla,child,stage.FLOOR if region=="child_room" else stage.bounds,blocked,move_actor)
		follower.advance(delta)
	if lunch_companion:
		if follow_stage!=stage:
			follow_stage=stage
			follower.bind_to(stage.sibylla,stage.haier,stage.bounds,blocked,move_actor)
		follower.advance(delta)
	if region in ["corridor2","corridor3"]:
		if region=="corridor2" and phase=="lunch_down" and LUNCH_STAIRS.has_point(stage.sibylla.position):
			set_phase("lunch_pickup",false)
			transition_region("lunch_hall",LunchHall.STAIR_ENTRY)
			return
		if stair_armed and STAIR_ENTRY.has_point(stage.sibylla.position) and use_stairs():return
	if region=="bedroom" and portal_open and stage.door.open_fraction>0.95 and stage.sibylla.position.y<492 and absf(stage.sibylla.position.x-760)<27:
		if phase=="meet":set_region("corridor3",Vector2(820,540));face_pair(stage.sibylla,stage.haier);say(Dialogues.data.blocks.escort,"escort")
		else:set_region("corridor3",Vector2(820,540))
	current_target=nearest_target();prompt.text=(target_label(current_target) if current_target in ["stairs","lunch_stairs"] else "E  "+target_label(current_target)) if current_target!="" else movement_hint()
	update_ui()

func movement_hint() -> String:
	if region=="laundry_room" and stage.sibylla.position.distance_to(LaundryRoom.EXIT.get_center())<100:
		return "穿过南门返回勤务廊"
	if region=="lunch_hall" and stage.sibylla.position.distance_to(LunchHall.HallPlan.WASH_FROM_HALL.get_center())<74:
		return "穿过门槛进入洗衣房"
	return "F5 保存    Esc 菜单" if phase=="lunch_done" else "WASD / 方向键 移动    J 事务    Esc 菜单"

func update_pupil_seating(delta: float):
	if phase=="class_start" and stage.student.position.y>=530:stage.exit_active=false
	if not stage.student.path.is_empty():
		stage.seat_approach(delta)
		return
	set_pupil_seated(true)
	stage.lesson_sound("chair",stage.SEAT,sound)
	if phase=="class_return":set_phase("class_continue")
	else:save_game(autosave_slot,false)

func return_room_after_book():
	if mode!="free" or paused or phase!="home_prepare" or region!="study_return":return
	set_phase("prepare",false)
	transition_region("bedroom",Vector2(760,540))
	update_ui()

func blocked(point,person):
	var rect=stage.FLOOR if region in ["bedroom","child_room"] else (Rect2(280,460,620,800) if region=="study_return" else stage.bounds)
	var half=person.footprint_size/2
	var inner=rect.grow_individual(-half.x,-half.y,-half.x,-half.y)
	var doorway=region=="bedroom" and portal_open and stage.door.open_fraction>0.95 and absf(point.x-760)<27 and point.y>=474 and point.y<=510
	if mode=="travel" and not pending_travel.is_empty():
		var leaf=travel_leaf()
		doorway=doorway or (leaf.open_fraction>0.95 and absf(point.x-pending_travel.x)<24 and point.y>=474 and point.y<=550)
	doorway=doorway or (region=="classroom" and person!=stage.sibylla and stage.exit_active and absf(point.x-820)<28 and point.y>=470 and point.y<=550)
	if not doorway and not inner.has_point(point):return true
	if not doorway and region in ["bedroom","child_room"] and point.y<510:return true
	if region=="lunch_hall" and stage.architecture_blocks(point,half):return true
	for obstacle in Furniture.entries(stage):
		if region=="classroom" and person==stage.student and obstacle.node==stage.lesson_chair:continue
		if Furniture.overlaps(obstacle.rect,point,half):return true
	for a in scene_actors().values():
		if a!=person and a.visible and bodies_overlap(point,person,a.position,a):return true
	return false

func scene_actors():
	var result={"sibylla":stage.sibylla,"haier":stage.haier}
	if stage.has_meta("student"):result.student=stage.get_meta("student")
	if region in ["corridor3","corridor2","classroom"]:result.merge({"student":stage.student,"aubrey":stage.aubrey})
	return result

func configure_body(person):
	# Ground contact only; heads and skirts may naturally occlude each other.
	var size=Vector2(24,28) if person.custom_atlas.contains("child") else Vector2(30,32)
	if person.custom_atlas.contains("aubrey"):size=Vector2(32,36)
	if region=="lunch_hall":size*=LunchHall.ACTOR_SCALE
	person.set_body_footprint(size/person.MAP_SCALE)

func bodies_overlap(point,a,other,b):
	var radii=(a.footprint_size+b.footprint_size)/2
	return ((point-other)/radii).length_squared()<1.0

func place_player(point):
	# A companion may still be waiting on the incoming threshold. Keep the
	# arrival nearby without putting both bodies on the same ground contact.
	if not blocked(point,stage.sibylla):stage.sibylla.position=point;return
	for ring in range(1,25):
		for offset in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,-1)]:
			var candidate=point+offset.normalized()*ring*8
			if not blocked(candidate,stage.sibylla):stage.sibylla.position=candidate;return
	for candidate in [Vector2(740,820),Vector2(760,740),Vector2(800,700),Vector2(700,600),Vector2(500,1100)]:
		if not blocked(candidate,stage.sibylla):stage.sibylla.position=candidate;return

func movement_axes() -> Vector2:
	if stage.has_meta("ground_view"):
		var basis: Transform2D=stage.global_transform
		return Vector2(basis.x.length(),basis.y.length())
	return world.scale.abs()

func move_actor(person,direction,delta,is_player):
	var before=person.position
	var remaining=direction/movement_axes()*minf(delta,0.1)*105
	for i in range(maxi(1,ceili(remaining.length()/4.0))):
		var stride=remaining/maxi(1,ceili(remaining.length()/4.0))
		if not blocked(person.position+stride,person):person.position+=stride
	var travel=person.global_transform.basis_xform(person.position-before).length();person.moving=travel>0.001
	if direction!=Vector2.ZERO:person.facing=person.movement_facing(direction,direction,person.facing)
	if person.moving:
		person.gait_phase=fmod(person.gait_phase+travel/person.cycle_distance(),1.0);var order=person.gait_order();person.frame=order[mini(int(person.gait_phase*order.size()),order.size()-1)]
		if is_player:
			steps_distance+=travel
			if steps_distance>person.cycle_distance()/2:steps_distance=0;effects.feet[0].stream=effects.STONE;effects.feet[0].play()
	else:person.frame=person.idle_frame()
	person.update_frame();person.queue_redraw()

func targets():
	if region=="child_room":return {"door":Vector2(760,510),"bed":Vector2(540,850)}
	if region=="bedroom":
		return {"door":Vector2(760,510),"desk":stage.desk.position+Vector2(0,70),"bed":stage.bed.position+Vector2(82,-25),"cabinet":Vector2(370,550),"water":Vector2(775,690)}
	if region=="study_return":return {"door":Vector2(800,520),"return":stage.desk.position+Vector2(0,65)}
	if region=="classroom":
		if phase=="morning_done":return {"exit_class":Vector2(820,540)}
		if phase=="class_pack":return {"lesson":stage.class_desk_spot()}
		if phase in ["class_try","class_react"]:return {"child":stage.student.position+Vector2(0,40)}
		return {"lesson":Vector2(580,770)}
	if region=="lunch_hall":
		if not stage.HallPlan.can_see_hall(stage.sibylla.position):return {}
		if phase=="lunch_pickup":return {"lunch_food":stage.MEETING}
		if phase=="lunch_outside":return {"lunch_gate":stage.GARDEN_DOOR}
		return {}
	if region=="lunch_garden":
		return {"lunch_seat":stage.MEAL_SPOT} if phase=="lunch_meal" else {"lunch_gate":stage.EXIT}
	var result={"stairs":Vector2(175,735),"plant0":Vector2(430,755),"plant1":Vector2(690,755)}
	if region=="corridor3":result.merge({"home":Vector2(820,540),"isabelle":Vector2(560,540),"classroom":Vector2(300,540)})
	else:result.study=Vector2(800,540)
	if region=="corridor2" and phase=="lunch_down":result.lunch_stairs=LUNCH_STAIRS.get_center()
	return result

func nearest_target():
	if region=="classroom" and phase=="class_return":return ""
	var best="";var distance=65.0
	for key in props.contacts():
		var n=props.distance_to(key,stage.sibylla.position)
		if n<distance:best=key;distance=n
	if region=="bedroom":
		var p=stage.sibylla.position
		if phase=="sleep" and p.distance_to(p.clamp(stage.bed.position+Vector2(-50,-210),stage.bed.position+Vector2(50,0)))<96:return "bed"
	for key in targets():
		var n=((stage.sibylla.position-targets()[key])*world.scale.abs()).length()
		if region=="classroom" and key=="child" and phase in ["class_react","class_try"] and n<65:return "child"
		if n<distance:best=key;distance=n
	return best

func target_label(key):
	if key=="desk" and phase=="return_book" and not facts.get("book_packed",false):return "收起桌上的厚本"
	if key=="lesson" and phase=="class_start":return "开始第一堂礼仪课"
	if key=="lesson" and phase=="class_pack":return "收起教典和蜡版"
	if key=="stairs":return "走入楼梯 · 上三楼" if region=="corridor2" else "走入楼梯 · 下二楼"
	if key=="lunch_stairs":return "走入楼梯 · 下一楼"
	if key=="lunch_food":return "和海尔说话，取她留下的午饭"
	if key=="lunch_seat":return "在树荫下用餐"
	if key=="lunch_gate":return "去外院" if region=="lunch_hall" else "回大厅"
	if key=="exit_class":return "离开教室"
	return {"door":"操作房门","desk":"查看书桌","bed":"床与行李","cabinet":"衣柜","water":"洗漱台取水 · R归还水壶","return":"交还厚本","stairs":"走入楼梯自动换层","plant0":"照看左侧盆栽（可选）","plant1":"照看右侧盆栽（可选）","home":"西比拉的房间","isabelle":"伊莎贝尔的房间","classroom":"教室","study":"书房","lesson":"教典与蜡版","child":"回应伊莎贝尔","exit_class":"教室房门"}.get(key,"")

func arrive_haier():
	if phase!="room":return
	facts.haier_arrived=true;set_phase("knock")
	if not sound.muted:knock.play()
	toast("叩、叩。门外传来海尔送衣的声音。")

func interact(requested=""):
	if mode!="free" or paused:return
	var key=nearest_target() if requested=="" else requested
	if key=="":toast("靠近物件或门，再按 E。");return
	if key in ["stairs","lunch_stairs"]:return
	match region:
		"bedroom":interact_bedroom(key)
		"child_room":
			if key=="door":travel_door("corridor3",Vector2(560,550),760)
			elif key=="bed" and phase=="help_child":
				start_work("help",0.0)
				approach_work(stage.DRESS_SPOT)
			else:toast("先到床边帮助伊莎贝尔，准备上课。")
		"corridor3","corridor2":interact_corridor(key)
		"study_return":
			if key=="door":travel_door("corridor2",Vector2(800,550),800)
			elif key=="return" and phase=="return_book":
				if not facts.get("book_packed",true):toast("厚本还在卧室的书桌上，先回去收进背包。");return
				facts.returned=true;stage.book.show();set_phase("home_prepare");toast("厚本已从背包取出，放回书桌。")
			elif key=="return":toast("这里已经处理好了。")
		"classroom":interact_class(key)
		"lunch_hall","lunch_garden":interact_lunch(key)

func interact_bedroom(key):
	match key:
		"bed":
			if phase=="sleep":
				if not facts.get("unpacked",false):
					if not facts.get("luggage",false):
						# The first visit can start before the bag is placed.
						# Bring it to the bed as part of the same evening action.
						stage.finish_op="luggage_bed"
						stage._finish_operation()
					start_work("unpack",3.8)
					approach_work(Vector2(475,790))
				else:
					begin_sleep()
			elif phase in ["room","knock"] and not facts.get("luggage",false):
				facts.luggage=true
				stage.finish_op="luggage_bed"
				stage._finish_operation()
				toast("行李放好了。海尔还在门外等着。" if phase=="knock" else "行李放好了。可以先看看书桌。")
			else:say(Dialogues.data.blocks.observation_4)
		"door":
			if absf(stage.sibylla.position.x-760)>24 or stage.sibylla.position.y>575:toast("请到房门正前方操作。");return
			if phase=="room":arrive_haier();return
			if phase=="knock":play_visit();return
			if mode=="free":
				portal_open=not portal_open;stage.door_target=1 if portal_open else 0;toast("房门已打开，向前走出门槛。" if portal_open else "房门已关上。")
		"desk":
			if phase=="return_book" and not facts.get("book_packed",false):
				facts.book_packed=true;stage.sync_belongings(facts,phase);toast("厚本已收进背包。现在可以送回二楼书房。");update_ui();save_game(autosave_slot,false)
			elif phase=="record":
				var items=[]
				for entry in DiaryRules.select_entries(Notes.data.diary,facts):items.append(["手记",entry.text])
				start_work("diary",3.0,items)
				approach_work(stage.desk.position+Vector2(0,100))
			elif phase=="prepare":
				start_work("prepare",0.0)
				approach_work(stage.desk.position+Vector2(0,100))
			else:say(Dialogues.data.blocks.observation_5)
		"cabinet":
			if phase=="dress":outfit="vest";apply_outfit();facts.teacher=true;set_phase("wake");toast("换好了教师服，教典与蜡版也备好了。")
			elif phase=="lunch_change":outfit="servant";apply_outfit();set_phase("lunch_down");toast("换好了女仆服。沿楼梯下到一楼大厅。")
			else:say(Dialogues.data.blocks.observation_6)
		"water":
			if facts.get("water",false):toast("水壶已装满。浇完可再补水，按 R 归还水壶。")
			else:
				start_work("fill",1.4)
				approach_work(Vector2(775,681))

func return_watering_can():
	facts.water_can=false
	facts.water=false
	toast("水壶已经归还洗漱台。")
	save_game(autosave_slot,false)

func interact_corridor(key):
	if key in ["plant0","plant1"]:
		var i=0 if key=="plant0" else 1
		if facts.get(plant_key(i),false):toast("这盆植物已经照看过了。")
		elif facts.get("water",false):
			start_work("water"+str(i),2.0)
			approach_work(stage.plants[i].position+Vector2(36,-25))
		else:toast("土面有些干。可到房内洗漱台取水，浇过后把水壶还回去。")
		return
	if phase in ["escort3","escort2"]:
		if key=="study" and phase=="escort2" and escort_waypoints.is_empty():
			if absf(stage.sibylla.position.x-800)>24 or stage.sibylla.position.y>575:toast("请走到书房门的正前方再敲门。");return
			play_study()
		else:toast("海尔会在楼梯或书房门旁等你。走入楼梯下楼，在书房门前按 E 敲门。")
		return
	if key=="home":
		travel_door("bedroom",Vector2(760,540),820);return
	if phase.begins_with("lunch_"):return
	if key=="study":
		if phase=="return_book":
			if not facts.get("book_packed",true):toast("先回卧室，把书桌上的厚本收进背包。");return
			travel_door("study_return",Vector2(800,540),800)
		else:toast("书房的事务已经交代清楚了。")
		return
	if key=="isabelle":
		if phase in ["wake","help_child","wait_child"]:
			if absf(stage.sibylla.position.x-560)>28 or absf(stage.sibylla.position.y-540)>48:
				toast("请走到伊莎贝尔的房门前。");return
			if phase=="wake":
				stage.sibylla.face(1);say(Dialogues.data.blocks.child_response,"child_response")
			elif phase=="help_child":travel_door("child_room",Vector2(760,540),560)
			elif wait_clock<2:toast("门里传来衣料的窸窣声。稍等片刻，再询问一下。")
			else:
				stage.sibylla.face(1);set_phase("help_child",false);say([Dialogues.data.blocks.observation_8[0]],"enter_child")
		else:toast("现在没有需要打扰伊莎贝尔的事。")
	if key=="classroom":
		if phase=="lead_child":
			if stage.student.position.distance_to(stage.sibylla.position)>120:toast("等伊莎贝尔跟上，再一起进去。");return
			travel_door("classroom",Vector2(800,560),300)
		else:toast("先去隔壁叫醒伊莎贝尔。")

func interact_class(key):
	if phase=="morning_done" and key=="exit_class":
		travel_door("corridor3",Vector2(300,545),820)
	elif phase=="class_start" and key=="lesson":
		if student_seat.visible:prepared_lesson.begin()
		else:toast("等伊莎贝尔坐下，再开始上课。")
	elif phase=="class_try" and key in ["child","lesson"]:say(Dialogues.data.blocks.class_refusal,"class_refusal")
	elif phase=="class_react" and key=="child":
		if not stage.student.path.is_empty():toast("伊莎贝尔正走向门边，跟过去再与她说话。");return
		stage.student.face(0);stage.aubrey.hide()
		start_work("class_position",1.0)
		var side=850 if stage.sibylla.position.x>=stage.student.position.x else 740
		work.path=[Vector2(side,stage.sibylla.position.y),Vector2(side,650),Vector2(740,650)]
	elif phase=="class_continue" and key=="lesson":
		start_work("resume_lesson",0.0)
		approach_work(stage.class_desk_spot())
	elif phase=="class_pack" and key=="lesson":
		start_work("clear_desk",0.55)
		approach_work(stage.class_desk_spot())
	else:toast(OBJECTIVES[phase])

func interact_lunch(key):
	if not targets().has(key):return
	var point: Vector2=targets()[key]
	if ((stage.sibylla.position-point)*world.scale.abs()).length()>65:
		toast("请先走近。")
		return
	match key:
		"lunch_food":
			face_pair(stage.sibylla,stage.haier)
			say(Lunch.data.blocks.lunch_hall,"lunch_hall")
		"lunch_gate":
			if ((stage.haier.position-stage.sibylla.position)*world.scale.abs()).length()>100:
				toast("等海尔跟上，再一起过去。")
				return
			start_work("lunch_gate",0.85)
			approach_work(point)
		"lunch_seat":
			if ((stage.haier.position-stage.sibylla.position)*world.scale.abs()).length()>110:
				toast("等海尔过来一起坐。")
				return
			start_work("lunch_sit",0.0)
			approach_work(stage.MEAL_SPOT)

func advance_escort(delta):
	if phase=="escort3" and escort_waypoints.is_empty() and STAIR_ENTRY.has_point(stage.haier.position):
		# Earlier checkpoints may have the guide waiting on the stair itself.
		escort_waypoints=[Vector2(ESCORT_LANDING.x,stage.haier.position.y),ESCORT_LANDING]
	if escort_waypoints.is_empty():
		return
	var guide=stage.haier;var offset=escort_waypoints[0]-guide.position
	if offset.length()<6:escort_waypoints.pop_front();return
	var d=Vector2(signf(offset.x),0) if absf(offset.x)>4 else Vector2(0,signf(offset.y))
	move_actor(guide,d,minf(delta,absf((offset*world.scale).dot(d))/105.0),false)
func use_stairs():
	if mode!="free" or not STAIR_ENTRY.has_point(stage.sibylla.position):return false
	if phase in ["wake","wait_child","help_child","lead_child"]:
		stair_armed=false;toast("先完成伊莎贝尔的晨课。");return false
	if phase=="escort3":
		# Meet on the landing. The guide need not occupy the same tread as the player.
		if not escort_waypoints.is_empty() and stage.haier.position.distance_to(STAIR_ENTRY.get_center())>92:return false
		set_phase("escort2",false);transition_region("corridor2",Vector2(175,650),true);return true
	if phase=="escort2":return false
	if phase=="lunch_change":
		stair_armed=false
		toast("先回房换好女仆服。")
		return false
	transition_region("corridor2" if region=="corridor3" else "corridor3",Vector2(175,650))
	return true

func travel_leaf():
	if region.begins_with("corridor") or region=="classroom":return stage.doors[pending_travel.x]
	return stage.door

func snapshot():
	var points=[]
	for point in escort_waypoints:points.append([point.x,point.y])
	var actors={}
	for key in scene_actors():
		if key=="sibylla":continue
		var person=scene_actors()[key];var path=[]
		for point in person.path:path.append([point.x,point.y])
		actors[key]={"position":[person.position.x,person.position.y],"facing":person.facing,"visible":person.visible,"path":path}
	var waiting=[] if waiting_student.is_empty() else [waiting_student.position.x,waiting_student.position.y]
	var state={"version":1,"player":"sibylla","phase":phase,"region":region,"position":[stage.sibylla.position.x,stage.sibylla.position.y],"facing":stage.sibylla.facing,"outfit":outfit,"facts":facts.duplicate(),"diary":diary.duplicate(),"guide":[stage.haier.position.x,stage.haier.position.y],"escort":points,"actors":actors,"waiting_student":waiting,"seated":region=="classroom" and is_instance_valid(student_seat) and student_seat.visible,"exit_active":region=="classroom" and stage.exit_active,"lesson_plan":lesson_plan.duplicate()}
	if region=="lunch_hall":state.hall_layout=3
	return state

func save_game(slot="slot1",feedback=true):
	if startup or mode!="free" or phase=="class_return":
		if feedback:toast("请在演出结束、恢复移动后保存。")
		return false
	var ok=Store.write(slot,snapshot())
	if feedback:toast("进度已保存。" if ok else "保存未完成，旧进度仍然保留。")
	return ok

func load_game(slot="slot1"):
	if mode!="free":toast("请在演出结束后读取进度。");return false
	var data=Store.read_slot(slot)
	if data==null:toast("没有可读取的有效进度。");return false
	autosave_slot=slot if slot in ["auto","preview"] else "auto"
	loading=true;facts=data.facts.duplicate();diary=data.diary.duplicate();outfit=data.outfit;phase=data.phase
	# Old saves predate the desk/bag distinction. Away from the bedroom,
	# an unfinished return task means the player already carried the book out.
	if not facts.has("book_packed"):facts.book_packed=facts.get("returned",false) or (phase=="return_book" and data.region!="bedroom")
	if not facts.has("unpacked"):facts.unpacked=facts.get("night_complete",false)
	lesson_plan=data.get("lesson_plan",LessonPlan.DEFAULT).duplicate()
	waiting_student={}
	var saved_position=Vector2(data.position[0],data.position[1])
	var old_hall=data.region=="lunch_hall" and data.get("hall_layout",1)==1
	var previous_stair_layout: bool=data.region=="lunch_hall" and data.get("hall_layout",1)==2
	if old_hall:
		# The previous detached door and west landing no longer exist.
		saved_position=LunchHall.GARDEN_DOOR if phase=="lunch_done" else LunchHall.MEETING
	elif previous_stair_layout:
		saved_position=LunchHall.HallPlan.relocate_previous_stair_position(saved_position)
	set_region(data.region,saved_position)
	if old_hall and phase=="lunch_outside":
		stage.haier.position=LunchHall.HAIER_SPOT
	var waiting=data.get("waiting_student",[])
	waiting_student={} if waiting.is_empty() else {"position":Vector2(waiting[0],waiting[1])}
	for key in data.get("actors",{}):
		if old_hall or not scene_actors().has(key):continue
		var record=data.actors[key];var person=scene_actors()[key]
		person.position=Vector2(record.position[0],record.position[1]);person.visible=record.visible;person.face(record.facing);person.path.clear()
		if previous_stair_layout:
			person.position=LunchHall.HallPlan.relocate_previous_stair_position(person.position)
		for point in record.path:
			var target:=Vector2(point[0],point[1])
			person.path.append(LunchHall.HallPlan.relocate_previous_stair_position(target) if previous_stair_layout else target)
	if region=="classroom":
		var seated: bool=data.get("seated",student_seat.visible)
		if seated:stage.student.position=stage.SEAT;stage.student.path.clear()
		set_pupil_seated(seated);stage.exit_active=data.get("exit_active",false)
		if phase=="class_start" and not seated and stage.student.path.is_empty():stage.pupil_to_seat()
		if stage.exit_active:stage.doors[820].open_fraction=1
		if not data.has("actors") and phase in ["class_pack","morning_done"]:
			stage.student.hide();stage.haier.hide();student_seat.hide()
	stage.sibylla.face(data.facing)
	if phase in ["escort3","escort2"]:
		stage.haier.show();stage.haier.position=Vector2(data.guide[0],data.guide[1]);escort_waypoints=[]
		for point in data.escort:escort_waypoints.append(Vector2(point[0],point[1]))
	place_player(saved_position)
	if region=="lunch_hall":
		stage.update_visibility(0.0)
		LunchHall.HallPlan.frame_player(camera,stage.sibylla,0.0)
	if phase=="escort3" and STAIR_ENTRY.has_point(stage.sibylla.position):stair_armed=true
	free_control();if paused:set_paused(false)
	loading=false;toast("进度已恢复。");return true

func request_quit():
	if mode=="free":save_game(autosave_slot,false)
	super.request_quit()
func current_objective():
	if phase=="return_book" and not facts.get("book_packed",true):return "收起卧室书桌上的厚本 · 点击厚本或靠近按 E"
	if phase=='escort3':return '跟随海尔，走入楼梯下楼'
	if phase=='escort2':return '到书房门前 · 按 E 敲门'
	if phase=='room' and facts.get('luggage',false):return '看看书桌上的物件'
	if phase=='class_try':return '回应伊莎贝尔'
	if region=='classroom' and phase=='class_react' and not stage.student.path.is_empty():return '让出通道，跟随伊莎贝尔到门边'
	if phase=='class_start' and is_instance_valid(student_seat) and not student_seat.visible:return '等伊莎贝尔入座，到木板前开始上课'
	if phase=='class_return':return '伊莎贝尔正在回座。给她留出过道'
	if phase=='class_pack' and not stage.lesson_book.visible:return '收起左侧小桌上的蜡版'
	return OBJECTIVES.get(phase,'')
func face_pair(a,b):
	var d=b.position-a.position
	d=Vector2(signf(d.x),0) if absf(d.x)>absf(d.y) else Vector2(0,signf(d.y))
	a.face(a.movement_facing(d,d,a.facing));b.face(b.movement_facing(-d,-d,b.facing))
func plant_key(i):return 'plant_'+('2' if region=='corridor2' else '3')+'_'+str(i)
func travel_door(destination,point,x):
	if mode!='free':return
	mode='travel';held.clear()
	pending_travel={'region':destination,'point':point,'clock':0.0,'x':x,'part':'approach','knock':destination=='study_return','planned':false}
func cancel_door_travel(door):
	door.set_open(false)
	pending_travel={}
	free_control()
	place_player(stage.sibylla.position)
	toast("门前通道被挡住了，换个方向靠近后再试。")
func advance_travel(delta):
	var door=travel_leaf()
	var x=pending_travel.x
	if pending_travel.part=='approach':
		if region=='corridor3' and phase=='lead_child':
			if not pending_travel.has('route') and absf(stage.student.position.x-x)<36 and stage.student.position.y<585 and stage.student.path.is_empty():
				var side=signf(stage.student.position.x-x)
				if side==0:side=1
				var start: Vector2=stage.student.position
				for offset in [Vector2(side*60,0),Vector2(-side*60,0),Vector2(0,65)]:
					if props.clear_segment(stage.student,start,start+offset):
						stage.student.walk_to([start+offset]);break
			stage.advance(delta)
			if not pending_travel.planned and not stage.student.path.is_empty():
				pending_travel.clock+=delta
				if pending_travel.clock>2.0:cancel_door_travel(door)
				return
		if not pending_travel.planned:
			var route=props.routed_path(Vector2(x,540))
			if route.is_empty():cancel_door_travel(door);return
			pending_travel.route=route
			pending_travel.planned=true
			pending_travel.clock=0.0
			return
		var route: Array=pending_travel.route
		while not route.is_empty() and stage.sibylla.position.distance_to(route[0])<0.01:route.pop_front()
		if not route.is_empty():
			var before: Vector2=stage.sibylla.position
			var projected: Vector2=(route[0]-before)*world.scale.abs()
			move_actor(stage.sibylla,projected.normalized(),minf(delta,projected.length()/105.0),true)
			if stage.sibylla.position.distance_to(before)<0.001:
				pending_travel.clock+=delta
				if pending_travel.clock>0.45:cancel_door_travel(door)
			else:pending_travel.clock=0.0
			return
		stage.sibylla.face(1);pending_travel.part='knock' if pending_travel.knock else 'open';pending_travel.clock=0
	if pending_travel.part=='knock':
		pending_travel.clock+=delta
		if not is_instance_valid(door_pose):door_pose=preload("res://scripts/study_action_pose.gd").new();stage.sibylla.add_child(door_pose)
		stage.sibylla.sprite.hide()
		var hit=(pending_travel.clock>0.4 and pending_travel.clock<0.55) or (pending_travel.clock>0.85 and pending_travel.clock<1.0)
		door_pose.select_pose('sibylla_knock' if hit else 'sibylla_raise')
		if hit and not knock.playing and not sound.muted:knock.play()
		if pending_travel.clock<1.8:return
		door_pose.queue_free();door_pose=null;stage.sibylla.sprite.show();pending_travel.part='open';pending_travel.clock=0
		toast('敲门没有回应。进去后，把厚本放到指定桌边。')
	door.open_fraction=move_toward(door.open_fraction,1,delta*1.4);door.queue_redraw()
	if door.open_fraction<1:return
	if stage.sibylla.position.y>478:
		var before: Vector2=stage.sibylla.position
		move_actor(stage.sibylla,Vector2.UP,minf(delta,(before.y-477)/105.0),true)
		if stage.sibylla.position==before:
			pending_travel.clock+=delta
			if pending_travel.clock>0.45:cancel_door_travel(door)
		else:pending_travel.clock=0.0
		return
	pending_travel.clock+=delta;fade.color.a=minf(1,pending_travel.clock/0.25)
	if pending_travel.clock<0.3:return
	var destination=pending_travel.region;var point=pending_travel.point
	pending_travel={}
	if destination=='bedroom' and phase in ['home_record','home_prepare']:
		set_phase('record' if phase=='home_record' else 'prepare',false)
	elif destination=="corridor3" and region=="classroom":set_phase("lunch_change",false)
	elif destination=='classroom':set_phase('class_start',false)
	var entering_class=destination=="classroom"
	if entering_class:point=Vector2(854,554)
	set_region(destination,point)
	if entering_class:
		stage.student.position=Vector2(820,480)
		stage.student.face(0)
		set_pupil_seated(false)
		stage.pupil_to_seat()
		stage.exit_active=true
		stage.doors[820].open_fraction=1.0
	if region in ['bedroom','child_room','study_return']:stage.door.open_fraction=1;stage.door_target=0
	free_control();pending_travel={};save_game(autosave_slot,false)
	if region=='child_room' and phase=='help_child':say(Dialogues.data.blocks.observation_8.slice(1))
func begin_sleep():
	start_work("sleep",2.8)
	approach_work(Vector2(473,760))

func start_work(kind,duration,items=[]):
	notice.hide()
	notice_age=0
	mode="work"
	held.clear()
	work={"kind":kind,"duration":duration,"elapsed":0.0,"items":items}
	dialogue.hide()
	portrait_frame.hide()

func approach_work(goal: Vector2):
	work.goal=goal
	work.path=props.route_to(goal)
	work.stopped_for=0.0
	work.retries=0

func advance_work_approach(delta: float) -> bool:
	if not work.has("goal"):return false
	var person=stage.sibylla
	if person.position.distance_to(work.goal)<=2.5:
		work.erase("goal")
		work.erase("path")
		return false
	while not work.path.is_empty() and person.position.distance_to(work.path[0])<=0.15:
		work.path.pop_front()
	if not work.path.is_empty():
		var before: Vector2=person.position
		var offset: Vector2=work.path[0]-before
		# Finish each horizontal segment precisely. Even a one-pixel
		# remainder can put the next vertical segment inside a bed corner.
		var direction=Vector2(signf(offset.x),0) if absf(offset.x)>0.05 else Vector2(0,signf(offset.y))
		var distance=absf((offset*world.scale).dot(direction))
		move_actor(person,direction,minf(delta,distance/105.0),true)
		if person.position.distance_to(before)>0.01:
			work.stopped_for=0.0
			return true
	work.stopped_for+=delta
	if work.stopped_for<0.25:return true
	if work.retries<1:
		work.retries+=1
		work.stopped_for=0.0
		work.path=props.route_to(work.goal)
	else:
		work={}
		free_control()
		toast("这里过不去。请从家具另一侧靠近后再试。")
	return true

func advance_work(delta):
	if work.kind=='groom':
		if stage.advance_guided_walk(stage.get_meta('student'),delta):return
		work={}
		say(Dialogues.data.blocks.help,'help')
		return
	if advance_work_approach(delta):return
	if work.kind=="lunch_sit":
		if not work.has("companion_started"):
			var planner=preload("res://scripts/play/path_follower.gd").new()
			planner.bind_to(stage.sibylla,stage.haier,stage.bounds,blocked,move_actor)
			var path=[stage.HAIER_SEAT]
			if not props.clear_segment(stage.haier,stage.haier.position,stage.HAIER_SEAT):
				path=planner.path_to(stage.haier.position,stage.HAIER_SEAT)
				var previous: Vector2=stage.haier.position
				for waypoint in path+[stage.HAIER_SEAT]:
					if not props.clear_segment(stage.haier,previous,waypoint):
						work={};free_control();toast("给海尔让出树荫旁的空地，再一起坐下。")
						return
					previous=waypoint
				if path.is_empty():
					work={};free_control();toast("等海尔绕过来，再一起坐下。")
					return
				path.append(stage.HAIER_SEAT)
			stage.haier.walk_to(path);work.companion_started=true
		stage.advance(delta)
		if not stage.haier.path.is_empty():return
		stage.sibylla.face(2);stage.haier.face(3)
		stage.sibylla.sprite.hide();stage.haier.sprite.hide()
		work.elapsed+=delta
		var key=mini(2,int(work.elapsed/0.15))
		stage.sibylla_seated.show_pose(key)
		stage.haier_seated.show_pose(maxi(0,key-1) if work.elapsed<0.43 else key)
		if work.elapsed>=0.32:stage.tray.show()
		if work.elapsed<0.5:return
		work={}
		say(Lunch.data.blocks.lunch_meal+Lunch.data.blocks.lunch_toy,"lunch_toy")
		return
	if work.kind=="lunch_stand":
		work.elapsed+=delta
		var key=2-mini(2,int(work.elapsed/0.15))
		stage.sibylla_seated.show_pose(key);stage.haier_seated.show_pose(key)
		if work.elapsed<work.duration:return
		stage.sibylla_seated.hide();stage.haier_seated.hide()
		stage.sibylla.sprite.show();stage.haier.sprite.show()
		stage.tray.hide()
		work={};free_control();set_phase("lunch_return")
		return
	if work.kind=="lunch_gate":
		var outside=region=="lunch_hall"
		var gate=stage.garden_gate if outside else stage.gate
		var direction=Vector2.DOWN if outside else Vector2.UP
		stage.sibylla.face(0 if outside else 1)
		work.elapsed+=delta
		gate.open_fraction=minf(work.elapsed/work.duration,1.0)
		gate.queue_redraw()
		if work.elapsed<work.duration:return
		var threshold=LunchHall.GARDEN_THRESHOLD if outside else Vector2(LunchGarden.EXIT.x,501)
		var distance=(threshold.y-stage.sibylla.position.y)*direction.y
		if distance>2:
			var before: Vector2=stage.sibylla.position
			move_actor(stage.sibylla,direction,minf(delta,distance*movement_axes().y/105.0),true)
			if stage.sibylla.position.is_equal_approx(before) and work.elapsed>2.2:
				gate.set_open(false);work={};free_control();toast("门槛前被挡住了，请让出通道再试。")
			return
		work={}
		set_phase("lunch_meal" if outside else "lunch_done",false)
		transition_region("lunch_garden" if outside else "lunch_hall",LunchGarden.ENTRY if outside else LunchHall.GARDEN_DOOR)
		return
	if work.kind=="help":
		work={}
		face_pair(stage.sibylla,stage.get_meta("student"))
		say(Dialogues.data.blocks.dressing,"groom_start")
		return
	if work.kind=="prepare":
		work={}
		stage.begin_writing()
		planning.open()
		return
	if work.kind=="pack":
		work={}
		say(Dialogues.data.blocks.finished,"finished")
		return
	if work.kind=="clear_desk":
		work.elapsed+=delta
		if work.elapsed<0.55:return
		stage.lesson_book.hide();stage.lesson_materials.hide()
		stage.lesson_sound("page",stage.desk.position,sound)
		start_work("pack",0.0)
		approach_work(stage.supply_spot())
		return
	if work.kind=="resume_lesson":
		work={}
		face_pair(stage.sibylla,stage.student)
		stage.lesson_book.hide()
		say(Dialogues.data.blocks.lesson_end,"lesson_end")
		return
	if work.kind=='diary' and not stage.writing:stage.begin_writing()
	if work.kind=='sleep' and not work.get('resting',false):stage.sit_to_rest();work.resting=true
	if work.kind=='class_position':
		work.elapsed+=delta
		if not work.path.is_empty():
			var offset=work.path[0]-stage.sibylla.position
			if offset.length()<4:work.path.pop_front()
			else:
				var direction=Vector2(signf(offset.x),0) if absf(offset.x)>3 else Vector2(0,signf(offset.y))
				move_actor(stage.sibylla,direction,minf(delta,absf((offset*world.scale).dot(direction))/105.0),true)
		if work.path.is_empty():
			work={};free_control();face_pair(stage.sibylla,stage.student);say(Dialogues.data.blocks.class_intervention,'class_intervention')
		elif work.elapsed>8:
			work={};free_control();toast('通道被挡住了。稍微让开，再与伊莎贝尔交谈。')
		return
	work.elapsed+=delta
	var t=clampf(work.elapsed/work.duration,0,1)
	if work.kind=='diary' and is_instance_valid(stage.daily_pose):stage.daily_pose.frame_at(fmod(work.elapsed*1.5,1))
	if work.kind=='unpack':
		stage.animate_unpack(t)
		if t>=0.56 and not work.get('stowed',false):
			work.stowed=true;facts.unpacked=true;stage.sync_belongings(facts,phase);toast("衣服收进衣柜，零散物件放进床脚箱。床铺已经腾空。")
	if work.kind=='sleep':fade.color.a=clampf((work.elapsed-0.5)/0.8,0,1)
	if work.kind=="fill" or work.kind.begins_with("water"):
		animate_water(work.kind,t)
	if t<1:return
	var done=work.kind;var items=work.items;work={};free_control();stage.sibylla.sprite.scale.y=1/stage.D
	match done:
		'unpack':begin_sleep();return
		'sleep':
			facts.night_complete=true;outfit='everyday';set_phase('dress',false);set_region('bedroom',Vector2(505,820));say(Dialogues.data.blocks.morning,'morning')
		'diary':journal.open(self,items)
		'prep':say(items,'prep')
		'fill':facts.water_can=true;facts.water=true;toast('水壶装好水了。浇完后在这里归还。')
		_:
			if done.begins_with('water'):
				var i=int(done.trim_prefix('water'));facts[plant_key(i)]=true;facts.water=false;stage.set_plant_watered(i,true);toast('这盆土面已经湿润。可补水照看另一盆，最后归还水壶。')
	save_game(autosave_slot,false)

func animate_water(kind: String, progress: float):
	if not is_instance_valid(water_action):
		var person=stage.sibylla
		var filling=kind=="fill"
		person.face(2 if filling else 3)
		water_action=preload("res://scripts/play/actor_action_pose.gd").new()
		person.add_child(water_action)
		water_action.setup(person,kind if filling else "pour")
		if stage.has_meta("ground_view"):stage.get_meta("ground_view").stand_at_foot(water_action)
		if not filling:water_action.z_index=1
		person.sprite.hide()
	water_action.frame_at(progress)
	if progress>=1.0:
		water_action.hide()
		water_action.queue_free()
		water_action=null
		stage.sibylla.sprite.show()
