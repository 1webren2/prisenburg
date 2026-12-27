extends SceneTree
var checks=0
var failures=0
func check(ok,title):
	checks+=1
	if not ok: failures+=1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func run():
	var style="--style" in OS.get_cmdline_user_args()
	var lab=load("res://scenes/generic_npc_style_lab.tscn" if style else "res://scenes/generic_npc_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	check(lab.specs.size()==8,"NPC type count")
	for k in range(lab.specs.size()):
		lab.set_candidate(k)
		var actor=lab.actors[2]
		var image=actor.animation_texture.get_image()
		var poses=5 if style else 8
		check(image.get_size()==Vector2i(poses*64,384) and actor.pose_count()==poses,"walk atlas dimensions "+str(k))
		var valid=true
		for row in range(4):
			var distinct={}
			for col in range(poses):
				var cell=image.get_region(Rect2i(col*64,row*96,64,96))
				var b=cell.get_used_rect()
				valid=valid and b.end.y==92 and b.size.y>=70 and b.size.y<=80 and b.position.x>0 and b.end.x<64
				distinct[hash(cell.get_data())]=true
			check(distinct.size()>=(5 if style else 6),"motion distinct row%s type%s"%[row,k])
		check(valid,"ground anchor and adult height "+str(k))
		for other in lab.actors:
			if other != actor: other.position=Vector2(650+lab.actors.find(other)*70,610)
		for direction in ([Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT] if style else [Vector2.RIGHT]):
			actor.position=Vector2(220,500)
			actor.model_travel=0
			actor.demo_input=direction
			var seen={}
			for n in range(35):
				await physics_frame
				seen[actor.frame]=true
			check(seen.size()==poses,"all walk poses actually play %s %s"%[k,direction])
			actor.demo_input=Vector2.ZERO
			await physics_frame
			await physics_frame
			check(not actor.moving and actor.sprite.texture==actor.idle_texture,"independent stop %s %s"%[k,direction])
		# 留出无家具的水平区间，主动从两边靠近主角。
		for other in lab.actors: other.set_physics_process(false)
		lab.actors[1].position=Vector2(850,610)
		lab.actors[3].position=Vector2(920,610)
		lab.actors[0].position=Vector2(350,560)
		actor.position=Vector2(230,560)
		await physics_frame
		var hit=actor.move_and_collide(Vector2(200,0))
		check(hit!=null and hit.get_collider()==lab.actors[0],"NPC cannot pass through adult "+str(k))
		actor.position=Vector2(350,560)
		lab.actors[0].position=Vector2(230,560)
		await physics_frame
		hit=lab.actors[0].move_and_collide(Vector2(200,0))
		check(hit!=null and hit.get_collider()==actor,"adult cannot pass through NPC "+str(k))
		lab.reset()
		if "--visual" in OS.get_cmdline_user_args():
			for facing in (range(4) if style else [0 if k%2==0 else 2]):
				for actor2 in lab.actors:
					actor2.facing=facing
					actor2.update_frame()
				await process_frame
				await process_frame
				RenderingServer.force_draw()
				var filename="npc_style_v2_%s_view%s"%[k,facing] if style else "generic_npc_%s"%k
				check(root.get_texture().get_image().save_png("res://artifacts/%s.png"%filename)==OK,"capture "+filename)
	if style:
		lab.set_candidate(0)
		var adult_texture=lab.actors[0].animation_texture
		var places=[]
		for actor in lab.actors: places.append(actor.position)
		var event=InputEventKey.new()
		event.pressed=true
		event.physical_keycode=KEY_F5
		for expected in [false,true]:
			lab._unhandled_key_input(event)
			check(lab.use_revised==expected and lab.actors[2].pose_count()==(5 if expected else 8),"F5 chooses correct atlas and cadence")
			check(lab.actors[0].animation_texture==adult_texture,"A/B keeps adult artwork")
			var same=true
			for i in range(4): same=same and lab.actors[i].position==places[i]
			check(same,"A/B keeps all ground positions")
			if "--visual" in OS.get_cmdline_user_args():
				await process_frame
				await process_frame
				RenderingServer.force_draw()
				check(root.get_texture().get_image().save_png("res://artifacts/npc_style_%s.png"%("after" if expected else "before"))==OK,"capture A/B")
	lab.actors[2].select_model(3)
	check(lab.actors[2].animation_order_override.is_empty() and lab.actors[2].pose_count()==5,"switching to existing adult model clears eight-frame override")
	lab.queue_free()
	await process_frame
	print("GENERIC NPC TEST: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
