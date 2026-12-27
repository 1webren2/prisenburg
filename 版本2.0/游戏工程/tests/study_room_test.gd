extends SceneTree

var checks = 0
var failures = 0
func check(ok: bool,title: String):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func _initialize(): run.call_deferred()
func settle():
	await physics_frame
	await physics_frame
func pause_actors(room):
	room.player.set_physics_process(false)
	room.sibylla.set_physics_process(false)
func run():
	var room = load("res://scenes/study_room.tscn").instantiate()
	root.add_child(room)
	await settle()
	room.set_physics_process(false)
	pause_actors(room)
	check(room.location == "corridor" and room.area.area_id == "corridor","start outside study in independent corridor")
	check(room.area.props.size() == 2 and not room.area.props.has("desk"),"corridor contains doorway only, no hidden study furniture")
	check(not room.sibylla.visible and room.sibylla.collision_layer == 0,"Sibylla in another room is neither visible nor collidable")
	check(room.player.visible and room.world.y_sort_enabled and room.area.y_sort_enabled,"selected actor and map share foot-based sorting")
	check(not room.door_open and not room.area.door.collider.disabled,"closed door starts solid")
	check(FileAccess.get_sha256("res://assets/environment/lpc/castle.png") == "a7c4c45736f90b0b06e50d7d3f0387de8dbf48d2a325535f504992074ccff328","source art is not rewritten to make door animation")
	check(FileAccess.file_exists("res://assets/environment/lpc/CREDITS.md"),"art attribution retained")
	room.player.position = Vector2(752,430)
	await settle()
	var hit = room.player.move_and_collide(Vector2(0,-120))
	check(hit != null and hit.get_collider() == room.area.door,"closed corridor door blocks entry")
	room.player.position = Vector2(400,430)
	await settle()
	hit = room.player.move_and_collide(Vector2(0,-180))
	check(hit != null and hit.get_collider() in room.area.walls,"full corridor wall blocks movement away from door")
	check(room.nearest_interaction().is_empty(),"cannot interact with hidden study furniture through corridor wall")
	room.player.position = Vector2(752,430)
	await settle()
	room.interact()
	check(room.door_open and room.area.door.busy,"E starts a real opening animation")
	check(not room.area.door.collider.disabled,"door blocks passage until it finishes opening")
	await create_timer(0.10).timeout
	check(room.area.door.open_fraction > 0 and room.area.door.open_fraction < 1 and room.area.door.visible,"door panels remain visible during intermediate animation")
	if room.area.door.busy: await room.area.door.settled
	await settle()
	check(room.area.door.collider.disabled and room.area.door.visible and room.area.door.open_fraction == 1,"open doorway clears central collision while retaining panels")
	check(room.area.door.leaves.size() == 2 and not room.area.door.leaves[0].disabled and not room.area.door.leaves[1].disabled,"open door leaves keep their own edge collision")
	var old_map = room.area
	hit = room.player.move_and_collide(Vector2(0,-110))
	check(hit == null and room.player.position.y < 348,"center of open doorway is passable")
	room.set_physics_process(true)
	await create_timer(0.55).timeout
	check(room.location == "study" and not room.transitioning,"walking into doorway transitions to study")
	check(not is_instance_valid(old_map),"corridor map is unloaded after entry")
	check(room.area.area_id == "study" and room.area.props.has("desk") and room.area.props.size() == 13,"only the study map is now loaded")
	check(room.player.visible and room.sibylla.visible and room.sibylla.collision_layer == 1,"actors in same room are visible and solid")
	check(room.door_open and room.area.door.open_fraction == 1,"door state persists on opposite side")
	check(room.player.position.y <= 610 and room.actor_locations[0] == "study","arrival is safely inside study, not in threshold")
	room.set_costume(2)
	# 实际输入离开房间；门开合本身不应切换地图。
	Input.action_press("move_down")
	await create_timer(1.65).timeout
	Input.action_release("move_down")
	await settle()
	check(room.location == "corridor" and room.actor_locations[0] == "corridor","walking out returns to independent corridor")
	check(not room.sibylla.visible and room.actor_locations[1] == "study","other actor stays in her room rather than teleporting with player")
	check(room.costume == 2 and room.sibylla.sprite.texture.resource_path.ends_with("servant_v7.png"),"costume survives room transitions")
	room.set_physics_process(false)
	pause_actors(room)
	room.player.position = room.area.doorway
	await settle()
	check(not room.set_door(false) and room.door_open,"cannot close onto active actor in threshold")
	room.player.position = Vector2(752,460)
	room.sibylla.position = Vector2(752,360)
	check(room.set_door(false),"an actor in another room cannot block corridor door with coincident coordinates")
	await settle()
	check(room.area.door.busy and not room.area.door.collider.disabled,"closing restores central blocking by the next physics step")
	if room.area.door.busy: await room.area.door.settled
	await settle()
	check(not room.door_open and room.area.door.open_fraction == 0 and room.area.door.visible,"closed panels return visibly to full doorway")
	room.sibylla.position = Vector2(540,480)
	room.set_controlled(1)
	pause_actors(room)
	check(room.location == "study" and room.controlled == 1 and not room.player.visible,"switching actor follows her own room without moving either actor")
	check(not room.area.door.is_open and not room.area.door.collider.disabled,"closed state also persists across actor view switch")
	room.sibylla.position = Vector2(450,530)
	await settle()
	hit = room.sibylla.move_and_collide(Vector2(0,-150))
	check(hit != null and hit.get_collider() == room.area.props.desk,"study desk remains solid")
	room.interact()
	check(room.message.text.begins_with("书桌") and room.message.text.contains("尚未接入正式剧情"),"study interaction remains a test rather than invented narrative")
	room.sibylla.position = Vector2(550,600)
	await settle()
	hit = room.sibylla.move_and_collide(Vector2(0,130))
	check(hit != null and hit.get_collider() in room.area.walls,"study south wall blocks exit away from door")
	room.sibylla.position = Vector2(752,600)
	await settle()
	hit = room.sibylla.move_and_collide(Vector2(0,130))
	check(hit != null and hit.get_collider() == room.area.door,"closed door blocks exit from inside as well")
	for key in room.area.props:
		var prop = room.area.props[key]
		check(prop.region.end.x <= prop.sprite.texture.get_size().x and prop.region.end.y <= prop.sprite.texture.get_size().y,"study atlas bounds: "+key)
	room.actor_locations[0] = "corridor"
	room.player.position = Vector2(752,430)
	room.sibylla.position = Vector2(752,600)
	room.set_door(true,false)
	await settle()
	await room.travel_to("corridor")
	pause_actors(room)
	check(room.player.visible and room.sibylla.visible and absf(room.player.position.x-room.sibylla.position.x) >= 60,"arrival moves aside if other actor already occupies destination")
	room.player.position = room.area.doorway
	await settle()
	check(not room.set_door(false),"inactive actor in same doorway still prevents closing")
	room.player.position = Vector2(752,500)
	room.set_door(false,false)
	room.set_controlled(0)
	var a_start = room.player.position
	var s_start = room.sibylla.position
	Input.action_press("move_right")
	for i in range(10): await physics_frame
	Input.action_release("move_right")
	check(room.player.position.x > a_start.x and room.sibylla.position == s_start,"input moves only selected actor after room switches")
	pause_actors(room)
	room.player.position = room.sibylla.position+Vector2(0,60)
	await settle()
	hit = room.player.move_and_collide(Vector2(0,-100))
	check(hit != null and hit.get_collider() == room.sibylla,"same-room actor collision is preserved")
	check(room.fade.modulate.a == 0 and not room.transitioning,"fade clears and controls unlock after travel")
	print("STUDY ROOM TEST: ",checks," checks, ",failures," failures")
	room.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
