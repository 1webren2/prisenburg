extends SceneTree

# Keep the original animation, importing only the locally edited boot band.
const BASE = "res://assets/characters/sibylla/walk_vertical_v14.png"
const EDIT = "res://../美术源文件/西比拉/sibylla_双脚局部_v17.png"
const OUT = "res://assets/characters/sibylla/walk_vertical_v17"

func _initialize():
	var source = Image.load_from_file(ProjectSettings.globalize_path(BASE))
	var edit = Image.load_from_file(ProjectSettings.globalize_path(EDIT))
	if source == null or edit == null:
		quit(1)
		return
	edit.resize(384,192,Image.INTERPOLATE_NEAREST)
	var result = source.duplicate()
	for row in range(2):
		for col in range(6):
			# Preserve the original hem above the boots. The patch starts
			# behind it, so ankles stay attached instead of being sliced off.
			for y in range(84,96):
				for x in range(18,46):
					var p = Vector2i(col*64+x,row*96+y)
					var c = edit.get_pixelv(p)
					if y >= 86:
						result.set_pixelv(p,Color.TRANSPARENT)
					if c.a >= 0.8:
						c.a=1.0
						result.set_pixelv(p,c)
			# Original hem always draws over the ankle patch, never vice versa.
			result.blit_rect(source,Rect2i(col*64,row*96,64,86),Vector2i(col*64,row*96))
	result.save_png(OUT+".png")
	var meta=FileAccess.open(OUT+".json",FileAccess.WRITE)
	meta.store_string(JSON.stringify({"base":"walk_vertical_v14.png","base_sha256":FileAccess.get_sha256(ProjectSettings.globalize_path(BASE)),"edit_sha256":FileAccess.get_sha256(ProjectSettings.globalize_path(EDIT)),"edit_region":[18,86,28,10],"unchanged_rows":[0,85],"cell_size":[64,96],"columns":6,"rows":["front","back"],"body_scale":1,"scope":"both boots visible, original body/hem/arm motion preserved"},"\t"))
	var review=result.duplicate()
	review.resize(1536,768,Image.INTERPOLATE_NEAREST)
	review.save_png("res://artifacts/two_feet_atlas_v17.png")
	print("Original body retained; two-foot band imported")
	quit()
