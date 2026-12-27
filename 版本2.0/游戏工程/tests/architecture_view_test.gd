extends SceneTree
var checks=0
var failures=0
func _initialize(): run.call_deferred()
func check(ok: bool,label: String):
	checks+=1
	if not ok: failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func shot(name: String):
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/architecture_view_"+name+".png")==OK,"render "+name)
func run():
	var scene=load("res://scenes/opening_gate.tscn").instantiate();root.add_child(scene);await process_frame
	scene.set_process(false);scene.sound.muted=true;scene.sound.update_mix();scene.rain.hide()
	scene.chapter.get_parent().hide()
	scene.camera.position=Vector2(620,250)
	scene.camera.zoom=Vector2.ONE
	scene.stage.brown.hide();scene.stage.haier.hide();scene.stage.john.hide();scene.stage.coach.hide()
	scene.stage.bridge.fraction=1;scene.stage.bridge.queue_redraw()
	var person=scene.stage.sibylla;person.show();person.path.clear();person.position=Vector2(640,615)
	var architecture=scene.stage.get_children().filter(func(n):return n.get_script()==preload("res://scripts/formal_gate_architecture.gd"))[0]
	check(is_equal_approx(person.sprite.global_scale.x,person.sprite.global_scale.y),"character is not squashed to match the buildings")
	check(scene.stage.get_children().filter(func(n):return n.get_script()==scene.stage.Piece and n.kind=="wall").all(func(n):return absf(n.position.x-620)-n.width/2>=79.9),"rear curtain leaves a real opening aligned with the passage")
	for old_view in [true,false]:
		architecture.set_legacy_view(old_view);await process_frame
		person.face(0);await shot("before" if old_view else "after")
	architecture.set_legacy_view(false)
	for factor in [0.94,1.06]:
		person.face(0)
		person.sprite.scale=Vector2(factor,factor/person.perspective)
		person.sprite.position=Vector2(-32*factor,-92*factor/person.perspective)
		await shot("actor_"+str(roundi(factor*100)))
	person.set_projection(person.perspective,false)
	person.face(1);await shot("back")
	# Sideways gait on the actual near-bank road, never standing in the moat.
	person.position=Vector2(640,775)
	person.walk_to([Vector2(700,775)])
	for i in range(5): person.advance_path(0.1)
	check(person.moving and person.facing==2,"eastward movement keeps the accepted side gait")
	await shot("walking_side")
	person.position=Vector2(640,615)
	person.walk_to([Vector2(640,480)])
	for i in range(6): person.advance_path(0.1)
	check(person.moving and person.facing==1,"approaching gate keeps the accepted back gait")
	await shot("walking_back")
	for item in architecture.parts:
		check(is_equal_approx(item.sprite.global_scale.x,item.sprite.global_scale.y),"new building artwork keeps its drawn aspect ratio")
	check(architecture.parts[0].sprite.texture.resource_path.ends_with("architecture_view_v2.png"),"formal gate uses the new elevated architecture artwork")
	check(is_equal_approx(scene.world.scale.y,0.50),"ground projection stays consistent with the approved gameplay view")
	scene.sound.shutdown();await create_timer(0.2).timeout
	scene.queue_free();await process_frame;await process_frame
	print("ARCHITECTURE VIEW RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
