extends CharacterBody2D

const SIZE = Vector2(64, 96)
const FOOT = Vector2(32, 92)
const WALK_ORDER = [0, 1, 2, 1]
const FIVE_POSE_ORDER = [0,1,2,3,4,3,2,1]
var speed = 145.0
var facing = 0
var moving = false
var elapsed = 0.0
var frame = 1
var perspective = 0.65
var side_view = false
var show_feet = false
var demo_input = Vector2.ZERO
var sprite: Sprite2D
var animation_texture: Texture2D
var back_idle_texture: Texture2D
var idle_texture: Texture2D
var use_latest = false
var use_model = false
var control_enabled = true
var custom_atlas = ""
var model_version = 1
var model_travel = 0.0
# 可选外部资源的原生播放次序；旧模型保持默认三/五姿势。
var animation_order_override: Array = []
# 80 像素/秒时，32 像素一周期、四拍均分 = 每秒约 10 次姿势切换。
# 仍按实际位移驱动，保持碰撞停步与走路速度，不用加速角色伪造流畅。
const MODEL_CYCLE_DISTANCE = 32.0
var body_shape: CollisionShape2D
var footprint_size = Vector2(20, 12)
var footprint_offset = Vector2.ZERO
var movement_bounds = Rect2(22,20,676,275)

# 地面碰撞与贴图分开：双人场景按下半身体量设置，旧视角实验沿用默认值。
func set_body_footprint(size: Vector2, offset = Vector2.ZERO):
	footprint_size = size
	footprint_offset = offset
	if body_shape:
		body_shape.shape.size = size
		body_shape.position = offset
	queue_redraw()

func select_model(version = 1):
	custom_atlas = ""
	animation_order_override = []
	back_idle_texture = null
	idle_texture = null
	use_model = true
	model_version = version
	speed = 80.0
	model_travel = 0.0
	select_latest(false)

func select_atlas(path: String, idle_path: String = ""):
	custom_atlas = path
	animation_order_override = []
	back_idle_texture = null
	idle_texture = load(idle_path) if not idle_path.is_empty() else null
	model_travel = 0.0
	for costume in ["everyday","vest","servant"]:
		if path.ends_with("walk_%s_v7.png" % costume):
			back_idle_texture = load("res://assets/characters/sibylla/idle_back_%s_v8.png" % costume)
	use_model = true
	speed = 80.0
	select_latest(false)

func select_latest(value: bool):
	use_latest = value
	var static_path = "res://assets/characters/aubrey/coarse_static.png" if "--coarse" in OS.get_cmdline_user_args() else "res://assets/characters/aubrey/latest_static.png"
	if "--projection" in OS.get_cmdline_user_args():
		static_path = "res://assets/characters/aubrey/projection_static.png"
	var walk_path = "res://assets/characters/aubrey/model_v%s.png" % model_version if use_model else "res://assets/characters/aubrey/walk_preview.png"
	if not custom_atlas.is_empty(): walk_path = custom_atlas
	sprite.texture = load(static_path if value else walk_path)
	if not value: animation_texture = sprite.texture
	frame = idle_frame()
	update_frame()

func pose_count() -> int:
	if use_model and not use_latest and animation_texture: return int(animation_texture.get_width()/64)
	return int(sprite.texture.get_width()/64) if sprite and sprite.texture else 3

func idle_frame() -> int:
	return 2 if pose_count() == 5 else 1

func cycle_distance() -> float:
	# 插入过渡姿势但保留同一迈步周期：五姿势用八拍，约20次切换/秒。
	return MODEL_CYCLE_DISTANCE

func _ready():
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape = CollisionShape2D.new()
	body_shape = shape
	var footprint = RectangleShape2D.new()
	footprint.size = footprint_size
	shape.shape = footprint
	shape.position = footprint_offset
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/characters/aubrey/walk_preview.png")
	animation_texture = sprite.texture
	sprite.centered = false
	sprite.region_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	set_projection(0.65, false)
	update_frame()

func set_projection(depth: float, lateral: bool):
	perspective = depth
	side_view = lateral
	if sprite:
		# Ground is projected; upright sprites must NOT be squashed with it.
		sprite.scale = Vector2(2.0, 2.0 / depth)
		sprite.position = Vector2(-FOOT.x * 2.0, -FOOT.y * 2.0 / depth)
	if side_view:
		facing = 2
		position.y = 420
	update_frame()

func _physics_process(delta):
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not control_enabled: direction = Vector2.ZERO
	if demo_input != Vector2.ZERO:
		direction = demo_input.normalized()
	if side_view:
		direction.y = 0
		position.y = 420
	var was_moving = moving
	moving = direction.length_squared() > 0.01
	if moving:
		if absf(direction.x) > absf(direction.y):
			facing = 2 if direction.x > 0 else 3
		else:
			facing = 0 if direction.y > 0 else 1
		elapsed += delta
		frame = WALK_ORDER[int(elapsed * 7.0) % WALK_ORDER.size()]
	else:
		frame = idle_frame()
		if was_moving:
			elapsed = 0.0
	velocity = direction * speed
	var previous_position = position
	move_and_slide()
	position.x = clampf(position.x, movement_bounds.position.x, movement_bounds.end.x)
	position.y = 420 if side_view else clampf(position.y, movement_bounds.position.y, movement_bounds.end.y)
	if use_model and not use_latest:
		# 根据碰撞和边界处理后的实际位移推进步态，顶墙时不原地踏步。
		var traveled = position.distance_to(previous_position)
		# 碰撞恢复可能在松键后推移极小距离，不应把它播放成继续走路。
		moving = direction.length_squared() > 0.01 and traveled > 0.001
		if moving:
			model_travel = fmod(model_travel + traveled, cycle_distance())
			var phase = model_travel / cycle_distance()
			var order = animation_order_override if not animation_order_override.is_empty() else (FIVE_POSE_ORDER if pose_count() == 5 else WALK_ORDER)
			frame = order[mini(int(phase*order.size()),order.size()-1)]
		else:
			frame = idle_frame()
			model_travel = 0.0
	update_frame()
	queue_redraw()

func update_frame():
	if sprite:
		if not use_latest and use_model:
			if idle_texture and not moving:
				sprite.texture = idle_texture
				sprite.region_rect = Rect2(Vector2(facing*64,0),SIZE)
				return
			if back_idle_texture and facing == 1 and not moving:
				sprite.texture = back_idle_texture
				sprite.region_rect = Rect2(Vector2.ZERO,SIZE)
				return
			sprite.texture = animation_texture
		sprite.region_rect = Rect2(Vector2.ZERO if use_latest else Vector2(frame * 64, facing * 96), SIZE)

func _draw():
	if show_feet:
		draw_rect(Rect2(footprint_offset - footprint_size / 2.0, footprint_size), Color(0.36, 0.95, 0.82, 0.6), false, 1)
		draw_line(Vector2(-16,0),Vector2(16,0),Color.CYAN,1)
		draw_line(Vector2(0,-10),Vector2(0,10),Color.CYAN,1)
