extends SceneTree
var hall
var errors:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,label:String):
	if not ok:errors+=1
	print("OK " if ok else "FAIL ",label," ",hall.location()," h=",hall.body.position.y)

func photo(id:String):
	if DisplayServer.get_name()=="headless":return
	hall.frame_view(1.0)
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/hall3d_"+id+".png")==OK,id)

func travel(dir:Vector2,frames:int):
	for i in frames:
		await physics_frame
		hall.walk(dir,1.0/60.0)

func run():
	hall=load("res://scenes/hall_3d.tscn").instantiate()
	root.add_child(hall)
	hall.set_physics_process(false)
	await travel(Vector2.ZERO,4)
	check(hall.body.is_on_floor(),"floor")
	await photo("day")
	hall.get_node("Help").hide()
	hall.set_night(true)
	await photo("night")
	hall.set_night(false)
	if "--quick" not in OS.get_cmdline_user_args():
		await travel(Vector2.UP,62)
		check(hall.body.position.y>.54,"climb dais")
		await travel(Vector2.DOWN,67)
		check(hall.body.position.y<.02,"descend dais")
		await travel(Vector2.DOWN,74)
		await travel(Vector2.RIGHT,60)
		check(hall.location().x>673 and hall.location().x<697,"bench stops player")
	hall.visit(1)
	check(hall.at_tray(),"near tray")
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.pressed=true
	hall._unhandled_input(e)
	check(not hall.tray.visible,"lift tray")
	hall._unhandled_input(e)
	check(hall.tray.visible,"return tray")
	await photo("service")
	hall.visit(2)
	await photo("stairs")
	if "--quick" not in OS.get_cmdline_user_args():
		await travel(Vector2.UP,134)
		check(hall.body.position.y>1.16 and hall.location().y>725,"upper landing")
		await travel(Vector2.DOWN,135)
		check(hall.body.position.y<.02 and hall.location().y>1010,"stair foot")
		await travel(Vector2.LEFT,359)
		check(hall.location().x<670,"service passage to aisle")
	hall.visit(3)
	await photo("dais")
	hall.set_night(true)
	await photo("dais_night")
	print("HALL 3D errors ",errors)
	quit(1 if errors else 0)
