extends "res://tools/prepare_child_standing.gd"

func _initialize():
	asset_version = 3
	for spec in [["haier","海尔",66],["isabelle","伊莎贝尔",58]]:
		if not make_standing(spec):
			quit(1)
			return
	quit(0)
