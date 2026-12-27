extends Node2D
const GROUND=preload("res://assets/environment/structure_sample_v8/limestone_ground_v9.png")
var ground_material: ShaderMaterial

func _ready():
	z_index=-10;texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ground_material=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="shader_type canvas_item; uniform bool gray=false; void fragment(){vec4 c=texture(TEXTURE,UV); c.rgb=mix(vec3(0.45,0.45,0.40),c.rgb,0.65)*vec3(0.95,0.97,0.94); if(gray){float v=dot(c.rgb,vec3(0.2126,0.7152,0.0722));c.rgb=vec3(v);} COLOR=c;}"
	ground_material.shader=shader
	# Include offscreen rows so both depth settings cover the whole viewport.
	for row in range(-1,5):
		for col in range(4):
			var tile=Sprite2D.new();tile.texture=GROUND;tile.centered=false
			tile.position=Vector2(col*320,row*208)
			tile.scale=Vector2(320,208)/GROUND.get_size()
			tile.flip_h=col%2==1;tile.flip_v=row%2==1
			tile.modulate=Color("a8aba2");tile.material=ground_material;add_child(tile)
	set_projection(0.65,0)

func set_projection(depth: float,offset: float):
	var index=0
	for row in range(-1,5):
		for col in range(4):
			var tile=get_child(index) as Sprite2D
			tile.position=Vector2(col*320,row*320*depth+offset)
			tile.scale=Vector2(320,320*depth)/GROUND.get_size()
			index+=1

func set_gray(value: bool): ground_material.set_shader_parameter("gray",value)
