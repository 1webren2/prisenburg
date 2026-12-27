extends "res://scripts/play/house_area.gd"

const ENTRY=Vector2(836,555)
const MEAL_SPOT=Vector2(517,781)
const HAIER_SEAT=Vector2(600,780)
const EXIT=Vector2(860,545)
const HallPlan=preload("res://scripts/hall_floor_plan.gd")
const Pose=preload("res://scripts/play/lunch_ground_pose.gd")
const TREES=[Vector2(360,615),Vector2(466,529),Vector2(616,564),Vector2(734,632)]
const TREE_ART=preload("res://assets/environment/arrival/treetop.png")
var tray
var gate
var sibylla_seated
var haier_seated
var trees=[]

func _ready():
	y_sort_enabled=true
	bounds=Rect2(275,480,635,460)
	var shell=Node2D.new()
	shell.z_index=-10
	add_child(shell)
	shell.draw.connect(draw_garden.bind(shell))
	sibylla=actor("res://assets/characters/sibylla/walk_servant_v7.png",ENTRY)
	haier=actor("res://assets/characters/haier/walk_child_v4.png",ENTRY+Vector2(-55,42),"res://assets/characters/haier/standing_child_v3.png")
	sibylla_seated=Pose.new()
	sibylla.add_child(sibylla_seated);sibylla_seated.hide()
	haier_seated=Pose.new();haier_seated.child=true
	haier.add_child(haier_seated);haier_seated.hide()
	for i in range(TREES.size()):
		var tree=Node2D.new()
		tree.position=TREES[i]
		tree.scale=Vector2.ONE*[1.12,1.22,0.87,1.09][i]
		add_child(tree)
		tree.draw.connect(draw_tree.bind(tree,i%2==0))
		trees.append(tree)
	tray=preload("res://scripts/play/lunch_tray.gd").new()
	add_child(tray)
	tray.position=Vector2(559,754)
	tray.hide()
	gate=preload("res://scripts/arrival_authored_portal.gd").new()
	gate.position=Vector2(EXIT.x,480)
	gate.width=HallPlan.DOOR_WIDTH
	gate.HEIGHT=HallPlan.DOOR_HEIGHT
	gate.show_interior=true
	add_child(gate)

func draw_garden(shell: Node2D):
	const Art=preload("res://scripts/arrival_authored_art.gd")
	Gallery.material(shell,Rect2(-200,-900,1600,2400),3,Vector2(430,420),Color("819272"))
	# This is the outside face of the same south wall, with the hall
	# entrance's arched double leaves and the paving continuing across it.
	var facade_top=480-HallPlan.DOOR_HEIGHT/D-40
	Gallery.ashlar(shell,Rect2(-200,facade_top,1600,480-facade_top))
	Gallery.dressed(shell,Rect2(-200,facade_top,1600,13),Color("a3a58d"))
	var door_left=EXIT.x-HallPlan.DOOR_WIDTH/2
	for span in [Rect2(-200,464,door_left+200,16),Rect2(door_left+HallPlan.DOOR_WIDTH,464,1400-door_left-HallPlan.DOOR_WIDTH,16)]:
		Gallery.dressed(shell,span,Color("b7b198"))
	Gallery.dressed(shell,Rect2(door_left,480,HallPlan.DOOR_WIDTH,17),Color("b7b198"))
	Art.paving(shell,Rect2(door_left,497,HallPlan.DOOR_WIDTH,218))
	Art.paving(shell,Rect2(732,664,door_left-732,51))
	Gallery.poly(shell,[Vector2(424,660),Vector2(584,632),Vector2(689,711),Vector2(679,827),Vector2(507,875),Vector2(438,823)],Color(0.10,0.16,0.09,0.18))
	for i in range(13):
		var at=Vector2(395+i*23,848+(i*31)%55)
		Art.shrub(shell,at,12+i%4)
	for i in range(TREES.size()):
		shell.draw_set_transform(TREES[i]+Vector2(32,10),0,Vector2(1,0.44/D))
		shell.draw_circle(Vector2.ZERO,61,Color(0.1,0.16,0.10,0.32),true,-1,false)
	shell.draw_set_transform(Vector2.ZERO)
	for at in [Vector2(328,680),Vector2(398,650),Vector2(684,687),Vector2(746,696),Vector2(322,873),Vector2(740,910)]:
		Art.shrub(shell,at,39,true)

func draw_tree(node: Node2D,tall_crown: bool):
	node.draw_set_transform(Vector2.ZERO,0,Vector2(1,1/D))
	node.draw_colored_polygon(PackedVector2Array([Vector2(-11,3),Vector2(-5,-8),Vector2(-6,-48),Vector2(7,-48),Vector2(6,-5),Vector2(11,3)]),Color("524d37"))
	node.draw_line(Vector2(-3,1),Vector2(-2,-47),Color("817156"),3)
	var crown=Rect2(0,0,96,96) if tall_crown else Rect2(96,0,96,96)
	node.draw_texture_rect_region(TREE_ART,Rect2(-52,-116,104,100),crown,Color("a0ab88"))

func action_busy() -> bool:return false

func advance(delta: float):
	sibylla.advance_path(delta)
	haier.advance_path(delta)
