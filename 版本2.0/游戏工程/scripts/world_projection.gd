extends RefCounted

# Shared ground foreshortening. Upright art compensates once by 1/DEPTH.
const DEPTH=0.50
const PREVIOUS_DEPTH=0.65
const OPENING_PIVOT=575.0

static func configure_opening(world: Node2D):
	world.scale=Vector2(1,DEPTH)
	world.position.y=OPENING_PIVOT*(PREVIOUS_DEPTH-DEPTH)
	world.y_sort_enabled=true
