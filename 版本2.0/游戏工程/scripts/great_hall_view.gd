extends RefCounted

# Front-facing hall by default. Sort and collision points live on the original plan,
# while elevation projects straight up on the screen.
const DEPTH = preload("res://scripts/world_projection.gd").DEPTH
var GROUND: Transform2D
const LEVEL = Transform2D(Vector2.RIGHT, Vector2(0, DEPTH), Vector2.ZERO)
var inverse: Transform2D

func _init(ground := Transform2D(Vector2.RIGHT, Vector2(0, 0.74), Vector2.ZERO)):
	GROUND = ground
	inverse = ground.affine_inverse()

func configure(stage: Node2D):
	stage.set_meta("ground_view", self)
	var parent := stage.get_parent() as Node2D
	var pivot := Vector2(640, 745)
	var anchor := parent.to_global(pivot)
	var view := GROUND
	view.origin = anchor - GROUND * pivot
	stage.transform = parent.global_transform.affine_inverse() * view

func at_height(point: Vector2, height: float) -> Vector2:
	return point + inverse * Vector2(0, -height)

func upright(node: Node2D, x_scale := 1.0, y_scale := 1.0):
	var transform := inverse * Transform2D(Vector2(x_scale, 0), Vector2(0, y_scale * DEPTH), Vector2.ZERO)
	transform.origin = inverse * (LEVEL * node.position)
	node.transform = transform

func stand_at_foot(node: Node2D, across_wall := false):
	var anchor := node.position
	upright(node)
	if across_wall:
		node.transform = inverse * Transform2D(GROUND.x, LEVEL.y, GROUND * anchor)
	else:
		node.position = anchor

func face(canvas: CanvasItem, points: PackedVector2Array, texture: Texture2D, tint: Color, uv := PackedVector2Array([Vector2(0.01, 0.01), Vector2(0.99, 0.01), Vector2(0.99, 0.99), Vector2(0.01, 0.99)])):
	if points.size()==4 and is_zero_approx((points[1]-points[0]).cross(points[3]-points[0])):return
	canvas.draw_polygon(points, PackedColorArray([tint]), uv, texture)

func block(canvas: CanvasItem, area: Rect2, bottom: float, top: float, texture: Texture2D, tint: Color, tile := Vector2(80, 80)):
	if not area.has_area():
		return
	var front_left := Vector2(area.position.x, area.end.y)
	var back_right := Vector2(area.end.x, area.position.y)
	var front_right := area.end
	var lift := at_height(Vector2.ZERO, top)
	var drop := at_height(Vector2.ZERO, bottom)
	face(canvas, PackedVector2Array([back_right + lift, front_right + lift, front_right + drop, back_right + drop]), texture, tint.darkened(0.35))
	face(canvas, PackedVector2Array([front_left + lift, front_right + lift, front_right + drop, front_left + drop]), texture, tint.darkened(0.18))
	preload("res://scripts/great_hall_material.gd").cover(canvas, Rect2(area.position + lift, area.size), texture, tile, tint)

