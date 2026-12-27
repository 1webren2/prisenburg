extends Node3D

# The player, props and camera share the hall plan's coordinates. Godot uses
# metres, +Z south and +Y up. This scene never opens the campaign or its saves.
const UNIT := 0.02
const ANGLE := 44.0
const GAIT := [0,1,2,3,4,3,2,1]
const STOPS := [Vector2(635,645),Vector2(742,997),Vector2(1263,1060),Vector2(640,504)]
const FONT := preload("res://assets/ui/fonts/NotoSansSC.ttf")
@onready var body:CharacterBody3D = $Sibylla
@onready var camera:Camera3D = $Camera
@onready var sun:DirectionalLight3D = $Daylight
@onready var tray:Node3D = $Castle/Tray
var env := Environment.new()
var window_light:=OmniLight3D.new()
var daylight_mask:=Node3D.new()
const BAYS := [178,415,670]
const SLANT := .32
var halos:Array[Sprite3D]=[]
var lights:Array[OmniLight3D]=[]
var strengths:Array[float]=[]
var contact := GradientTexture2D.new()
var hero:Sprite3D
var haier:Sprite3D
var caption := Label.new()
var night := false
var time := 0.0
var distance := 0.0
var facing := 3
var zoom_size := 11.6

static func point(x:float,y:float,z:=0.0) -> Vector3:
	return Vector3(x-640,z,y-645)*UNIT

func location() -> Vector2:
	return Vector2(body.position.x,body.position.z)/UNIT+Vector2(640,645)

func _ready():
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hall3d/plan.json"))
	get_viewport().msaa_3d=Viewport.MSAA_4X
	camera.rotation_degrees.x=-ANGLE
	build_collision(plan.blocks)
	contact.gradient=Gradient.new()
	contact.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	contact.fill=GradientTexture2D.FILL_RADIAL
	contact.fill_from=Vector2(.5,.5)
	contact.fill_to=Vector2(1,.5)
	build_lights(plan.lights)
	# The clerestory mask already supplies the west wall's directional shadows.
	for mesh in $Castle.get_children():
		if mesh is MeshInstance3D and (mesh.name.begins_with("WestLight") or mesh.name=="WestGallery"):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in plan.shadows:
		shadow(self,point(s[0],s[1],s[2]+.9),s[3],s[4],s[5])
	hero=person(body,preload("res://assets/characters/sibylla/walk_servant_v7.png"),5)
	shadow(body,Vector3.UP*.034,39,22,.81)
	haier=person(self,preload("res://assets/characters/haier/standing_child_v3.png"),4)
	haier.frame=3
	haier.position=point(804,997,1.6)
	shadow(self,point(804,997,.8),32,19,.8)
	set_night(false)
	build_help()
	visit(0)

func collider(parent:PhysicsBody3D,shape:Shape3D,p:Vector3,tilt:=0.0):
	var node:=CollisionShape3D.new()
	node.shape=shape
	node.position=p
	node.rotation.x=tilt
	parent.add_child(node)

func box(x:float,y:float,z:float,w:float,d:float,h:float):
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,d)*UNIT
	collider($Collision,shape,point(x,y,z+h/2))

func ramp(x:float,start:float,end:float,w:float,h:float):
	# One inclined contact surface per flight keeps the walking cycle smooth.
	var angle:=atan2(h,end-start)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,6,Vector2(end-start,h).length())*UNIT
	var offset:=Vector3.UP.rotated(Vector3.RIGHT,angle)*3*UNIT
	collider($Collision,shape,point(x,(start+end)*.5,h*.5)-offset,angle)

func build_collision(blocks:Array):
	for b in blocks:box(b[0],b[1],b[2],b[3],b[4],b[5])
	box(760,760,-15,1130,920,15)
	box(560,432.5,0,710,205,28)
	box(1263,744,0,88,56,59.8)
	ramp(640,535,583,160,28)
	ramp(1263,772,1006,88,59.8)
	for x in [560,720]:box(x,558,0,3,48,35)
	box(200,760,0,18,900,170)
	box(560,330,0,710,16,180)
	box(1315,1096,0,15,185,160)
	box(640,1193,0,150,12,130)
	box(804,997,0,22,22,82)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.216
	capsule.height=1.46
	collider(body,capsule,Vector3.UP*.73)

