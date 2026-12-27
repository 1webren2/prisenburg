extends "res://scripts/arrival_corridor_ornament.gd"
var watered=false
func _draw():
	super._draw()
	# Moisture marks the soil, not the leaves or an invisible global flag.
	Gallery.box(self,-18,-29/D,36,2/D,"354637" if watered else "806b4b")
