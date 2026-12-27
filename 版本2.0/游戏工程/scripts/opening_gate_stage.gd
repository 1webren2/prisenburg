extends Node2D

const Piece=preload("res://scripts/arrival_piece.gd")
const Actor=preload("res://scripts/opening_gate_actor.gd")
const Haier=preload("res://scripts/opening_haier.gd")
const Bridge=preload("res://scripts/opening_gate_bridge.gd")
const Coach=preload("res://scripts/opening_coach.gd")
const D=preload("res://scripts/world_projection.gd").DEPTH
const FOREST=preload("res://assets/environment/arrival/forest.png")
const DIRT=preload("res://assets/environment/arrival/dirt.png")
var brown
var sibylla
var john
var haier
var guard: Node2D
var coach: Node2D
var bridge: Node2D
var clock=0.0
var disembarking=false
var disembark_clock=0.0
var passengers_out=false
var crossing=false
var crossed=false
var crossing_clock=0.0
var cloth: Polygon2D
var cloth_mode="hidden"
var cloth_owner="sibylla"
var tilt=0.0
var tilt_target=0.0
var tilt_clock=0.0
var dust_clock=-1.0
var dust: Array[Polygon2D]=[]
var hit_count=0
var cue_hold=0.0
var escort_started=false
const BROWN_WAIT=Vector2(583,775)
const SIBYLLA_WAIT=Vector2(672,775)
const HAIER_WAIT=Vector2(630,740)

func actor(atlas: String,at: Vector2,idle=""):
	var person=Actor.new();add_child(person)
	person.select_atlas(atlas,idle);person.position=at
	person.set_body_footprint(Vector2(44,28),Vector2(0,-6))
	person.face(1)
	return person

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled=true
	bridge=Bridge.new();bridge.position=Vector2(620,400);add_child(bridge)
	# The rear curtain has a real central opening aligned with the arch.
	for side in [-1,1]:
		var curtain=Piece.new();curtain.kind="wall";curtain.width=(1408-160)/2.0;curtain.height=160
		curtain.position=Vector2(620+side*(80+curtain.width/2),180);curtain.solid=false;add_child(curtain)

	var architecture=preload("res://scripts/formal_gate_architecture.gd").new()
	architecture.position=Vector2(620,400);add_child(architecture)

	coach=Coach.new();coach.position=Vector2(260,735);add_child(coach)
	brown=actor("res://assets/characters/brown/walk_v2.png",Vector2(295,795),"res://assets/characters/brown/idle_v2.png")
	brown.speed=56;brown.visible=false
	brown.set_body_footprint(Vector2(72,38),Vector2(0,-6))
	sibylla=actor("res://assets/characters/sibylla/walk_everyday_v7.png",Vector2(266,817))
	sibylla.speed=52;sibylla.visible=false
	john=actor("res://assets/characters/generic_npcs_style_v2/yard_servant_walk.png",Vector2(292,805),"res://assets/characters/generic_npcs_style_v2/yard_servant_idle.png")
	john.face(2)
	# Non-destructive local palette variant of the credited yard-servant pack.
	var shader=Shader.new()
	shader.code="shader_type canvas_item; void fragment(){vec4 c=texture(TEXTURE,UV); if(c.r>0.45 && c.r>c.g*1.18 && c.g>c.b*1.12){c.rgb*=vec3(0.68,0.62,0.55);} COLOR=c;}"
	var material=ShaderMaterial.new();material.shader=shader;john.sprite.material=material
	haier=Haier.new();haier.position=HAIER_WAIT;add_child(haier)
	haier.shelter_party()
	guard=Node2D.new();guard.position=Vector2(795,360);guard.z_index=3;add_child(guard)
	var opening=Polygon2D.new();opening.polygon=PackedVector2Array([Vector2(-25,-58/D),Vector2(25,-58/D),Vector2(25,0),Vector2(-25,0)])
	opening.color=Color("171e25");guard.add_child(opening)
	var head=Sprite2D.new();head.texture=preload("res://assets/characters/generic_npcs_style_v2/gate_chain_idle.png")
	head.region_enabled=true;head.region_rect=Rect2(0,0,64,56)
	head.centered=false;head.position=Vector2(-32,-56/D);head.scale=Vector2(1,1/D);guard.add_child(head)
	guard.hide()
	cloth=Polygon2D.new();cloth.z_index=4
	cloth.polygon=PackedVector2Array([Vector2(-4,-2/D),Vector2(3,-1/D),Vector2(5,2/D),Vector2(0,4/D),Vector2(-4,2/D)])
	cloth.color=Color("e0dcd0");cloth.hide();add_child(cloth)
	for i in range(9):
		var puff=Polygon2D.new();puff.z_index=4;puff.color=Color("b8af92")
		puff.polygon=PackedVector2Array([Vector2(-6,-2),Vector2(-2,-5),Vector2(5,-3),Vector2(8,1),Vector2(2,4),Vector2(-5,3)])
		puff.hide();add_child(puff);dust.append(puff)