func person(parent:Node3D,tex:Texture2D,columns:int) -> Sprite3D:
	var card:=Sprite3D.new()
	card.texture=tex
	card.hframes=columns
	card.vframes=tex.get_height()/96
	card.pixel_size=UNIT*.95
	card.offset=Vector2(0,44)
	card.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	card.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	# Stay upright in world space so a table behind a character can't cut
	# through their face. Compensate for the fixed orthographic camera.
	card.scale.y=1.0/cos(deg_to_rad(ANGLE))
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(card)
	return card

func shadow(parent:Node3D,at:Vector3,w:float,d:float,opacity:float):
	var plane:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(w,d)*UNIT
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture=contact
	mat.albedo_color=Color(.035,.018,.025,opacity)
	mesh.material=mat
	plane.mesh=mesh
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position=at
	parent.add_child(plane)

# The cutaway hides the west clerestory. Project its stonework onto a
# horizontal shadow caster above the set, out of the camera's colour pass.
func roof_panel(x0:float,x1:float,y0:float,y1:float):
	var panel:=MeshInstance3D.new()
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in [Vector2(x0,y0),Vector2(x1,y0),Vector2(x0,y1),Vector2(x1,y1)]:
		mesh.surface_add_vertex(point(p.x,p.y+p.x*SLANT,320))
	mesh.surface_end()
	panel.mesh=mesh
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	daylight_mask.add_child(panel)

func build_clerestory():
	add_child(daylight_mask)
	roof_panel(-800,-92,-500,1600)
	roof_panel(298,1700,-500,1600)
	var start:=-500.0
	for y in BAYS:
		roof_panel(-92,298,start,y)
		roof_panel(-92,298,y+52,y+57)
		for x in [12,182]:
			roof_panel(x,x+6,y,y+109)
		start=y+109
	roof_panel(-92,298,start,1600)
	for pos in [point(590,525,145),point(766,872,130)]:
		var bounce:=OmniLight3D.new()
		bounce.position=pos
		bounce.light_color=Color("ffe2b6")
		bounce.light_energy=.41
		bounce.omni_range=6.8
		bounce.omni_attenuation=1.7
		bounce.light_specular=0
		daylight_mask.add_child(bounce)

# Sample the window projection at waist height, feathered across the sprite.
func daylight_tint(pos:Vector3)->Color:
	var ray:Vector3=-sun.basis.z
	var hit:=pos+Vector3.UP*.78
	hit+=ray*((320*UNIT-hit.y)/ray.y)
	var x:=hit.x/UNIT+640
	var y:=hit.z/UNIT+645-x*SLANT
	var intensity:=0.0
	for bay in BAYS:
		intensity=maxf(intensity,1.0-smoothstep(33,76,absf(y-bay-54.5)))
	intensity*=1.0-smoothstep(165,228,absf(x-103))
	return Color("c0c4d2").lerp(Color("fff2cf"),intensity)

func build_lights(lamps:Array):
	build_clerestory()
	$World.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("111720")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	sun.rotation_degrees=Vector3(-50,-42,0)
	window_light.position=point(640,386,150)
	window_light.omni_range=5.5
	window_light.omni_attenuation=1.25
	add_child(window_light)
	for a in lamps:
		var light:=OmniLight3D.new()
		light.position=point(a[0],a[1],a[2])
		light.light_color=Color("ffac59") if lights.size()>0 else Color("ff7634")
		light.omni_range=a[4]*UNIT
		light.omni_attenuation=1.5
		light.shadow_enabled=lights.is_empty()
		add_child(light)
		lights.append(light)
		strengths.append(a[3])
		var halo:=Sprite3D.new()
		halo.texture=contact
		halo.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.pixel_size=.04 if halos.is_empty() else .019
		halo.position=light.position+Vector3(0,.035,.08)
		halo.visible=a[0]!=1263
		add_child(halo)
		halos.append(halo)

func set_night(value:bool):
	night=value
	daylight_mask.visible=not night
	env.ambient_light_color=Color("879ace") if night else Color("b4c8ea")
	env.ambient_light_energy=.33 if night else .46
	sun.rotation_degrees=Vector3(-50,-42,0) if night else Vector3(-36,-112,0)
	sun.shadow_blur=1.0 if night else 2.6
	sun.light_color=Color("86a6ec") if night else Color("ffdc9e")
	sun.light_energy=.24 if night else .75
	window_light.light_color=Color("8ab2ea") if night else Color("f7e5c6")
	window_light.light_energy=.32 if night else 1.02
	for actor in [hero,haier]:
		actor.modulate=Color("b6bbd4") if night else Color("fff4e4")

