extends RefCounted
var leader
var follower
var collision: Callable
var walk: Callable
var bounds: Rect2
var projection=Vector2(1,0.5)
var trail=[]
var route=[]
var clock=0.0
var gap=45.0
var yield_clock=0.0
func bind_to(a,b,rect,blocked,move):
	leader=a;follower=b;bounds=rect;collision=blocked;walk=move;trail=[a.position];route=[];clock=0
func metric(v):return (v*projection).length()
func yield_for(direction,delta):
	if direction==Vector2.ZERO or not is_instance_valid(leader) or not is_instance_valid(follower):return
	var next=leader.position+direction/projection*14
	var radii=(leader.footprint_size+follower.footprint_size)/2
	if ((next-follower.position)/radii).length_squared()>=1:return
	var side=Vector2(-direction.y,direction.x)
	for d in [side,-side,direction]:
		if not collision.call(follower.position+d/projection*minf(delta,0.1)*105,follower):
			walk.call(follower,d,delta,false);yield_clock=0.5;route=[];return
func path_to(start,goal):
	var grid=AStarGrid2D.new();grid.region=Rect2i(0,0,ceili(bounds.size.x/16),ceili(bounds.size.y/16));grid.cell_size=Vector2(16,16);grid.offset=bounds.position+Vector2(8,8);grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;grid.update()
	for y in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			grid.set_point_solid(Vector2i(x,y),collision.call(grid.get_point_position(Vector2i(x,y)),follower))
	var a=Vector2i((start-grid.offset)/16);var b=Vector2i((goal-grid.offset)/16)
	a=a.clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE);b=b.clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE)
	# An actor can legally stand near an edge while the centre of its grid
	# cell lies inside furniture. Never route toward that blocked centre.
	if grid.is_point_solid(a):
		var nearest=INF;var free_start=a
		for y in range(maxi(0,a.y-3),mini(grid.region.size.y,a.y+4)):
			for x in range(maxi(0,a.x-3),mini(grid.region.size.x,a.x+4)):
				var cell=Vector2i(x,y);var distance=metric(grid.get_point_position(cell)-start)
				if not grid.is_point_solid(cell) and distance<nearest:nearest=distance;free_start=cell
		a=free_start
	if grid.is_point_solid(b):
		var best=INF;var candidate=b
		for y in range(maxi(0,b.y-4),mini(grid.region.size.y,b.y+5)):
			for x in range(maxi(0,b.x-4),mini(grid.region.size.x,b.x+5)):
				var p=Vector2i(x,y);var d=metric(grid.get_point_position(p)-goal)
				if not grid.is_point_solid(p) and d<best:best=d;candidate=p
		b=candidate
	var result=[]
	for p in grid.get_point_path(a,b):result.append(p)
	return result
func advance(delta):
	if not is_instance_valid(leader) or not is_instance_valid(follower) or not follower.visible:return
	yield_clock=maxf(0,yield_clock-delta)
	if yield_clock>0:return
	if trail.is_empty() or metric(leader.position-trail.back())>=9:trail.append(leader.position)
	while trail.size()>240:trail.pop_front()
	if metric(leader.position-follower.position)<=gap:
		route=[];walk.call(follower,Vector2.ZERO,delta,false);return
	var goal=trail[0];var length=0.0
	for i in range(trail.size()-1,0,-1):
		length+=metric(trail[i]-trail[i-1]);goal=trail[i-1]
		if length>=gap:break
	if length<gap:
		var d=(follower.position-leader.position)*projection
		goal=leader.position+(d.normalized()*gap)/projection
	clock-=delta
	if clock<=0:route=path_to(follower.position,goal);clock=0.35
	while not route.is_empty() and metric(route[0]-follower.position)<4:route.pop_front()
	if route.is_empty():walk.call(follower,Vector2.ZERO,delta,false);return
	var offset=route[0]-follower.position
	var direction=Vector2(signf(offset.x),0) if absf(offset.x)>3 else Vector2(0,signf(offset.y))
	walk.call(follower,direction,minf(delta,absf((offset*projection).dot(direction))/105.0),false)
