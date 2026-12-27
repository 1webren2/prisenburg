extends RefCounted

const ASHLAR = preload("res://assets/environment/great_hall/ashlar.png")
const FLOOR = preload("res://assets/environment/great_hall/flagstone.png")
const OAK = preload("res://assets/environment/great_hall/oak.png")
const RUNNER = preload("res://assets/environment/great_hall/runner.png")
const DAMASK = preload("res://assets/environment/great_hall/damask.png")
const SANDSTONE = preload("res://assets/environment/great_hall/sandstone.png")
static var light_mask: ImageTexture

# Crop each repeat at the edges of the surface. Doorways and steps use the
# same source textures as the floor, with their own surface orientation.
static func cover(canvas: CanvasItem, area: Rect2, texture: Texture2D, repeat: Vector2, tint := Color.WHITE):
	if not area.has_area():
		return
	var source_size := Vector2(texture.get_size())
	for row in range(ceili(area.size.y / repeat.y)):
		for col in range(ceili(area.size.x / repeat.x)):
			var position := area.position + Vector2(col, row) * repeat
			var clip := area.intersection(Rect2(position, repeat))
			canvas.draw_texture_rect_region(texture, clip, Rect2(Vector2.ZERO, clip.size / repeat * source_size), tint)

static func pool(canvas: CanvasItem, center: Vector2, radius: Vector2, tint: Color):
	if light_mask == null:
		var image := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
		for y in range(96):
			for x in range(96):
				var radius_fraction := Vector2(x - 47.5, y - 47.5).length() / 47.0
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.0, 1.0, radius_fraction)))
		light_mask = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect(light_mask, Rect2(center - radius, radius * 2.0), false, tint)

static func runner(canvas: CanvasItem, area: Rect2):
	pool(canvas, area.get_center() + Vector2(1, 5), area.size / 2 + Vector2(11, 15), Color(0.05, 0.028, 0.024, 0.54))
	canvas.draw_rect(area, Color("382024"))
	cover(canvas, area.grow(-4), RUNNER, Vector2(136, 228), Color("e8d3c8"))
	for inset in [2.0, 5.5, 11.0]:
		canvas.draw_rect(area.grow(-inset), Color("8c6952") if inset == 5.5 else Color("57312d"), false, 1.5)
	for y in [area.position.y, area.end.y]:
		for x in range(int(area.position.x) + 4, int(area.end.x) - 4, 5):
			canvas.draw_line(Vector2(x, y - 2), Vector2(x, y + 3), Color("795b43"), 1.0)
