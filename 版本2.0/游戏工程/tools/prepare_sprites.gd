extends SceneTree

# Technical extraction only. The generated source remains byte-for-byte intact.
# Source frames are NOT on a regular grid: use reviewed rectangles, not hframes=3.
const FRAME_SIZE = Vector2i(64, 96)
const FOOT = Vector2i(32, 92)
const SCALE = 0.24
const REGIONS = [
	[Rect2i(183, 23, 171, 333), Rect2i(466, 22, 162, 334), Rect2i(744, 22, 171, 334)],
	[Rect2i(173, 364, 181, 342), Rect2i(466, 363, 170, 343), Rect2i(749, 364, 183, 342)],
	[Rect2i(152, 708, 193, 334), Rect2i(471, 708, 140, 336), Rect2i(739, 708, 202, 334)],
	[Rect2i(167, 1048, 204, 340), Rect2i(480, 1049, 142, 340), Rect2i(755, 1048, 205, 341)]
]
const ANCHORS = [[268.0, 548.0, 830.5], [260.5, 544.5, 835.0], [261.0, 551.0, 856.0], [256.0, 547.5, 844.0]]

func _initialize():
	var project = ProjectSettings.globalize_path("res://")
	var source_path = project.path_join("../美术源文件/奥布里/奥布里_四方向行走_试稿_v1.png").simplify_path()
	var source = Image.load_from_file(source_path)
	if source == null or source.get_size() != Vector2i(1086, 1448):
		push_error("Unexpected source sheet; do not silently change extraction coordinates.")
		quit(1)
		return
	var atlas = Image.create_empty(192, 384, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var records = []
	for row in range(4):
		for col in range(3):
			var rect = REGIONS[row][col]
			var frame = source.get_region(rect)
			# Remove generated semitransparent fringe from the DERIVED asset only.
			for y in range(frame.get_height()):
				for x in range(frame.get_width()):
					var color = frame.get_pixel(x, y)
					color.a = 1.0 if color.a >= 0.70 else 0.0
					if color.a == 0.0:
						color = Color.TRANSPARENT
					frame.set_pixel(x, y, color)
			var scaled = Vector2i(roundi(rect.size.x * SCALE), roundi(rect.size.y * SCALE))
			frame.resize(scaled.x, scaled.y, Image.INTERPOLATE_NEAREST)
			var offset = Vector2i(FOOT.x - roundi((ANCHORS[row][col] - rect.position.x) * SCALE), FOOT.y - scaled.y)
			if offset.x < 0 or offset.x + scaled.x > 64 or offset.y < 0:
				push_error("Frame would clip: %s,%s" % [row, col])
				quit(1)
				return
			atlas.blit_rect(frame, Rect2i(Vector2i.ZERO, scaled), Vector2i(col * 64, row * 96) + offset)
			records.append({"row":row, "column":col, "source_rect":[rect.position.x, rect.position.y, rect.size.x, rect.size.y], "destination_offset":[offset.x, offset.y]})
	DirAccess.make_dir_recursive_absolute(project.path_join("assets/characters/aubrey"))
	var error = atlas.save_png("res://assets/characters/aubrey/walk_preview.png")
	if error != OK:
		push_error("Cannot save atlas: " + str(error))
		quit(1)
		return
	var manifest = {"status":"viewpoint_test_only_not_final_pixel_art", "source_sha256":FileAccess.get_sha256(source_path), "frame_size":[64,96], "foot_anchor":[32,92], "rows":["front","back","right","left"], "columns":["step_a","passing","step_b"], "scale":SCALE, "alpha_threshold":0.70, "frames":records}
	var output = FileAccess.open("res://assets/characters/aubrey/manifest.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(manifest, "\t") + "\n")
	print("Prepared 12 preview frames: 192x384, binary alpha; source preserved.")
	quit(0)
