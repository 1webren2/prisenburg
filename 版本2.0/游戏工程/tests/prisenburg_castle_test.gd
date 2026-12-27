extends SceneTree
var checks=0
var failures=0
func _initialize(): run.call_deferred()
func check(ok: bool,label: String):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func shot(scene,name: String):
	scene.update_camera();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/castle_v1_"+name+".png")==OK,"render "+name)
func run():
	var scene=load("res://scenes/prisenburg_castle.tscn").instantiate();root.add_child(scene);await process_frame
	scene.actor.set_physics_process(false)
	check(scene.layout.revision==4,"uses the author-approved v4 building plan")
	check(scene.buildings.size()==27,"exterior includes manor, barracks, service wing, modular curtains, four corner towers and gate")
	check(is_equal_approx(scene.actor.sprite.global_scale.y,scene.actor.sprite.global_scale.x),"actor preserves original upright proportions")
	await shot(scene,"overview")
	scene.actor.position=Vector2(1200,820);scene.overview=false;await shot(scene,"manor")
	for level in [1,2,3]:
		scene.load_level(level);await process_frame
		check(scene.room_doors.size()==scene.layout.floors[level-1].rooms.size(),"each floor room has its own corridor entrance")
		check(scene.solids.size()>12,"walls have real collision bodies")
		var door=scene.room_doors[0]
		scene.actor.position=door.at+Vector2(0,50) if not door.vertical else door.at+Vector2(50,0)
		scene.interact()
		check(door.open and door.body.process_mode==Node.PROCESS_MODE_DISABLED,"E opens the room door and its collision")
		scene.interact();check(not door.open,"E closes the same door")
		await shot(scene,"floor"+str(level))
	var second=scene.layout.floors[1]
	check(second.corridor_pass_order==["chef","pastry","apothecary","library"],"library approach keeps independent-room order")
	check(second.rooms.any(func(r):return r.get("resident","")=="布朗"),"Brown resides on second floor")
	var third=scene.layout.floors[2]
	check(third.rooms.filter(func(r):return r.has("resident")).size()==3,"third floor has exactly three residents")
	check(third.rooms.filter(func(r):return r.get("unoccupied",false)).size()==3,"three empty rooms remain unassigned")
	var isabelle=third.rooms.filter(func(r):return r.get("id")=="isabelle")[0]
	var sibylla=third.rooms.filter(func(r):return r.get("id")=="sibylla")[0]
	check(is_equal_approx(isabelle.rect[0]+isabelle.rect[2],sibylla.rect[0]),"Isabelle and Sibylla share a room partition")
	# Actual sweep meets an outer wall, even though the artwork is independent.
	scene.actor.position=Vector2(1650,700);await physics_frame
	check(scene.actor.move_and_collide(Vector2(200,0))!=null,"outer walls prevent walking through the building")
	scene.load_level(0);scene.actor.position=Vector2(1216,700);scene.interact()
	check(scene.level==1,"main entrance enters the first floor")
	scene.actor.position=Vector2(1620,430);scene.interact()
	check(scene.level==2,"east staircase reaches second floor")
	scene.queue_free();await process_frame
	print("CASTLE RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
