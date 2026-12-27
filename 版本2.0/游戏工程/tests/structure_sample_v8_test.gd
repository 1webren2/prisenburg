extends SceneTree
var checks=0
var failures=0
func _initialize(): run.call_deferred()
func check(ok: bool,label: String):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func shot(name: String):
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/structure_v8_"+name+".png")==OK,"render "+name)
func run():
	var scene=load("res://scenes/structure_sample_v8.tscn").instantiate();root.add_child(scene);await process_frame
	scene.actor.set_physics_process(false)
	for action in ["move_left","move_right","move_up","move_down"]:
		check(InputMap.has_action(action),"standalone scene registers "+action)
	var start=scene.actor.position
	Input.action_press("move_right")
	scene.actor._physics_process(1.0/60.0)
	Input.action_release("move_right")
	check(scene.actor.position.x>start.x,"standalone input actually moves the character")
	scene.actor.position=start
	scene.actor._physics_process(1.0/60.0)
	check(scene.props.size()==5,"five separately anchored sample assets")
	check(scene.world.y_sort_enabled,"feet sort all objects and character together")
	check(scene.actor.sprite.texture.resource_path.contains("sibylla"),"sample uses existing Sibylla model")
	check(scene.props[2].get_child_count()==2,"well has a collision footprint independent of its tall artwork")
	check(is_equal_approx(scene.depth,0.50),"adjusted floor depth is the default")
	check(is_equal_approx(scene.props[0].global_position.y,575*0.65),"building ground anchor stays fixed")
	for item in scene.props:
		check(is_equal_approx(item.sprite.global_scale.y,item.sprite.global_scale.x),"upright artwork keeps its original aspect ratio")
	check(is_equal_approx(scene.actor.sprite.global_scale.x,scene.actor.sprite.global_scale.y),"character keeps its original aspect ratio")
	var tile=scene.ground.get_child(0)
	check(is_equal_approx(tile.scale.y*tile.texture.get_height()/(tile.scale.x*tile.texture.get_width()),0.50),"floor uses the same depth projection as object ground anchors")
	await shot("overview")
	scene.set_depth(0.65)
	await shot("original_angle")
	scene.set_depth(0.50)
	check(is_equal_approx(scene.actor.perspective,0.50),"angle comparison restores character projection")
	scene.actor.position=Vector2(650,735);scene.actor.facing=0;scene.actor.update_frame()
	check(scene.actor.position.y<scene.props[2].position.y,"character goes behind well sorting anchor")
	await shot("behind_well")
	scene.actor.position=Vector2(650,920)
	check(scene.actor.position.y>scene.props[2].position.y,"character goes in front of well sorting anchor")
	await shot("front_well")
	scene.set_gray(true);check(scene.gray,"gray mode enabled for form and value inspection")
	await shot("gray")
	scene.set_gray(false)
	# Physics sweep into well must meet its footprint, not pass through it.
	scene.actor.position=Vector2(650,930);await physics_frame
	var hit=scene.actor.move_and_collide(Vector2(0,-160))
	check(hit!=null,"well footprint prevents walking through its masonry")
	scene.queue_free();await process_frame
	print("STRUCTURE SAMPLE RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
