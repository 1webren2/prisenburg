extends RefCounted
# Local ground contacts, not the upright sprite rectangle or its shadow.
# Moving, scaling or hiding a prop updates the same footprint used to walk.
const SideChair=preload("res://scripts/play/writing_chair.gd")
static func bind(stage,node,id,rect):
	var records=stage.get_meta("furniture",[])
	records.append({"node":node,"id":id,"rect":rect});stage.set_meta("furniture",records)
static func table(stage,node,id):
	node.width=float(node.width)
	# The inherited StaticBody default was 72 units deep while its drawn table
	# is 56. Keep the editor/physics shape and the actual walking test aligned.
	node.body_depth=node.TABLE_GROUND_DEPTH
	if is_instance_valid(node.collider):
		node.collider.shape.size=Vector2(node.width,node.TABLE_GROUND_DEPTH)
		node.collider.position=Vector2(0,-node.TABLE_GROUND_DEPTH/2)
	bind(stage,node,id,Rect2(-node.width/2,-node.TABLE_GROUND_DEPTH,node.width,node.TABLE_GROUND_DEPTH))
static func sprite_base(stage,node,id):
	var r=node.region_rect
	bind(stage,node,id,Rect2(0,r.size.y-8,r.size.x,8))
static func install(stage,region):
	stage.set_meta("furniture",[])
	if region in ["bedroom","child_room"]:
		bind(stage,stage.bed,"bed",Rect2(-50,-stage.Prop.BED_DEPTH,100,stage.Prop.BED_DEPTH))
		bind(stage,stage.fixtures.bed_head,"headboard",Rect2(-50,-4,100,4))
		for id in ["cabinet","bookshelf"]:sprite_base(stage,stage.fixtures[id],id)
		table(stage,stage.desk,"desk")
		# The desk is approached from the front; the side chair faces the desk
		# and leaves the authored clothes-delivery and bed routes unobstructed.
		var old_chair=stage.fixtures.chair;old_chair.hide()
		var chair=SideChair.new();chair.position=stage.desk.position+Vector2(0,50);stage.add_child(chair);stage.fixtures.chair=chair
		bind(stage,chair,"chair",chair.GROUND)
		for item in stage.get_children():
			if item.get_script()==load("res://scripts/opening_room_details.gd") and item.kind=="washstand":
				bind(stage,item,"washstand",Rect2(-26,-20,52,20))
			if item.get_script()==stage.Decor and item.kind=="chest":bind(stage,item,"chest",Rect2(-24,-24,48,24))
		if region=="child_room":
			table(stage,stage.vanity,"vanity")
			for x in [328,488]:bind(stage,stage.curtains,"canopy_"+str(x),Rect2(x,805,5,10))
	elif region=="study_return":
		table(stage,stage.desk,"desk")
		var shelf=0
		for item in stage.furniture.get_children():
			if item is Sprite2D:
				sprite_base(stage,item,"case_"+str(shelf));shelf+=1
			elif item.get_script()==stage.Decor:
				if item.kind=="sideboard":bind(stage,item,"sideboard",Rect2(-24,-24,48,24))
				if item.kind=="bench":bind(stage,item,"bench",Rect2(-44,-20,88,20))
		for item in stage.get_children():
			if item.get_script()==stage.Decor and item.kind=="chair":bind(stage,item,"chair",Rect2(-21,-28,42,28))
	elif region=="classroom":
		table(stage,stage.desk,"desk");table(stage,stage.teacher_desk,"lectern");sprite_base(stage,stage.shelf,"bookshelf")
		bind(stage,stage.lesson_chair,"pupil_chair",stage.lesson_chair.GROUND)
	elif region in ["lunch_hall","laundry_room"]:
		stage.register_furniture(load("res://scripts/play/furniture_layout.gd"))
	elif region=="lunch_garden":
		for tree in stage.trees:bind(stage,tree,"tree_trunk",Rect2(-10,-10,20,14))
	else:
		for i in range(stage.plants.size()):bind(stage,stage.plants[i],"plant_"+str(i),Rect2(-19,-16,38,16))
	# Retained for scene inspection; movement always reads the live bindings.
	if "footprints" in stage:stage.footprints=rects(stage)
static func entries(stage):
	var result=[]
	for record in stage.get_meta("furniture",[]):
		var node=record.node
		if not is_instance_valid(node) or not node.is_visible_in_tree():continue
		var local=record.rect
		var a=stage.to_local(node.to_global(local.position));var b=stage.to_local(node.to_global(local.end))
		result.append({"id":record.id,"node":node,"rect":Rect2(a,b-a).abs()})
	return result
static func rects(stage):
	var result=[]
	for record in entries(stage):result.append(record.rect)
	return result
static func overlaps(rect,point,half):
	# Expanding an AABB by both radii makes its corners unnecessarily solid.
	# Test the actual foot ellipse against the nearest point on the furniture.
	var nearest=point.clamp(rect.position,rect.end)
	return ((point-nearest)/half).length_squared()<1.0
