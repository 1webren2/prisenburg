extends "res://scripts/arrival_actor.gd"

# Authored cardinal paths use the accepted atlases/gait. No player input,
# teleports, diagonal sliding or independent animation clock during a cutscene.
var path: Array[Vector2]=[]

func _ready():
	super._ready()
	control_enabled=false
	set_physics_process(false)
	set_process_input(false)

func walk_to(points: Array):
	path.clear()
	for point in points: path.append(point)

func advance_path(delta: float):
	var budget=delta*speed
	var travelled=0.0
	while budget>0.001 and not path.is_empty():
		var offset=path[0]-position
		var basis=(get_parent() as Node2D).global_transform
		var distance_left=basis.basis_xform(offset).length()
		if distance_left<0.001:
			path.pop_front();continue
		var stride=minf(distance_left,budget)
		var direction=offset/distance_left
		facing=movement_facing(direction,direction,facing)
		position+=direction*stride
		travelled+=stride;budget-=stride
		if stride>=distance_left: path.pop_front()
	moving=travelled>0.001 and not path.is_empty()
	if moving:
		gait_phase=fmod(gait_phase+travelled/cycle_distance(),1.0)
		var order=gait_order()
		frame=order[mini(int(gait_phase*order.size()),order.size()-1)]
	else: frame=idle_frame()
	update_frame()

func face(direction: int):
	facing=direction;moving=false;frame=idle_frame();update_frame()

func _draw():
	# A diffuse rainy-day contact belongs to the feet on the ground plane,
	# independent of the upright sprite's view or gait frame.
	if visible and is_instance_valid(sprite) and sprite.visible:
		var radius=maxf(12.0,footprint_size.x*0.60)
		for layer in range(2):
			var points=PackedVector2Array()
			for i in range(20):
				points.append(Vector2(1,-2)+Vector2(cos(i*TAU/20)*(radius+layer*3),sin(i*TAU/20)*(4+layer*2)))
			draw_colored_polygon(points,Color(0.05,0.07,0.07,0.12 if layer==0 else 0.055))
	super._draw()

# Two steps per cycle in ground coordinates. Production paths are faster than
# the model lab; never inherit its 16-unit cycle (4-5 cycles/sec here).
func cycle_distance() -> float:
	return 56.0 if custom_atlas.contains("child") else 64.0
