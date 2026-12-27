extends Node2D
const D=preload("res://scripts/world_projection.gd").DEPTH
const Building=preload("res://scripts/castle_building.gd")
const Paving=preload("res://scripts/limestone_paving.gd")
const Masonry=preload("res://scripts/castle_masonry.gd")
const ATLAS=preload("res://assets/environment/castle_v1/architecture.png")
const REGIONS=[Rect2(14,30,483,452),Rect2(544,16,454,469),Rect2(1037,145,485,281),Rect2(9,624,492,290),Rect2(528,660,483,252),Rect2(1165,523,235,474)]
var layout: Dictionary
var terrain: Node2D
var world: Node2D
var area: Node2D
var actor
var camera: Camera2D
var level=0
var overview=true
var title: Label
var hint: Label
var labels=[]
var solids=[]
var buildings=[]
var opened={}
var room_doors=[]

func _ready():
	get_window().title="普里森堡 · 整堡建筑 v1"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	layout=JSON.parse_string(FileAccess.get_file_as_string("res://data/castle_layout_v4.json"))
	for action in {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN]}:
		if not InputMap.has_action(action): InputMap.add_action(action)
	world=Node2D.new();world.scale.y=D;world.y_sort_enabled=true;add_child(world)
	terrain=preload("res://scripts/castle_canvas.gd").new();terrain.host=self;terrain.z_index=-20;world.add_child(terrain)
	actor=preload("res://scripts/arrival_actor.gd").new();world.add_child(actor)
	actor.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png");actor.speed=150
	camera=Camera2D.new();add_child(camera)
	var ui=CanvasLayer.new();add_child(ui)
	var panel=ColorRect.new();panel.position=Vector2(12,10);panel.size=Vector2(1128,74);panel.color=Color("182321ed");ui.add_child(panel)
	title=Label.new();title.position=Vector2(28,18);title.add_theme_font_size_override("font_size",22);ui.add_child(title)
	hint=Label.new();hint.position=Vector2(28,51);hint.add_theme_font_size_override("font_size",15);ui.add_child(hint)
	load_level(0)

func solid(rect: Rect2):
	var body=StaticBody2D.new();body.position=rect.get_center();area.add_child(body)
	var shape=CollisionShape2D.new();var form=RectangleShape2D.new();form.size=rect.size;shape.shape=form;body.add_child(shape);solids.append(body)
	return body

func label_at(text: String,at: Vector2):
	var label=Label.new();label.text=text;label.position=at;label.scale=Vector2(1,1/D);label.add_theme_font_size_override("font_size",17)
	label.add_theme_color_override("font_shadow_color",Color.BLACK);label.add_theme_constant_override("shadow_offset_x",1);label.add_theme_constant_override("shadow_offset_y",1)
	area.add_child(label);labels.append(label)

func building(index: int,rect: Array,name_text: String):
	var item=Building.new();item.texture=ATLAS;item.region=REGIONS[index];item.span=float(rect[2])*32
	item.position=Vector2((rect[0]+rect[2]/2.0)*32,(rect[1]+rect[3])*32)
	item.footprint=Vector2(rect[2]*32,rect[3]*32);world.add_child(item)
	item.reparent(area);buildings.append(item)
	label_at(name_text,item.position+Vector2(-40,15))
	return item

func load_level(value: int):
	level=value;opened.clear();room_doors.clear();labels.clear();solids.clear();buildings.clear()
	if area:
		world.remove_child(area);area.queue_free()
	area=Node2D.new();area.y_sort_enabled=true;world.add_child(area)
	if level==0: build_exterior()
	else: build_floor()
	overview=true;update_camera();terrain.queue_redraw()
	title.text="普里森堡 · "+("建筑群与院落" if level==0 else layout.floors[level-1].title)
	hint.text="WASD 移动  ·  Tab 总览/跟随  ·  1 整堡  2 一楼  3 二楼  4 三楼  ·  E 门/楼梯/主楼入口  ·  Esc 退出"

