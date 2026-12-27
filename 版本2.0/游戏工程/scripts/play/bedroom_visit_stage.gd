extends "res://scripts/opening_bedroom_stage.gd"
var pair_phase=""
var guide_pose
var guided_pose
var blush=false
var cheek: Node2D
var seated_cheek: Node2D
var seated_base=Vector2.ZERO
var haier_base=Vector2.ZERO
var daily_pose
var resting=false
var writing=false
var journal_prop
var unpack_pose
var preparation_tablet
var preparation_candle
func _ready():
	super._ready()
	desk.position=Vector2(585,560)
	journal_prop=preload("res://scripts/play/table_book.gd").new();desk.add_child(journal_prop);journal_prop.position=Vector2(19,(-desk.height+22)/D);journal_prop.hide()
	preparation_tablet=Details.put(desk,"wax_tablet",Vector2(4,-85))
	preparation_tablet.hide()
	preparation_candle=Details.put(desk,"candle",Vector2(39,-84))
	preparation_candle.hide()
	cheek=Node2D.new();haier.add_child(cheek);cheek.z_index=3;cheek.draw.connect(draw_cheek)
	seated_cheek=Node2D.new();haier_seated.add_child(seated_cheek);seated_cheek.draw.connect(func():
		if blush:seated_cheek.draw_rect(Rect2(170,145,16,8),Color(0.82,0.32,0.28,0.32))
	)
func _start(name):
	if name in ["sibylla_nod","haier_shy","haier_glance"]:
		seated_base=seated.position;haier_base=haier_seated.position
		if name in ["haier_shy","haier_glance"]:blush=true
		current_action=name;performed.append(name);action_age=0;wait=0.65;waiting_paths=false;finish_op="";return
	super._start(name)
	match name:
		"hear_haier":sibylla.path.clear()
		"open_inside":
			sibylla.walk_to([Vector2(700,sibylla.position.y),Vector2(700,590)]);waiting_paths=true
		"put_clothes":
			sibylla.walk_to([Vector2(700,735),Vector2(585,735),Vector2(585,680)])
		"haier_enters":
			blush=false
			haier.walk_to([Vector2(760,735),Vector2(670,735)])
		"sit_together":
			sibylla.speed=haier.speed
			pair_phase="meet";sibylla.walk_to([Vector2(585,735),Vector2(630,735)]);haier.walk_to([Vector2(670,717)])
func advance(delta):
	cheek.queue_redraw();seated_cheek.queue_redraw()
	if current_action=="" and not queue.is_empty():_start(queue.pop_front())
	if pair_phase!="":
		var child_before=haier.position
		sibylla.advance_path(delta)
		if pair_phase=="walk":haier.walk_to([sibylla.position+Vector2(40,-18)])
		haier.advance_path(delta)
		if pair_phase=="walk" and sibylla.moving:
			haier.moving=true;haier.gait_phase=fmod(haier.gait_phase+haier.position.distance_to(child_before)/haier.cycle_distance(),1.0)
			var order=haier.gait_order();haier.frame=order[mini(int(haier.gait_phase*order.size()),order.size()-1)];haier.update_frame()
		if pair_phase=="walk":update_guide_poses()
		if not sibylla.path.is_empty() or not haier.path.is_empty():return
		if pair_phase=="meet":
			pair_phase="walk";sibylla.walk_to([Vector2(505,735),Vector2(505,760),Vector2(473,760)]);return
		if pair_phase=="walk":
			release_guide_poses()
			pair_phase="seats"
			haier.walk_to([Vector2(513,820),Vector2(473,820)])
			return
		_finish_operation();pair_phase="";waiting_paths=false;return
	var prior=current_action
	super.advance(delta)
	if prior in ["sibylla_nod","haier_shy","haier_glance"] and current_action=="":
		seated.position=seated_base;haier_seated.position=haier_base
	if prior=="haier_enters" and current_action=="":sibylla.face(2);haier.face(3)
	if current_action=="sibylla_nod":
		if adult_sitting:seated.position=seated_base+Vector2(0,sin(action_age/0.65*PI)*1.5/D)
		else:sibylla.sprite.scale.y=(1-sin(action_age/0.65*PI)*0.025)/D
	if current_action in ["haier_shy","haier_glance"]:
		if child_sitting:haier_seated.position=haier_base+Vector2(sin(action_age/0.65*PI)*1.5,0)
		else:haier.face(3 if action_age<0.3 else 0)
func sit_to_rest():
	end_writing();resting=true;adult_sitting=false;seated.hide();seat_shadow.hide();sibylla.face(0);sibylla.sprite.hide()
	sibylla.position=bed.position+Vector2(0,-80)
	daily_pose=preload("res://scripts/play/actor_action_pose.gd").new();sibylla.add_child(daily_pose);daily_pose.setup(sibylla,"sleep")
func begin_writing():
	if writing:return
	writing=true;sibylla.position=desk.position+Vector2(0,50);sibylla.face(1);sibylla.sprite.hide()
	if fixtures.has("chair"):fixtures.chair.hide()
	daily_pose=preload("res://scripts/play/actor_action_pose.gd").new();sibylla.add_child(daily_pose);daily_pose.setup(sibylla,"write")
func end_writing():
	if is_instance_valid(daily_pose):daily_pose.hide();daily_pose.queue_free();daily_pose=null
	if writing:sibylla.sprite.show();writing=false;sibylla.position=desk.position+Vector2(50,140)
	if fixtures.has("chair"):fixtures.chair.show()
	preparation_tablet.hide()
	preparation_candle.hide()
func show_preparation():
	preparation_tablet.show()
	preparation_candle.show()
func book_available():return is_instance_valid(journal_prop) and journal_prop.visible
func sync_belongings(facts,phase):
	journal_prop.visible=facts.get("book",false) and not facts.get("returned",false) and not facts.get("book_packed",false) and phase in ["record","return_book"]
	if facts.get("unpacked",false):luggage.hide();clothes.hide()
func animate_unpack(t):
	if not is_instance_valid(unpack_pose):
		sibylla.face(3);sibylla.sprite.hide();unpack_pose=preload("res://scripts/play/actor_action_pose.gd").new();sibylla.add_child(unpack_pose);unpack_pose.setup(sibylla,"stow")
	unpack_pose.frame_at(t)
	if t>=1:
		unpack_pose.hide()
		unpack_pose.queue_free()
		unpack_pose=null
		sibylla.sprite.show()
func update_guide_poses():
	if not is_instance_valid(guide_pose):
		var pose_script=preload("res://scripts/play/actor_action_pose.gd")
		guide_pose=pose_script.new()
		guided_pose=pose_script.new()
		sibylla.add_child(guide_pose)
		haier.add_child(guided_pose)
		guide_pose.z_index=1
	var hands: Vector2=sibylla.position.lerp(haier.position,0.54)+Vector2(0,-31/D)
	for pair in [[sibylla,guide_pose,"guide",-2],[haier,guided_pose,"guided",2]]:
		var person=pair[0]
		var pose=pair[1]
		person.sprite.hide()
		pose.setup(person,pair[2])
		var contact=hands-person.position
		pose.reach=Vector2(32+contact.x+pair[3],92+contact.y*D)

func release_guide_poses():
	for pose in [guide_pose,guided_pose]:
		pose.hide()
		pose.queue_free()
	guide_pose=null
	guided_pose=null
	sibylla.sprite.show()
	haier.sprite.show()
func draw_cheek():
	if not blush or child_sitting or haier.facing!=0:return
	for x in [-6,4]:cheek.draw_rect(Rect2(x,-44/D,3,1/D),Color(0.82,0.32,0.28,0.3))
