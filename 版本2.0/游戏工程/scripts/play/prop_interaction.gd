extends RefCounted
# Click silhouettes and reachable ground share the live prop transform.
var game
var pending=""
var route=[]
func cancel():pending="";route=[]
func rect_for(node,local):
	var a=game.stage.to_local(node.to_global(local.position))
	var b=game.stage.to_local(node.to_global(local.end))
	return Rect2(a,b-a).abs()
func contacts():
	var result={}
	for entry in game.Furniture.entries(game.stage):
		var id={"desk":"return" if game.region=="study_return" else ("lesson" if game.region=="classroom" else "desk"),"bed":"bed","cabinet":"cabinet","washstand":"water"}.get(entry.id,"")
		if id!="":result[id]=entry.rect
	return result
func distance_to(key,point):
	var shapes=contacts()
	if not shapes.has(key):return INF
	var r=shapes[key]
	return ((point-point.clamp(r.position,r.end))*game.world.scale.abs()).length()
func reachable(key):return distance_to(key,game.stage.sibylla.position)<=64
func route_to(goal):
	var s=game.stage
	var planner=preload("res://scripts/play/path_follower.gd").new()
	var bounds=s.FLOOR if game.region in ["bedroom","child_room"] else (Rect2(280,460,620,800) if game.region=="study_return" else s.bounds)
	planner.bind_to(s.sibylla,s.sibylla,bounds,game.blocked,game.move_actor)
	var points=planner.path_to(s.sibylla.position,goal)
	if not points.is_empty() and not game.blocked(goal,s.sibylla):points.append(goal)
	return points
func clear_segment(person, start: Vector2, goal: Vector2) -> bool:
	var steps=maxi(1,ceili(start.distance_to(goal)/3.0))
	for i in range(1,steps+1):
		if game.blocked(start.lerp(goal,float(i)/steps),person):return false
	return true
func routed_path(goal: Vector2) -> Array:
	var person=game.stage.sibylla
	if clear_segment(person,person.position,goal):return [goal]
	var points=route_to(goal)
	if points.is_empty() or points.back()!=goal:return []
	var start: Vector2=person.position
	for point in points:
		if not clear_segment(person,start,point):return []
		start=point
	return points
func door_hit(point: Vector2, door) -> bool:
	return Geometry2D.is_point_in_polygon(door.to_local(game.stage.to_global(point)),door.opening())
func hit(point):
	var s=game.stage
	if game.region in ["bedroom","child_room","study_return"] and door_hit(point,s.door):return "door"
	if game.region.begins_with("corridor"):
		for x in s.doors:
			if door_hit(point,s.doors[x]):return {300:"classroom",560:"isabelle",800:"study",820:"home"}[x]
	if game.region=="classroom" and game.phase=="morning_done" and door_hit(point,s.doors[820]):return "exit_class"
	if game.region=="lunch_hall" and game.phase=="lunch_outside" and door_hit(point,s.garden_gate):return "lunch_gate"
	if game.region=="lunch_garden" and game.phase=="lunch_return" and door_hit(point,s.gate):return "lunch_gate"
	if game.region=="lunch_hall" and game.targets().has("lunch_food"):
		var local=s.tray.to_local(s.to_global(point))
		if Rect2(-32,-23,64,46).has_point(local):return "lunch_food"
	if game.region=="bedroom" and s.has_method("book_available") and s.book_available():
		if rect_for(s.journal_prop,Rect2(-19,-20/s.D,38,25/s.D)).has_point(point):return "desk"
	for entry in game.Furniture.entries(s):
		var id={"desk":"return" if game.region=="study_return" else ("lesson" if game.region=="classroom" else "desk"),"bed":"bed","cabinet":"cabinet","washstand":"water"}.get(entry.id,"")
		if game.region=="classroom":
			if game.phase not in ["class_start","class_continue","class_pack"]:id=""
		if id=="":continue
		var r=entry.rect
		if entry.id in ["desk","lectern"]:r=rect_for(entry.node,Rect2(-entry.node.width/2,-entry.node.height/s.D,entry.node.width,entry.node.height/s.D))
		elif entry.id=="bed":r=rect_for(entry.node,Rect2(-50,-entry.node.BED_DEPTH-28/s.D,100,entry.node.BED_DEPTH+28/s.D))
		elif entry.node is Sprite2D:r=rect_for(entry.node,Rect2(Vector2.ZERO,entry.node.region_rect.size))
		if r.grow(5).has_point(point):return id
	for key in game.targets():
		if ((point-game.targets()[key])*game.world.scale.abs()).length()<25:return key
	return ""
func request(key):
	cancel()
	if contacts().has(key):
		if reachable(key):game.interact(key);return
		var s=game.stage;var grid=AStarGrid2D.new()
		var bounds=s.FLOOR if game.region in ["bedroom","child_room"] else (Rect2(280,460,620,800) if game.region=="study_return" else s.bounds)
		grid.region=Rect2i(0,0,ceili(bounds.size.x/12),ceili(bounds.size.y/12));grid.cell_size=Vector2(12,12);grid.offset=bounds.position+Vector2(6,6);grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;grid.update()
		var candidates=[]
		for y in range(grid.region.size.y):
			for x in range(grid.region.size.x):
				var cell=Vector2i(x,y);var p=grid.get_point_position(cell);var solid=game.blocked(p,s.sibylla)
				grid.set_point_solid(cell,solid)
				if not solid and distance_to(key,p)<=42:candidates.append(cell)
		var start=Vector2i((s.sibylla.position-grid.offset)/12).clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE);grid.set_point_solid(start,false)
		candidates.sort_custom(func(a,b):return grid.get_point_position(a).distance_squared_to(s.sibylla.position)<grid.get_point_position(b).distance_squared_to(s.sibylla.position))
		for goal in candidates:
			var path=grid.get_point_path(start,goal)
			if path.is_empty():continue
			route=Array(path);pending=key;game.held.clear();return
		game.toast("通道被挡住了，请靠近家具再试。");return
	game.interact(key)
func advance(delta):
	if pending=="":return false
	if reachable(pending):
		var key=pending;cancel();game.interact(key);return true
	while not route.is_empty() and ((route[0]-game.stage.sibylla.position)*game.world.scale.abs()).length()<3:route.pop_front()
	if route.is_empty():cancel();game.toast("请再靠近一点。");return true
	var offset=route[0]-game.stage.sibylla.position
	var d=Vector2(signf(offset.x),0) if absf(offset.x)>2 else Vector2(0,signf(offset.y))
	var old=game.stage.sibylla.position
	game.move_actor(game.stage.sibylla,d,minf(delta,absf((offset*game.movement_axes()).dot(d))/105),true)
	if game.stage.sibylla.position==old:cancel();game.toast("前方有人或家具挡住了通道。")
	return true
