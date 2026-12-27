extends RefCounted
# Message performances have completion gates independent of text reveal speed.
var game
var action=""
var age=0.0
var part=0
var base=Vector2.ZERO
var target
var greeting_pose
func reset():
	if is_instance_valid(greeting_pose):greeting_pose.hide();greeting_pose.queue_free();greeting_pose=null;game.stage.sibylla.sprite.show()
	if is_instance_valid(target):target.position=base
	if is_instance_valid(game) and action=="lunch_knock":game.knock.stream=game.effects.CREAK
	action="";age=0;part=0;target=null
func begin(cue):
	reset();action=cue
	if action=="":return
	var s=game.stage
	if action in ["cry","hesitate","bow","nod","practice"]:
		if action in ["practice","cry"]:
			target=game.student_seat if game.student_seat.visible else s.student.sprite
		else:target=s.sibylla.sprite
		base=target.position
	if action=="bow":
		greeting_pose=preload("res://scripts/play/actor_action_pose.gd").new();s.sibylla.add_child(greeting_pose);greeting_pose.setup(s.sibylla,"curtsy");s.sibylla.sprite.hide()
	if action=="pack":
		s.sibylla.face(1)
		greeting_pose=preload("res://scripts/play/actor_action_pose.gd").new()
		s.sibylla.add_child(greeting_pose)
		greeting_pose.setup(s.sibylla,"pack")
		var contact: Vector2=s.to_local(s.wax_surface.global_position)-s.sibylla.position
		greeting_pose.reach=Vector2(32+contact.x,92+s.D*contact.y-8)
		s.sibylla.sprite.hide()
	if action.begins_with("prep_") and s.writing:
		s.show_preparation()
	if action=="aubrey_enter":s.exit_active=true
	if action=="lunch_knock":
		s.exit_active=false;s.haier.hide()
	if action=="student_door":
		game.set_pupil_seated(false);s.exit_active=false
		s.pupil_to_door(Vector2(800,535))
	if action=="receive_lunch":
		s.tray.hide()
	if action=="share_porridge":
		s.tray.porridge=false;s.tray.queue_redraw()
	if action=="finish_bread":
		s.tray.bread=false;s.tray.queue_redraw()
	if action=="refuse_at_door" and game.student_seat.visible:
		game.set_pupil_seated(false)
		s.pupil_to_door(Vector2(800,540))
func concealed():return action in ["aubrey_enter","lunch_knock","student_door"]
func busy():return action!=""
func advance(delta):
	if action=="":return
	age+=delta
	var s=game.stage
	match action:
		"refuse_at_door":
			if age<0.6:return
		"dress_child":
			s.animate_help(s.get_meta("student"),minf(age/3.3,1.0))
			if age<3.3:return
		"comb":
			s.animate_comb(s.get_meta("student"),minf(age/3.2,1.0))
			if age<3.2:return
		"aubrey_enter":
			if part==0:
				if s.doors[820].open_fraction<0.99:return
				s.aubrey.position=Vector2(820,475);s.aubrey.show();s.aubrey.walk_to([Vector2(842,475),Vector2(842,570)]);part=1
			if not s.aubrey.path.is_empty():return
			game.face_pair(s.sibylla,s.aubrey)
		"lunch_knock":
			if part<2 and age>=0.2+part*0.45:
				if not game.sound.muted:
					game.knock.stream=game.effects.WOOD[0];game.knock.volume_linear=game.sound.levels.hooves*0.18;game.knock.play()
				part+=1
			if age<1.2 or s.doors[820].open_fraction>0:return
		"student_door":
			if not s.student.path.is_empty():return
			s.student.face(1);s.exit_active=true
			if s.doors[820].open_fraction<0.99:return
			s.haier.position=Vector2(842,475);s.haier.face(0);s.haier.show()
		"cry":
			target.position=base+Vector2(sin(age*15)*1.2,0)
			if age<0.8:return
		"hesitate":
			var nod=clampf((age-0.85)/0.65,0,1)
			target.position=base+Vector2(0,sin(nod*PI)*2.0/s.D)
			if age<1.9:return
		"bow":
			greeting_pose.frame_at(minf(age/1.8,1))
			if age<1.8:return
		"pack":
			greeting_pose.frame_at(minf(age/1.65,1.0))
			if age>=0.95:
				s.teacher_open_book.hide()
				s.wax_surface.hide()
				if part==0:s.lesson_sound("page",s.teacher_desk.position,game.sound)
				part=1
			if age<1.65:return
		"nod":
			target.position=base+Vector2(0,sin(minf(age/0.8,1)*PI)*2.0/s.D)
			if age<0.8:return
		"practice":
			target.position=base+Vector2(sin(age*3)*0.5,0)
			if age<3.8:return
		"pause":
			if age<0.9:return
		"receive_lunch","share_porridge","finish_bread":
			if age<0.42:return
		"open_doctrine":
			if part==0:
				s.lesson_book.show()
				s.lesson_sound("page",s.desk.position,game.sound)
				part=1
			s.lesson_chair.dress_seat(true,2 if age<0.65 else 1)
			if age<1.15:return
		"prep_think":
			if age<0.7:return
		"prep_write":
			if is_instance_valid(s.daily_pose):s.daily_pose.frame_at(fmod(age*1.5,1))
			if age<3:return
		"prep_finish":
			if is_instance_valid(s.daily_pose):s.daily_pose.frame_at(1.0)
			s.modulate=Color.WHITE.lerp(Color(0.66,0.69,0.75),minf(age/1.4,1))
			if age<1.4:return
	reset()
func cue(result,index,who,text):
	if result=="lunch_hall" and index==1:return "receive_lunch"
	if result=="lunch_toy" and index==3:return "share_porridge"
	if result=="lunch_toy" and text.begins_with("我们回去吧"):return "finish_bread"
	if result=="groom_start" and index==1:return "dress_child"
	if result=="help" and index==0:return "comb"
	if result=="prep":return ["prep_think","prep_write","prep_finish"][mini(index,2)]
	if result=="finished" and index==0:return "pack"
	if result=="class_refusal":
		if game.story.lines.size()==1:return "refuse_at_door"
		return "practice" if index==0 else "cry"
	if result=="class_intervention":
		if who=="奥布里" and not game.stage.aubrey.visible:return "aubrey_enter"
		if who=="旁白":return "pause"
		if who=="伊莎贝尔":return "cry"
		if text.begins_with("沃大人") or text.begins_with("遵命"):return "bow"
	if result=="lesson_end":
		if who=="海尔":return "lunch_knock"
		if text=="海尔，我们走吧。":return "student_door"
		if index==1:return "open_doctrine"
		if text.begins_with("你僵住"):return "hesitate"
		if text=="以前是。":return "pause"
	return ""