func event(name: String):
	match name:
		"disembark": disembarking=true;brown.show()
		"guard_appears": guard.show()
		"offer_handkerchief": cloth_mode="offer";cloth_owner="brown";cloth.hide();cue_hold=0.35
		"return_handkerchief": cloth_mode="return";cloth_owner="sibylla";cloth.hide();cue_hold=0.35
		"stow_handkerchief": cloth_mode="hidden";cloth.hide()
		"look_at_haier": sibylla.face(3);brown.face(2)
		"umbrella_tilt": tilt_target=deg_to_rad(15);tilt_clock=0;brown.face(2);cue_hold=0.5
		"umbrella_recover": tilt_target=0
		"lower_bridge": bridge.lower()

func action_busy() -> bool:
	return (disembarking and not passengers_out) or bridge.lowering or cue_hold>0.001

func stage_attention(paragraph: int):
	if not passengers_out or crossing: return
	if paragraph in [30,31,32,33]:
		brown.face(1);sibylla.face(1)
	else:
		brown.face(2);sibylla.face(3)

func begin_crossing():
	if crossing or bridge.fraction<1.0: return
	crossing=true
	# An open triangle: adults abreast, child greeting from the near-gate side.
	# The shaft remains vertical; nobody has to trail outside the canopy.
	escort_started=true;brown.speed=sibylla.speed
	brown.walk_to([Vector2(BROWN_WAIT.x,350)])
	sibylla.walk_to([Vector2(SIBYLLA_WAIT.x,350)])

func advance(delta: float):
	clock+=delta
	cue_hold=maxf(0,cue_hold-delta)
	bridge.advance(delta)
	if bridge.fraction>=1.0 and hit_count==0:
		hit_count=1;dust_clock=0
	if disembarking and not passengers_out:
		disembark_clock+=delta
		if brown.path.is_empty() and disembark_clock-delta<0.01:
			brown.walk_to([Vector2(BROWN_WAIT.x,795),BROWN_WAIT])
		if disembark_clock>=1.0 and not sibylla.visible:
			sibylla.show();sibylla.walk_to([Vector2(540,817),Vector2(SIBYLLA_WAIT.x,817),SIBYLLA_WAIT])
		brown.advance_path(delta)
		if sibylla.visible: sibylla.advance_path(delta)
		passengers_out=sibylla.visible and brown.path.is_empty() and sibylla.path.is_empty()
		if passengers_out: brown.face(2);sibylla.face(3)
	if crossing:
		crossing_clock+=delta
		sibylla.advance_path(delta)
		if escort_started:
			brown.advance_path(delta)
			var before=haier.position
			haier.position=haier.position.move_toward(Vector2(HAIER_WAIT.x,350),sibylla.speed*delta)
			haier.advance_escort(haier.position-before)
		# Fade through the deep doorway only after each actor physically arrives.
		if brown.position.y<=350.1: brown.hide()
		if haier.position.y<=350.1: haier.hide()
		if sibylla.position.y<=350.1: sibylla.hide()
		crossed=not brown.visible and not sibylla.visible and not haier.visible
	tilt=move_toward(tilt,tilt_target,delta*0.65)
	haier.set_umbrella_tilt(tilt)
	tilt_clock+=delta
	if not crossing:
		haier.position.x=HAIER_WAIT.x+roundf(sin(tilt_clock*21)*1.0) if tilt_target>0 and tilt_clock<0.5 else HAIER_WAIT.x
	if dust_clock>=0:
		dust_clock+=delta
		for i in range(dust.size()):
			var puff=dust[i];puff.visible=dust_clock<1.3
			puff.position=Vector2(552+i*17,640-15*dust_clock-(i%3)*4)
			puff.modulate.a=maxf(0,0.45-dust_clock*0.35)
	queue_redraw()

func _draw():
	for y in range(-320,1248,64):
		for x in range(-128,1280,64):
			draw_texture_rect_region(FOREST,Rect2(x,y,64,64),Rect2(0,0,32,32),Color("929b8d"))
	for y in range(640,960,64):
		for x in range(-128,1280,64):
			draw_texture_rect_region(DIRT,Rect2(x,y,64,64),Rect2(32,96,32,32),Color("858174"))
	# An actual moat and its two banks make the bridge motion legible.
	draw_rect(Rect2(-128,422,1408,208),Color("273e47"))
	for y in [426,620]: draw_rect(Rect2(-128,y,1408,12),Color("4c5248"))
	for i in range(42):
		var x=fposmod(i*139+clock*8,1152)
		var y=446+(i*37)%159
		draw_line(Vector2(x,y),Vector2(x+17,y),Color("48646c"),1)
	# The castle-side approach continues beyond the gate's hinge.
	draw_rect(Rect2(524,400-192/D,192,192/D),Color("172125"))
	draw_rect(Rect2(548,300,144,122),Color("606057"))