func build_help():
	for label in [caption,Label.new()]:
		$Help.add_child(label)
		label.add_theme_font_override("font",FONT)
		label.add_theme_font_size_override("font_size",16)
		label.add_theme_color_override("font_color",Color("ffe8bd"))
		var panel:=StyleBoxFlat.new()
		panel.bg_color=Color("12141ce6")
		panel.content_margin_left=14
		panel.content_margin_right=14
		panel.content_margin_top=7
		panel.content_margin_bottom=7
		panel.border_color=Color("b79b63")
		panel.border_width_left=2
		label.add_theme_stylebox_override("normal",panel)
		if label==caption:
			label.position=Vector2(18,18)
		else:
			label.text="WASD / 方向键  移动     1–4  定位     Tab  昼夜     滚轮  远近     H  隐藏提示"
			label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			label.position.y-=16

func visit(index:int):
	var p:Vector2=STOPS[index]
	body.position=point(p.x,p.y,28.1 if index==3 else .1)
	body.velocity=Vector3.ZERO
	facing=[3,2,1,0][index]
	hero.frame=facing*5+2
	frame_view(1.0)

func frame_view(weight:float):
	var focus:=body.position
	var half_width:=zoom_size*get_viewport().get_visible_rect().size.aspect()*.5
	var margin:=minf(half_width*.84,7.5)
	var west:=-9.0+margin
	var east:=13.58-margin
	focus.x=clampf(focus.x,west,east)
	focus.z=clampf(focus.z,-1.9,11.65-minf(zoom_size*.34/sin(deg_to_rad(ANGLE)),6.2))
	focus.y=focus.y*.6+.87
	camera.position=camera.position.lerp(focus+camera.basis.z*34.0,weight)
	camera.size=lerpf(camera.size,zoom_size,weight)

func at_tray()->bool:
	return location().distance_to(Vector2(782,958))<69

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom_size=maxf(7,zoom_size-.7)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom_size=minf(19,zoom_size+.7)
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.keycode:
		KEY_1,KEY_2,KEY_3,KEY_4:visit(event.keycode-KEY_1)
		KEY_TAB:set_night(not night)
		KEY_H:$Help.visible=not $Help.visible
		KEY_E:
			if at_tray():tray.visible=not tray.visible
		KEY_ESCAPE:get_tree().quit()

func _physics_process(delta):
	var dir:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	dir.x+=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	dir.y+=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	walk(dir.limit_length(),delta)

func walk(dir:Vector2,delta:float):
	var before:=body.position
	body.velocity=Vector3(dir.x*2.1,minf(body.velocity.y,0.0)-24*delta,dir.y*2.1/sin(deg_to_rad(ANGLE)))
	body.move_and_slide()
	var stride:=Vector2(body.position.x-before.x,body.position.z-before.z).length()
	if not dir.is_zero_approx():
		if absf(dir.x)>absf(dir.y):facing=2 if dir.x>0 else 3
		else:facing=0 if dir.y>0 else 1
	distance+=stride
	hero.frame=5*facing+(GAIT[int(distance*8)%8] if stride>.0001 else 2)
	hero.position.y=.034
	frame_view(1-exp(-delta*10))

func _process(delta):
	time+=delta
	if not night:
		hero.modulate=daylight_tint(body.position)
		haier.modulate=daylight_tint(haier.position)
	for i in lights.size():
		var pulse:=1.0+.054*sin(time*6.3+i)+.034*sin(time*10.1-i)
		lights[i].light_energy=strengths[i]*pulse*(.74 if night else .40)
		halos[i].modulate=Color(1,.55,.14,pulse*(.32 if night else .16))
	var p:=location()
	var area:="一楼大厅"
	if p.x>981:area="东侧楼梯" if p.x>1219 else "洗衣房外"
	elif p.y<583:area="主位高台"
	elif p.y>1100:area="南门"
	var text:=area+"   ·   "+("夜晚" if night else "白昼")
	if at_tray():text+="     E  "+("取下餐盘" if tray.visible else "放回餐盘")
	if caption.text!=text:caption.text=text