func build_exterior():
	actor.position=Vector2(1152,1910);actor.movement_bounds=Rect2(110,90,2084,2460)
	building(0,layout.manor.rect,"三层主楼")
	building(2,layout.barracks.rect,"营房 / 外庭")
	building(3,layout.service.rect,"勤务翼")
	# Curtain sections join corner towers and leave the south gate open.
	for spec in [[0,2,72,1.5],[0,65,33,1.5],[39,65,33,1.5]]:
		var cursor=float(spec[0])
		while cursor<spec[0]+spec[2]:
			var span=minf(8,spec[0]+spec[2]-cursor)
			var part=building(4,[cursor,spec[1],span,spec[3]],"")
			# Crop the last short section instead of shrinking its wall height.
			if span<8:
				part.region.size.x=REGIONS[4].size.x*span/8
				part.sprite.region_rect=part.region
				part.sprite.scale=Vector2(256/REGIONS[4].size.x,256/REGIONS[4].size.x/D)
				part.sprite.position=Vector2(-part.span/2,-REGIONS[4].size.y*part.sprite.scale.y)
			cursor+=span
	# East/west curtain walls are ground-plane structures with visible thickness.
	for x in [2,69]: solid(Rect2(x*32,100,24,1930))
	for at in layout.corner_towers: building(5,[at[0]-1.8,at[1]-1.8,3.6,3.6],"")
	var gate=building(1,[29,59,14,8],"门楼")
	gate.get_child(1).queue_free()
	solid(Rect2(29*32,61*32,4*32,6*32));solid(Rect2(39*32,61*32,4*32,6*32))
	label_at("观赏园",Vector2(230,710));label_at("洗衣院",Vector2(1780,1390))
	label_at("入口 → 主楼",Vector2(1200,1610))

func build_floor():
	actor.position=Vector2(25.4*64,6.6*64);actor.movement_bounds=Rect2(38,36,1716,826)
	var data=layout.floors[level-1]
	# Outer walls leave a south-side hall entrance, and an east stair bay.
	for rect in [Rect2(32,30,1728,12),Rect2(32,30,12,820),Rect2(1748,30,12,820),Rect2(32,838,700,12),Rect2(870,838,890,12)]: solid(rect)
	for room in data.rooms:
		var r=Rect2(room.rect[0]*64,room.rect[1]*64,room.rect[2]*64,room.rect[3]*64)
		label_at(room.name,r.position+Vector2(14,32))
		# Split each boundary around its authored door. Every room opens to corridor.
		var id=room.get("id","")
		var door={}
		for candidate in data.doors:
			if id!="" and id in candidate.get("connects",[]): door=candidate;break
		if level==1:
			for candidate in data.doors:
				var at=Vector2(candidate.x*64,candidate.y*64)
				if r.grow(1).has_point(at): door=candidate;break
		for side in range(4):
			var vertical=side in [1,3]
			var start=Vector2(r.end.x if side==1 else r.position.x,r.end.y if side==2 else r.position.y)
			var length=r.size.y if vertical else r.size.x
			var door_on=false;var distance=0.0
			if not door.is_empty() and (door.axis=="v")==vertical:
				var at=Vector2(door.x*64,door.y*64)
				door_on=absf((at.x-start.x) if vertical else (at.y-start.y))<1
				distance=(at.y-start.y) if vertical else (at.x-start.x)
			if door_on:
				wall_part(start,vertical,maxf(0,distance-34))
				wall_part(start+(Vector2(0,distance+34) if vertical else Vector2(distance+34,0)),vertical,maxf(0,length-distance-34))
			else: wall_part(start,vertical,length)
		if not door.is_empty(): room_doors.append({"at":Vector2(door.x*64,door.y*64),"vertical":door.axis=="v","name":room.name,"open":false,"body":null})
	for door in room_doors:
		door.body=solid(Rect2(door.at-Vector2(6,34) if door.vertical else door.at-Vector2(34,6),Vector2(12,68) if door.vertical else Vector2(68,12)))
	label_at("楼梯  E",Vector2(24.0*64,7.7*64))

func wall_part(at: Vector2,vertical: bool,length: float):
	if length<1:return
	solid(Rect2(at-Vector2(5,5),Vector2(10,length+10) if vertical else Vector2(length+10,10)))

