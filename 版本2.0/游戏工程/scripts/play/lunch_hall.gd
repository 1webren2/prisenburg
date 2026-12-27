extends "res://scripts/opening_arrival_stage.gd"

const ARRIVAL=HallPlan.STAIR_FOOT
const STAIR_ENTRY=HallPlan.STAIR_TOP
const HAIER_SPOT=Vector2(HallPlan.TABLE_X[1]+22,997)
const MEETING=Vector2(HallPlan.TABLE_X[1]-41,997)
const GARDEN_DOOR=HallPlan.DOOR_APPROACH
const GARDEN_THRESHOLD=HallPlan.OUTSIDE_THRESHOLD
const RETURN_HAIER=Vector2(699,1118)
var bounds=HallPlan.FLOOR
var tray
var hall_cover: Node2D
const RoomShade=preload("res://scripts/play/hall_room_shade.gd")
const ACTOR_SCALE=0.95

func _ready():
	super._ready()
	enter_hall()
	garden_gate.set_open(false)
	brown.hide()
	aubrey.hide()
	isabelle.hide()
	isabelle_hands.hide()
	empty_child_chair.show()
	haier.queue_free()
	haier=actor("res://assets/characters/haier/walk_child_v4.png",HAIER_SPOT,"res://assets/characters/haier/standing_child_v3.png")
	for person in [sibylla,haier]:
		person.visual_scale=ACTOR_SCALE
		person.visual_elevation=stair_lift
		person.update_frame()
	haier.face(3)
	tray=Node2D.new()
	tray.draw.connect(preload("res://scripts/hall_service.gd").lunch.bind(tray))
	dining_tables[1].add_child(tray)
	var tray_anchor:=HallView.at_height(Vector2(0,-24),dining_tables[1].height)
	tray.position=tray_anchor
	hall_cover=build_cover(Rect2(190,306,788,874),HallPlan.SIDE_OPENING,true)
	update_visibility(0.0)

func action_busy() -> bool:return false

func advance(delta: float):
	sibylla.advance_path(delta)
	haier.advance_path(delta)

func stair_lift(at: Vector2) -> float:
	if at.x>=HallPlan.STAIR_LEFT and at.x<HallPlan.STAIR_TREAD_RIGHT:
		return HallPlan.stair_elevation(at.y)
	return 0.0

func build_cover(footprint: Rect2,doorway: Vector2,faces_east: bool) -> Node2D:
	var cover=RoomShade.new()
	cover.footprint=footprint
	cover.doorway=doorway
	cover.faces_east=faces_east
	add_child(cover)
	return cover

func update_visibility(delta: float):
	var at: Vector2=sibylla.position
	hall_cover.fade_to(not HallPlan.can_see_hall(at),delta)
	var approach:=HallPlan.WASH_DOOR.grow_individual(8,0,8,63)
	var target:=1.0 if approach.has_point(at) else 0.0
	var next:=move_toward(laundry_door_fraction,target,delta*4.5) if delta>0 else target
	if not is_equal_approx(next,laundry_door_fraction):
		laundry_door_fraction=next
		queue_redraw()

func architecture_blocks(point: Vector2,half: Vector2) -> bool:
	# The dais is the raised audience set. Free walking stays on the lower floor.
	if point.x<958 and point.y<535+half.y:
		return true
	if point.x>=958 and point.y<607+half.y:
		return true
	if point.x>=HallPlan.STAIR_LEFT and point.y<HallPlan.STAIR_ARCH_Y+half.y:
		return true
	return point.y>=HallPlan.SOUTH_Y-half.y and (garden_gate.open_fraction<0.95 or absf(point.x-HallPlan.AISLE_X)>HallPlan.DOOR_WIDTH/2-half.x)

func register_furniture(layout):
	layout.bind(self,self,"hall_steps",Rect2(560,Dais.FOOTPRINT.end.y,Dais.STAIR_WIDTH,4*Dais.STEP_RUN))
	for table in dining_tables:
		layout.bind(self,table,"dining_table",table.ground_rect())
	for bench in dining_benches:
		layout.bind(self,bench,"bench",bench.ground_rect())
	for span in HallPlan.INNER_WALLS:
		layout.bind(self,self,"hall_wall",span)
	layout.bind(self,self,"hall_wall",HallPlan.EAST_WALL)
	layout.bind(self,self,"laundry_exterior",Rect2(HallPlan.WASH_SHELL.position,Vector2(HallPlan.WASH_SHELL.size.x,HallPlan.WASH_ROOM.end.y-HallPlan.WASH_SHELL.position.y)))
	for jamb in HallPlan.WASH_JAMBS:
		layout.bind(self,self,"laundry_exterior",jamb)
	layout.bind(self,hall_sideboard,"sideboard",Rect2(-24,-32,48,32))

