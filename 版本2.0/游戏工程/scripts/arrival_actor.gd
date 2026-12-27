extends "res://scripts/player.gd"

# This map uses one source pixel per screen pixel for actors, against the
# existing two-times architectural tiles. Keep the original model labs intact.
const MAP_SCALE = 0.5
var gait_phase = 0.0
var held_direction_keys: Array = []
var vertical_walk: Texture2D
var visual_scale=1.0
var visual_elevation: Callable
const SIBYLLA_VERTICAL_WALKS={
	"walk_everyday_v7.png": "res://assets/characters/sibylla/walk_vertical_v17.png",
	"walk_vest_v7.png": "res://assets/characters/sibylla/walk_vertical_vest_v1.png",
}
const DIRECTION_KEYS = {KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN,KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT}

func _ready():
	super._ready()
	set_projection(preload("res://scripts/world_projection.gd").DEPTH,false)

func _input(event):
	if not event is InputEventKey: return
	var code = event.physical_keycode if event.physical_keycode!=0 else event.keycode
	if not DIRECTION_KEYS.has(code) or event.echo: return
	held_direction_keys.erase(code)
	if event.pressed and control_enabled: held_direction_keys.append(code)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: held_direction_keys.clear()

func movement_input() -> Vector2:
	if not control_enabled and demo_input==Vector2.ZERO:
		held_direction_keys.clear()
		return Vector2.ZERO
	if not held_direction_keys.is_empty(): return DIRECTION_KEYS[held_direction_keys.back()]
	var value=demo_input if demo_input!=Vector2.ZERO else Input.get_vector("move_left","move_right","move_up","move_down")
	# Action injection and scripted demos have no physical key timestamps.
	# Still keep these paths cardinal rather than reintroducing diagonal drift.
	if absf(value.x)>0.01: return Vector2(signf(value.x),0)
	return Vector2(0,signf(value.y))

func has_vertical_gait() -> bool:
	return vertical_walk!=null and facing in [0,1]

# Facing follows the last-key cardinal movement chosen above. The diagonal
# fallback is retained for direct callers, not used for keyboard movement.
func movement_facing(requested: Vector2, actual: Vector2, previous: int) -> int:
	if requested.length_squared()<0.001: return previous
	var horizontal = 2 if requested.x>0 else 3
	var vertical = 0 if requested.y>0 else 1
	if absf(requested.x)<0.01: return vertical
	if absf(requested.y)<0.01: return horizontal
	if actual.length_squared()>0.001:
		if absf(actual.x)>absf(actual.y)*2: return horizontal
		if absf(actual.y)>absf(actual.x)*2: return vertical
	return previous if previous in [horizontal,vertical] else horizontal

func gait_order() -> Array:
	if has_vertical_gait(): return [0,1,2,3,4,5]
	if not animation_order_override.is_empty(): return animation_order_override
	# The teacher's side inserts were painted at a different size from
	# the contact poses, so using them creates a jump on each half-step.
	if custom_atlas.get_file()=="walk_vest_v7.png" and pose_count()==5:return [0,2,4,2]
	# The inserted front/back frames change the whole silhouette. Use the
	# original contact/passing keys instead of rapidly flickering those inserts.
	if pose_count()==5 and facing in [0,1]: return [0,2,4,2]
	return FIVE_POSE_ORDER if pose_count()==5 else WALK_ORDER

func update_frame():
	super.update_frame()
	if not sprite: return
	var lift: float=visual_elevation.call(position) if visual_elevation.is_valid() else 0.0
	sprite.scale=Vector2(visual_scale,visual_scale/perspective)
	sprite.position=Vector2(-32*visual_scale,(-92*visual_scale-lift)/perspective)
	if moving and has_vertical_gait():
		sprite.texture=vertical_walk
		sprite.region_rect=Rect2(frame*64,0 if facing==0 else 96,64,96)
	elif moving and custom_atlas.ends_with("walk_everyday_v7.png"):
		# Measured source registration, in logical pixels: the middle front
		# key is two pixels lower; back keys drift horizontally by one pixel.
		var correction = Vector2.ZERO
		if facing==0 and frame==2: correction=Vector2(-1,-2)
		if facing==1 and frame==2: correction=Vector2(-1,0)
		if facing==1 and frame==4: correction=Vector2(-1,1)
		sprite.position+=Vector2(correction.x,correction.y/perspective)
	var stage := get_parent()
	if stage and stage.has_meta("ground_view"):
		stage.get_meta("ground_view").upright(sprite,visual_scale,visual_scale/perspective)

func _physics_process(delta):
	var direction = movement_input()
	var before = global_position
	velocity = direction*speed
	move_and_slide()
	position.x = clampf(position.x,movement_bounds.position.x,movement_bounds.end.x)
	position.y = clampf(position.y,movement_bounds.position.y,movement_bounds.end.y)
	var displacement = global_position-before
	moving = direction.length_squared()>0.001 and displacement.length_squared()>0.000001
	facing = movement_facing(direction,displacement,facing)
	if moving:
		var order = gait_order()
		var cycles_per_second = minf(1.6,8.0/order.size())
		gait_phase = fmod(gait_phase+minf(displacement.length()/cycle_distance(),delta*cycles_per_second),1.0)
		frame = order[mini(int(gait_phase*order.size()),order.size()-1)]
	else:
		frame = idle_frame()
		# Keep phase when stopping or turning, so taps cannot repeatedly kick
		# the same leg forward. Idle is still a separate planted pose.
	update_frame()
	queue_redraw()

func set_projection(depth: float, lateral: bool):
	super.set_projection(depth,lateral)
	sprite.scale = Vector2(1,1/depth)
	sprite.position = Vector2(-32,-92/depth)

func set_body_footprint(size: Vector2, offset = Vector2.ZERO):
	super.set_body_footprint(size*MAP_SCALE,offset*MAP_SCALE)

func select_atlas(path: String, idle_path: String = ""):
	var vertical_path: String=SIBYLLA_VERTICAL_WALKS.get(path.get_file(),"")
	vertical_walk=null if vertical_path.is_empty() else load(vertical_path)
	super.select_atlas(path,idle_path)
	speed *= MAP_SCALE

func select_model(version = 1):
	super.select_model(version)
	speed *= MAP_SCALE

func cycle_distance() -> float:
	return super.cycle_distance()*MAP_SCALE
