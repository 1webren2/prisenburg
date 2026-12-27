extends Node2D
const Building=preload("res://scripts/castle_building.gd")
const ATLAS=preload("res://assets/environment/castle_v1/architecture.png")
var parts=[]
const VIEW_ATLAS=preload("res://assets/environment/castle_v1/architecture_view_v2.png")
var legacy_view=false
func _ready():
	y_sort_enabled=true
	set_legacy_view(false)

func set_legacy_view(value: bool):
	legacy_view=value
	for item in parts:
		remove_child(item);item.queue_free()
	parts.clear()
	# Each upright module keeps its aspect ratio and its own feet anchor.
	for x in [-175,175]:
		var tower=Building.new();tower.texture=ATLAS if legacy_view else VIEW_ATLAS
		tower.region=Rect2(1165,523,235,474) if legacy_view else Rect2(152,22,421,678)
		tower.span=144 if legacy_view else 190;tower.footprint=Vector2.ZERO;tower.position=Vector2(x,0)
		add_child(tower);parts.append(tower)
	var arch=Building.new()
	arch.texture=preload("res://assets/environment/structure_sample_v8/structure_sheet.png")
	arch.region=Rect2(1064,536,424,453);arch.span=230 if legacy_view else 260;arch.footprint=Vector2.ZERO
	add_child(arch);parts.append(arch)

func _draw():
	# A continuous parapet bridges the opening ABOVE the arch, while the
	# passage below stays clear. Same curtain registration in both shots.
	var depth=preload("res://scripts/world_projection.gd").DEPTH
	draw_texture_rect_region(ATLAS,Rect2(-80,-220-202/depth,160,88/depth),Rect2(560,660,160,88))
