extends SceneTree
var count = 0
var failed = 0
func _initialize(): run.call_deferred()
func check(ok,text):
	count+=1
	if not ok: failed+=1
	print("PASS: " if ok else "FAIL: ",text)
func visible_equal(a: Image,b: Image) -> bool:
	# Import's fix_alpha_border changes RGB in fully transparent pixels.
	# Compare alpha and all visible colors, not that invisible padding.
	for y in range(a.get_height()):
		for x in range(a.get_width()):
			var ca=a.get_pixel(x,y)
			var cb=b.get_pixel(x,y)
			if ca.a!=cb.a or ((ca.a>0 or cb.a>0) and ca!=cb): return false
	return true
func feet_connected(image: Image) -> bool:
	var queue: Array[Vector2i]=[]
	var seen={}
	for y in range(83):
		for x in range(64):
			if image.get_pixel(x,y).a>0.5:
				var point=Vector2i(x,y)
				seen[point]=true
				queue.append(point)
	var index=0
	while index<queue.size():
		var point=queue[index]
		index+=1
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next=point+step
			if next.x<0 or next.x>=64 or next.y<0 or next.y>=96 or seen.has(next): continue
			if image.get_pixelv(next).a>0.5:
				seen[next]=true
				queue.append(next)
	for y in range(86,96):
		for x in range(64):
			if image.get_pixel(x,y).a>0.5 and not seen.has(Vector2i(x,y)): return false
	return true
func boot_bounds(image: Image,left: bool) -> Rect2i:
	# Measure the visible lobes below the original hem, not source metadata.
	var points=[]
	for y in range(86,96):
		for x in range(18 if left else 33,32 if left else 46):
			if image.get_pixel(x,y).a>0.5: points.append(Vector2i(x,y))
	if points.size()<10: return Rect2i()
	var rect=Rect2i(points[0],Vector2i.ONE)
	for point in points: rect=rect.expand(point)
	return rect
