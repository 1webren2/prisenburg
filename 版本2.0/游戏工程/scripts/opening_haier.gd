extends Node2D

const D=preload("res://scripts/world_projection.gd").DEPTH
const HOLDING=preload("res://assets/characters/haier/holding_umbrella_v1.png")
const HAND_GRIP=Vector2(-9,-32)
var sprite: Sprite2D
var umbrella: Node2D
var canopy_overlay: Node2D
const WALK=preload("res://assets/characters/haier/umbrella_back_walk_v2.png")
const BACK_IDLE=preload("res://assets/characters/haier/umbrella_back_idle_v2.png")
var walking_phase=0.0
var current_grip=HAND_GRIP
var escorting=false
var walking_frame=2
var grip_cache={}

func shelter_party():
	# A shared rain parasol: the canopy reaches across the two adults while
	# the shaft still terminates at the child's hand.
	umbrella.canopy_width_scale=2.25
	umbrella.canopy_depth_scale=1.0
	umbrella.canopy_shift=Vector2(0,-12)
	umbrella.queue_redraw()

func advance_escort(displacement: Vector2):
	escorting=true
	# The grip/forearm are in front of the chest, on the far side of this back
	# view. Hair and torso must occlude the lower shaft, not vice versa.
	umbrella.z_index=0;umbrella.draw_canopy=false;umbrella.queue_redraw()
	canopy_overlay.show()
	var moving=displacement.length()>0.001
	if moving:
		walking_phase=fmod(walking_phase+displacement.length()/56.0,1.0)
		walking_frame=[0,1,2,3,4,3,2,1][mini(int(walking_phase*8),7)]
		sprite.texture=WALK;sprite.region_enabled=true
		sprite.region_rect=Rect2(walking_frame*64,0,64,96)
	else:
		sprite.texture=BACK_IDLE;sprite.region_enabled=true
		sprite.region_rect=Rect2(0,0,64,96)
	# Raised fist at the outer shoulder/chest edge, never the hanging rear hand.
	var key=str(sprite.texture.resource_path)+str(sprite.region_rect)
	if not grip_cache.has(key):
		var frame_image=sprite.texture.get_image().get_region(Rect2i(sprite.region_rect))
		var total=Vector2.ZERO
		var count=0
		for y in range(48,62):
			for x in range(12,26):
				var c=frame_image.get_pixel(x,y)
				if c.a>0.5 and c.r>0.5 and c.r>c.g*1.13 and c.g>c.b*1.1:
					total+=Vector2(x,y);count+=1
		assert(count>0,"Back carrying pose must contain its raised grip")
		grip_cache[key]=total/count-Vector2(32,92)
	current_grip=grip_cache[key]
	set_umbrella_tilt(0)

func _ready():
	name="HaierWaiting"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite=Sprite2D.new();sprite.texture=HOLDING
	sprite.centered=false;sprite.position=Vector2(-32,-92/D)
	sprite.scale=Vector2(1,1/D)
	sprite.z_index=1
	add_child(sprite)
	umbrella=preload("res://scenes/rain_umbrella.tscn").instantiate()
	# Register the prop to the pose's measured fist, not a floating head offset.
	umbrella.position=projected(HAND_GRIP-umbrella.GRIP)
	# Shaft sits beside the face, in front of long hair, and stops ABOVE the
	# fingers. The pose supplies the short lower handle and enclosing fist.
	umbrella.z_index=2
	add_child(umbrella)
	canopy_overlay=preload("res://scenes/rain_umbrella.tscn").instantiate()
	canopy_overlay.draw_shaft=false;canopy_overlay.z_index=2
	add_child(canopy_overlay);canopy_overlay.hide()
	queue_redraw()

func projected(at: Vector2) -> Vector2: return Vector2(at.x,at.y/D)

func set_umbrella_tilt(angle: float):
	# Rotate in upright screen space around the fist, not around the canopy.
	var projection=Transform2D(Vector2(1,0),Vector2(0,1/D),Vector2.ZERO)
	var inverse_projection=Transform2D(Vector2(1,0),Vector2(0,D),Vector2.ZERO)
	var about_hand=Transform2D(angle,current_grip-umbrella.GRIP.rotated(angle))
	umbrella.transform=projection*about_hand*inverse_projection
	if canopy_overlay:
		canopy_overlay.transform=umbrella.transform
		canopy_overlay.canopy_width_scale=umbrella.canopy_width_scale
		canopy_overlay.canopy_depth_scale=umbrella.canopy_depth_scale
		canopy_overlay.canopy_shift=umbrella.canopy_shift
		canopy_overlay.queue_redraw()

func _draw():
	# Same grounded child scale; holding pose is separate from the walk sheet.
	draw_colored_polygon(PackedVector2Array([Vector2(-17,-2),Vector2(-9,-8),Vector2(12,-7),Vector2(19,-1),Vector2(8,5),Vector2(-10,5)]),Color(0.04,0.06,0.08,0.28))

func cycle_distance() -> float: return 56.0
