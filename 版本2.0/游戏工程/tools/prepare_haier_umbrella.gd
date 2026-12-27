extends SceneTree

# Normalize the generated holding pose onto the existing 64x96 child frame.
# Only crop/nearest-neighbour downsample; approved standing/walk sheets stay intact.
func _initialize():
	var source=ProjectSettings.globalize_path("res://../美术源文件/海尔/海尔_持伞站立_v1.png")
	var image=Image.load_from_file(source)
	if image==null or image.is_empty():
		push_error("Missing Haier holding-pose source");quit(1);return
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color=image.get_pixel(x,y)
			color.a=1.0 if color.a>=0.5 else 0.0
			image.set_pixel(x,y,color)
	var crop=image.get_used_rect()
	var pose=image.get_region(crop)
	var height=66
	var width=roundi(pose.get_width()*float(height)/pose.get_height())
	pose.resize(width,height,Image.INTERPOLATE_NEAREST)
	var frame=Image.create(64,96,false,Image.FORMAT_RGBA8)
	frame.fill(Color.TRANSPARENT)
	frame.blit_rect(pose,Rect2i(Vector2i.ZERO,pose.get_size()),Vector2i(32-width/2,93-height))
	var result=frame.save_png("res://assets/characters/haier/holding_umbrella_v1.png")
	var preview=frame.duplicate()
	preview.resize(384,576,Image.INTERPOLATE_NEAREST)
	preview.save_png("res://artifacts/haier_holding_native_preview.png")
	print("HAIER HOLD IMPORT: source=",crop," native=",pose.get_size()," result=",result)
	quit(0 if result==OK else 1)
