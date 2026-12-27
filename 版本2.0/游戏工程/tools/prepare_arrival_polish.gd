extends SceneTree

func pack(source: String,target: String,height: int,canvas_height: int,bottom: int):
	var image=Image.load_from_file(ProjectSettings.globalize_path("res://../美术源文件/场景精修_v1/"+source+".png"))
	if image==null: push_error("Missing "+source);quit(1);return
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c=image.get_pixel(x,y);c.a=1.0 if c.a>=0.5 else 0.0;image.set_pixel(x,y,c)
	var crop=image.get_used_rect();var pose=image.get_region(crop)
	var width=roundi(pose.get_width()*float(height)/pose.get_height())
	pose.resize(width,height,Image.INTERPOLATE_NEAREST)
	var frame=Image.create(64,canvas_height,false,Image.FORMAT_RGBA8);frame.fill(Color.TRANSPARENT)
	frame.blit_rect(pose,Rect2i(Vector2i.ZERO,pose.get_size()),Vector2i(32-width/2,bottom-height))
	var code=frame.save_png("res://assets/environment/arrival_polish_v1/"+target+".png")
	var preview=frame.duplicate();preview.resize(384,canvas_height*6,Image.INTERPOLATE_NEAREST)
	preview.save_png("res://artifacts/polish_"+target+"_native.png")
	print(source," crop=",crop," native=",pose.get_size()," result=",code)

func _initialize():
	pack("isabelle","isabelle_seated",62,96,93)
	pack("aubrey","aubrey_wool",104,128,124)
	pack("armour","heirlooms",84,96,93)
	quit()
