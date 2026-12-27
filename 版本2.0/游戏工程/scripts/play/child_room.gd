extends "res://scripts/opening_bedroom_stage.gd"
var vanity
var curtains
var nightgown
var helper_pose
var comb_pose
var hand_poses=[]
var guided_legs=[]
var guided_age=0.0
var guide_approaching=false
const DRESS_SPOT=Vector2(555,791)
const BED_EDGE=Vector2(482,780)
const BEDSIDE=Vector2(520,780)
const COMB_SPOT=Vector2(706,598)
const MIRROR_SPOT=Vector2(670,590)
func show_tangle(child,ready):
	child.face(0)
	nightgown=preload("res://scripts/play/actor_action_pose.gd").new();child.add_child(nightgown);nightgown.setup(child,"nightgown");nightgown.visible=not ready
	nightgown.lift=Prop.MATTRESS_HEIGHT-4 if not ready else 0.0
	child.sprite.visible=ready
func animate_help(child,t):
	child.face(0)
	child.sprite.hide()
	if not is_instance_valid(helper_pose):
		nightgown.setup(child,"dress_child")
		sibylla.face(3)
		sibylla.sprite.hide()
		helper_pose=preload("res://scripts/play/actor_action_pose.gd").new()
		sibylla.add_child(helper_pose)
		helper_pose.setup(sibylla,"dress_helper")
	nightgown.frame_at(t)
	helper_pose.frame_at(t)
	if t>=1:
		nightgown.setup(child,"bed_edge");nightgown.frame_at(0)
		helper_pose.hide();helper_pose.queue_free();helper_pose=null;sibylla.sprite.show()
func begin_guided_walk():
	guided_age=0.0
	guided_legs=[
		[BEDSIDE,Vector2(557,786)],
		[Vector2(603,766),Vector2(645,755)],
		[Vector2(665,632),Vector2(707,625)],
		[MIRROR_SPOT,COMB_SPOT],
	]
	guide_approaching=true
	sibylla.walk_to([Vector2(528,789)])
func grasp_hand(child):
	for person in [sibylla,child]:
		var hands=preload("res://scripts/play/actor_action_pose.gd").new()
		person.add_child(hands);hand_poses.append(hands)
		hands.z_index=1
	# The ledge step uses the mattress as support until the shoes reach the floor.
	start_guided_leg(child)
func start_guided_leg(child):
	guided_age=0.0
	for i in range(2):
		var person=child if i==0 else sibylla
		var goal: Vector2=guided_legs[0][i]
		person.speed=maxf(1.0,((goal-person.position)*Vector2(1,D)).length()/guided_duration())
		person.walk_to([goal])
func guided_duration() -> float:
	return [0.85,1.25,1.4,0.65][4-guided_legs.size()]
func advance_guided_walk(child,delta: float) -> bool:
	if guided_legs.is_empty():return false
	if guide_approaching:
		sibylla.advance_path(delta)
		if not sibylla.path.is_empty():return true
		guide_approaching=false
		sibylla.face(3)
		grasp_hand(child)
		return true
	var first_leg=guided_legs.size()==4
	guided_age+=delta
	sibylla.advance_path(delta);child.advance_path(delta)
	var t=clampf((guided_age-0.15)/0.65,0,1)
	var lift=(Prop.MATTRESS_HEIGHT-4)*(1.0-smoothstep(0,1,t)) if first_leg else 0.0
	if first_leg and t<1.0:
		child.sprite.hide();nightgown.show();nightgown.lift=lift;nightgown.frame_at(t)
		hand_poses[1].hide()
	else:
		nightgown.hide();hand_poses[1].show()
	var contact: Vector2=sibylla.position.lerp(child.position,0.54)
	contact.y-= (44+lift*0.45)/D
	for i in range(2):
		var person=sibylla if i==0 else child
		var hands=hand_poses[i]
		person.sprite.hide()
		hands.setup(person,"mirror_guide" if i==0 else "mirror_guided")
		var local: Vector2=contact-person.position
		hands.reach=Vector2(32+local.x,92+local.y*D)
		if i==1 and nightgown.visible:nightgown.reach=hands.reach+Vector2(0,lift)
	if not sibylla.path.is_empty() or not child.path.is_empty():return true
	guided_legs.pop_front()
	if not guided_legs.is_empty():
		start_guided_leg(child)
		return true
	for hands in hand_poses:hands.hide();hands.queue_free()
	hand_poses.clear()
	sibylla.speed=105;child.speed=95
	sibylla.face(3);child.face(1)
	sibylla.sprite.show();child.sprite.show()
	return false
func animate_comb(child,t):
	if not is_instance_valid(comb_pose):
		sibylla.face(3);sibylla.sprite.hide();comb_pose=preload("res://scripts/play/actor_action_pose.gd").new();sibylla.add_child(comb_pose);comb_pose.setup(sibylla,"comb")
	var target: Vector2=child.position-sibylla.position
	comb_pose.reach=Vector2(32+target.x,92+target.y*D-49)
	comb_pose.frame_at(t)
	if t>=1:comb_pose.hide();comb_pose.queue_free();comb_pose=null;sibylla.sprite.show()
func _ready():
	super._ready()
	bed.scale.x=1.5;fixtures.bed_head.scale.x=1.5
	footprints[0]=Rect2(330,630,165,235)
	fixtures.bookshelf.hide();fixtures.mirror.position.x=650
	# Use the east wall beyond the bed route instead of hiding the wardrobe
	# behind the tall canopy. The bookcase stays hidden, including collision.
	fixtures.cabinet.position+=Vector2(430,550)
	vanity=Piece.new();vanity.kind="table";vanity.width=85;vanity.height=44;vanity.position=Vector2(650,540);add_child(vanity)
	# Reading/work table against the window; vanity to its right under mirror.
	# This releases the middle of the room as the dressing/bedside circulation.
	desk.position=Vector2(550,560);desk.width=95
	footprints.append(Rect2(610,510,80,25))
	Details.put(vanity,"writing",Vector2(0,-76))
	curtains=Node2D.new();curtains.z_index=-1;curtains.draw.connect(draw_curtains.bind(curtains));add_child(curtains)
func draw_curtains(c):
	# An attached canopy and bed curtains distinguish the noble child's room.
	for x in [328,488]:
		Gallery.box(c,x,635-135/D,5,225/D,"69523b")
	Gallery.box(c,328,635-135/D,165,7/D,"b39a67")
	for x in [334,465]:
		Gallery.box(c,x,635-128/D,22,110/D,"516276")
		Gallery.box(c,x+3,635-128/D,4,110/D,"7f91a4")
		Gallery.box(c,x+15,635-128/D,3,110/D,"334251")