func interact():
	if level==0:
		if actor.position.distance_to(Vector2(1216,690))<170: load_level(1)
		return
	for door in room_doors:
		if actor.position.distance_to(door.at)<100:
			door.open=not door.open;door.body.process_mode=Node.PROCESS_MODE_DISABLED if door.open else Node.PROCESS_MODE_INHERIT
			terrain.queue_redraw();return
	if actor.position.x>23.5*64:
		load_level(level+1 if level<3 else 0)

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.physical_keycode:
		KEY_1: load_level(0)
		KEY_2: load_level(1)
		KEY_3: load_level(2)
		KEY_4: load_level(3)
		KEY_TAB: overview=not overview
		KEY_E: interact()
		KEY_ESCAPE: get_tree().quit()

func _process(_delta): update_camera()
func update_camera():
	if overview:
		camera.zoom=Vector2(0.32,0.32) if level==0 else Vector2(0.60,0.60)
		camera.position=Vector2(1152,300) if level==0 else Vector2(896,220)
	else:
		camera.zoom=Vector2.ONE;camera.position=actor.global_position+Vector2(0,-90)
	for label in labels: label.scale=Vector2(1,1/D)/camera.zoom

func draw_exterior(c: CanvasItem):
	c.draw_rect(Rect2(-1000,-1600,4400,5200),Color("354737"))
	Paving.draw_floor(c,Rect2(100,100,2104,2000))
	# Broad straight reception route and threshold apron remain free of props.
	c.draw_rect(Rect2(1050,640,220,1540),Color(0.6,0.59,0.48,0.10))
	for x in [64,2208]:
		# Side curtains retain raised parapets, not a ground-level line.
		Masonry.draw_wall(c,Rect2(x-16,100-120/D,48,1990+120/D),1.0)
		c.draw_rect(Rect2(x-20,100-120/D,56,1990),Color(0.64,0.65,0.52,0.30))
		for y in range(100,2090,64):
			c.draw_rect(Rect2(x-22,y-120/D,14,31),Color("a8a58c"))
			c.draw_rect(Rect2(x+18,y-120/D,14,31),Color("969a81"))
	for r in [layout.garden,layout.laundry_yard]:
		var rect=Rect2(r[0]*32,r[1]*32,r[2]*32,r[3]*32)
		c.draw_rect(rect,Color("42543b"));c.draw_rect(rect,Color("91917a"),false,7)
	for x in [270,420,580]:
		for y in [280,450,620]: preload("res://scripts/gallery_garden.gd").plant(c,Vector2(x,y),32+posmod(y,17),x+y)
	# A moat is a design option, represented here as a dry ditch, not new prose.
	c.draw_rect(Rect2(-80,2240,2480,224),Color("34372e"))
	for y in range(2176,2560,24):
		c.draw_rect(Rect2(1056,y,192,22),Color("7d6950"));c.draw_line(Vector2(1058,y),Vector2(1246,y),Color("a18b65"),2)

func draw_floor(c: CanvasItem):
	c.draw_rect(Rect2(-1000,-1200,4000,3400),Color("1b2528"))
	Paving.draw_floor(c,Rect2(32,30,1728,820))
	var data=layout.floors[level-1]
	for room in data.rooms:
		var r=Rect2(room.rect[0]*64,room.rect[1]*64,room.rect[2]*64,room.rect[3]*64)
		c.draw_rect(r,Color(0.31,0.25,0.19,0.28))
	for body in solids:
		if not is_instance_valid(body) or body in room_doors.map(func(x):return x.body):continue
		var size=body.get_child(0).shape.size
		var r=Rect2(body.position-size/2,size)
		c.draw_rect(r,Color("b2ab91"));c.draw_rect(r,Color("626b5b"),false,1)
	for door in room_doors:
		var at=door.at
		if door.open:
			c.draw_line(at,at+(Vector2(45,-30) if door.vertical else Vector2(-32,-55)),Color("826246"),5)
		else: c.draw_line(at-Vector2(0,32) if door.vertical else at-Vector2(32,0),at+Vector2(0,32) if door.vertical else at+Vector2(32,0),Color("826246"),7)
	# Stair treads are shared between all three levels.
	for i in range(11):
		c.draw_rect(Rect2(24*64,3.2*64+i*18,140,16),Color("9b9c86") if i%2 else Color("7e8776"))
