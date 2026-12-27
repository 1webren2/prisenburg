extends SceneTree

var checks = 0
var failures = 0
func check(ok: bool,title: String):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func screen():
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func run():
	var room = load("res://scenes/study_room.tscn").instantiate()
	root.add_child(room)
	room.player.position = Vector2(752,430)
	for i in range(4): await process_frame
	var closed = await screen()
	check(closed.save_png("res://artifacts/corridor_closed_play_v2.png") == OK,"capture closed door in real renderer")
	# 走真实输入路由，不直接调用 interact() 绕过键盘处理。
	var event = InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	Input.parse_input_event(event)
	await create_timer(0.12).timeout
	check(room.area.door.busy and room.area.door.open_fraction > 0 and room.area.door.open_fraction < 1,"E input reaches intermediate door animation")
	var middle = await screen()
	check(middle.save_png("res://artifacts/corridor_door_mid_v2.png") == OK,"capture visible moving panels")
	await create_timer(0.35).timeout
	var opened = await screen()
	check(opened.save_png("res://artifacts/corridor_open_play_v2.png") == OK,"capture open door")
	check(closed.get_pixel(800,225) != opened.get_pixel(800,225) and opened.get_pixel(800,225).r < 0.1,"door center visibly changes from wood to opaque dark opening")
	check(room.location == "corridor" and not room.area.props.has("desk"),"opening the door alone does not expose or enter study")
	Input.action_press("move_up")
	await create_timer(1.65).timeout
	Input.action_release("move_up")
	await create_timer(0.1).timeout
	check(room.location == "study" and not room.transitioning,"walking up through opened portal enters study")
	check(room.sibylla.visible and room.actor_locations[1] == "study","Sibylla appears only after entering her room")
	var inside = await screen()
	check(inside.save_png("res://artifacts/study_entered_v2.png") == OK,"capture actual room arrival")
	check(inside.get_pixel(110,480).r > 0.2 and room.area.door.modulate.a < 1 and not room.area.door.backdrop.visible,"study floor and actor remain visible through foreground door cutaway")
	print("STUDY VISUAL TEST: ",checks," checks, ",failures," failures")
	room.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
