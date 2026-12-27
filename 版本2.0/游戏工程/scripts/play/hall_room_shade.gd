extends Node2D

const SHADER=preload("res://scripts/play/hall_room_shade.gdshader")
static var View := preload("res://scripts/great_hall_view.gd").new()
const STONE=preload("res://scripts/great_hall_material.gd").ASHLAR
const FEATHER=Vector2(17,34)
var footprint: Rect2
var doorway: Vector2
var faces_east=false

func _ready():
	var shade=ShaderMaterial.new()
	shade.shader=SHADER
	shade.set_shader_parameter("room_min",footprint.position)
	shade.set_shader_parameter("room_max",footprint.end)
	shade.set_shader_parameter("doorway",doorway)
	shade.set_shader_parameter("faces_east",faces_east)
	shade.set_shader_parameter("projection_depth",View.GROUND.y.length())
	shade.set_shader_parameter("stone",STONE)
	material=shade
	z_index=12

func _draw():
	var rise=154.0 if faces_east else 104.0
	var roof:=footprint.grow_individual(FEATHER.x,FEATHER.y,0,0)
	roof.size.y+=FEATHER.y
	var lift:=View.at_height(Vector2.ZERO,rise)
	draw_colored_polygon(PackedVector2Array([
		roof.position+lift,Vector2(roof.end.x,roof.position.y)+lift,
		roof.end,Vector2(roof.position.x,roof.end.y)
	]),Color.WHITE)

func fade_to(closed: bool,delta: float):
	var target=1.0 if closed else 0.0
	var rate=7.5 if closed else 4.8
	modulate.a=move_toward(modulate.a,target,delta*rate) if delta>0 else target
	visible=modulate.a>0.0