func run():
	var room = load("res://scenes/arrival_route.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	var p = room.player
	var original_atlas:Image=load("res://assets/characters/sibylla/walk_vertical_v14.png").get_image()
	var old_atlas:Image=load("res://assets/characters/sibylla/walk_vertical_v16.png").get_image()
	var old_missing=0
	for row in range(2):
		for col in range(6):
			var old_frame=old_atlas.get_region(Rect2i(col*64,row*96,64,96))
			if not boot_bounds(old_frame,true).has_area() or not boot_bounds(old_frame,false).has_area(): old_missing+=1
	check(old_missing>0,"two-foot regression check detects disappearing supporting boot in previous atlas")
	p.set_physics_process(false)
	for first in [KEY_W,KEY_A,KEY_S,KEY_D]:
		for second in [KEY_W,KEY_A,KEY_S,KEY_D]:
			if first==second: continue
			for code in [first,second]:
				var e=InputEventKey.new(); e.physical_keycode=code; e.pressed=true
				p._input(e)
			check(p.movement_input()==p.DIRECTION_KEYS[second],"last key wins "+str(first)+" then "+str(second))
			var repeat=InputEventKey.new(); repeat.physical_keycode=first; repeat.pressed=true; repeat.echo=true
			p._input(repeat)
			check(p.movement_input()==p.DIRECTION_KEYS[second],"auto-repeat cannot steal priority")
			var release=InputEventKey.new(); release.physical_keycode=second
			p._input(release)
			check(p.movement_input()==p.DIRECTION_KEYS[first],"releasing latest resumes held direction")
			release=InputEventKey.new(); release.physical_keycode=first
			p._input(release)
			check(p.movement_input()==Vector2.ZERO,"all released stops")
	var arrow=InputEventKey.new(); arrow.physical_keycode=KEY_UP; arrow.pressed=true
	p._input(arrow)
	check(p.movement_input()==Vector2.UP,"arrow key supports same priority rules")
	p._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(p.movement_input()==Vector2.ZERO,"focus loss clears held directions")
	# Route actual engine key events through SceneTree's input dispatcher.
	for code in [KEY_W,KEY_A]:
		var e=InputEventKey.new(); e.physical_keycode=code; e.pressed=true
		Input.parse_input_event(e)
		await process_frame
	p.position=Vector2(896,1500)
	var key_start=p.position
	p._physics_process(1.0/60)
	check(p.position.x<key_start.x and is_equal_approx(p.position.y,key_start.y) and p.facing==3,"real W then A moves only left, not diagonally")
	var key_release=InputEventKey.new(); key_release.physical_keycode=KEY_A
	Input.parse_input_event(key_release)
	await process_frame
	key_start=p.position
	p._physics_process(1.0/60)
	check(p.position.y<key_start.y and is_equal_approx(p.position.x,key_start.x) and p.facing==1,"real A release resumes held W")
	key_release=InputEventKey.new(); key_release.physical_keycode=KEY_W
	Input.parse_input_event(key_release)
	await process_frame
	p._physics_process(1.0/60)
	check(not p.moving,"real key release stops moving")
	for dir in range(4): check(p.movement_facing(Vector2.ZERO,Vector2.ZERO,dir)==dir,"release preserves last facing")
	# Real physics, identical distance budget for horizontal/vertical/diagonal.
	var lengths=[]
	for direction in [Vector2.RIGHT,Vector2.UP,Vector2(1,-1).normalized()]:
		p.position=Vector2(896,1500)
		p.demo_input=direction
		p.gait_phase=0
		var start=p.global_position
		var transitions=0
		var last=-1
		for i in range(60):
			p._physics_process(1.0/60)
			if p.frame!=last: transitions+=1; last=p.frame
		lengths.append(p.global_position.distance_to(start))
		check(transitions<=9,"walking never exceeds eight frame changes per second")
		check(p.gait_phase>0,"actual movement advances cycle")
	check(absf(lengths[0]-lengths[1])<0.2 and absf(lengths[0]-lengths[2])<0.2,"all directions have equal screen-space speed; diagonal not faster")
	for d in [0,1]:
		p.facing=d
		check(p.gait_order()==[0,1,2,3,4,5],"front/back use six forward-playing step phases")
		var tops=[]
		var feet=[]
		p.moving=true
		for column in range(6):
			var current=p.vertical_walk.get_image().get_region(Rect2i(column*64,d*96,64,96))
			var baseline=original_atlas.get_region(Rect2i(column*64,d*96,64,96))
			check(visible_equal(baseline.get_region(Rect2i(0,0,64,86)),current.get_region(Rect2i(0,0,64,86))),"head, body, arms and complete hem remain original pixels")
			var left=boot_bounds(current,true)
			var right=boot_bounds(current,false)
			feet.append([left,right])
			check(left.has_area() and right.has_area(),"both boots remain visible below hem, facing "+str(d)+" frame "+str(column))
			check(left.end.x+2<=right.position.x,"two feet have separate readable tracks, no centerline overlap")
			check(visible_equal(baseline.get_region(Rect2i(0,86,18,10)),current.get_region(Rect2i(0,86,18,10))) and visible_equal(baseline.get_region(Rect2i(46,86,18,10)),current.get_region(Rect2i(46,86,18,10))),"edit stays inside small boot band")
			check(feet_connected(p.vertical_walk.get_image().get_region(Rect2i(column*64,d*96,64,96))),"boot pixels connect to original legs without transparent ankle gap, frame "+str(column))
			p.frame=column
			p.update_frame()
			var used=p.sprite.texture.get_image().get_region(p.sprite.region_rect).get_used_rect()
			tops.append(p.sprite.global_position.y+used.position.y*p.sprite.global_transform.y.length())
		check(tops.max()-tops.min()<0.01,"front/back key poses keep head at a fixed visual height")
		check(feet[0][0].end.y>feet[0][1].end.y and feet[3][1].end.y>feet[3][0].end.y,"opposite contacts alternate the extended foot while retaining the other")
		check(absi(feet[2][0].end.y-feet[2][1].end.y)<=1 and absi(feet[5][0].end.y-feet[5][1].end.y)<=1,"passing phases keep both feet visible at similar height")
		var original_body=p.animation_texture.get_image().get_region(Rect2i(128,0,64,86)) if d==0 else p.back_idle_texture.get_image().get_region(Rect2i(0,0,64,86))
		var foot_hashes=[]
		var body_hashes=[]
		for column in range(6):
			var walking_body=p.vertical_walk.get_image().get_region(Rect2i(column*64,d*96,64,86))
			var stand_width=original_body.get_used_rect().size.x
			check(abs(walking_body.get_used_rect().size.x-stand_width)<=3,"original body width remains stable while walking, frame "+str(column))
			check(visible_equal(walking_body.get_region(Rect2i(0,0,64,40)),original_body.get_region(Rect2i(0,0,64,40))),"face and crown do not deform or blink on each step")
			body_hashes.append(hash(walking_body.get_data()))
			foot_hashes.append(hash(p.vertical_walk.get_image().get_region(Rect2i(column*64,d*96+86,64,10)).get_data()))
		check(body_hashes[0]!=body_hashes[3],"opposite steps have different original upper-body poses, not a frozen idle")
		check(body_hashes[0]!=body_hashes[2] and body_hashes[2]!=body_hashes[3],"contact and passing phases include body/arms/hem follow-through")
		check(foot_hashes[1]!=foot_hashes[4],"left and right supporting feet have different poses")
	p.demo_input=Vector2.ZERO
	var phase=p.gait_phase
	p._physics_process(1.0/60)
	check(not p.moving and p.frame==p.idle_frame(),"stop uses planted idle")
	check(p.gait_phase==phase,"stop/turn does not restart gait from first contact")
	for d in [2,3]:
		p.facing=d
		p.moving=false
		p.frame=p.idle_frame()
		p.update_frame()
		check(p.sprite.texture==p.animation_texture and p.sprite.region_rect==Rect2(128,d*96,64,96),"side idle still uses original sheet and original dimensions")
	var b=room.actors[1]
	check(b.footprint_size.x>p.footprint_size.x,"fat steward has wider physical footprint")
	var sib=p.animation_texture.get_image().get_region(Rect2i(128,0,64,96)).get_used_rect()
	var brown=b.idle_texture.get_image().get_region(Rect2i(0,0,64,96)).get_used_rect()
	check(brown.size.x>sib.size.x and brown.size.y>sib.size.y,"Brown visibly broader and taller in a shared pixel scale")
	check(room.props.any(func(x): return x.kind=="carriage"),"real carriage art replaces blockout")
	check(not room.props.any(func(x): return x.kind=="cart_blockout"),"no placeholder carriage in scene")
	room.queue_free()
	await process_frame
	print("MOVEMENT RESULT: ",count," checks, ",failed," failures")
	quit(1 if failed else 0)
