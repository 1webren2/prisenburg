extends Sprite2D
const D=preload("res://scripts/world_projection.gd").DEPTH
var data: Dictionary
var pose_name=""

func _ready():
	data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/study_actions_v1/poses.json"))
	texture=load(data.sheet);centered=false;region_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;hide()

func select_pose(key: String):
	if key!=pose_name:
		pose_name=key
		var spec=data.poses[key]
		region_rect=Rect2(spec.region[0],spec.region[1],spec.region[2],spec.region[3])
		var factor=float(spec.height)/region_rect.size.y
		scale=Vector2(factor,factor/D)
		position=-Vector2(spec.foot[0],spec.foot[1])*scale
	show()
