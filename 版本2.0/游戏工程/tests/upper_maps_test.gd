extends "res://tests/player_agency_test.gd"

func run():
	visual="--visual" in OS.get_cmdline_user_args()
	s=load("res://scenes/player_chapter.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.set_process(false)
	s.sound.muted=true
	preload("res://scripts/debug/story_catalog.gd").fixture(s,"lunch_down","corridor3",{"first":"etiquette","method":"steps"})
	walk(Vector2(740,640))
	check_gallery(3)
	await photo("upper_third")
	walk(Vector2(175,640))
	walk(Vector2(175,737))
	ticks(1.3)
	check(s.region=="corridor2","third floor to second")
	if s.region=="corridor2":
		check_gallery(1)
		walk(Vector2(550,650))
		await photo("upper_second")
		walk(Vector2(176,650))
		walk(Vector2(176,738))
		ticks(1.3)
		check(s.region=="corridor3","second floor to third")
		walk(Vector2(175,738))
		ticks(1.3)
		check(s.region=="corridor2","return to study landing")
		walk(Vector2(963,650))
		walk(Vector2(963,747))
		for i in range(240):
			if s.mode!="transition":break
			advance_time(0.05)
		check(s.region=="lunch_hall" and s.mode=="free","second floor to hall")
		if s.mode!="free":
			quit(1)
			return
	s.set_region("laundry_room",s.LaundryRoom.ENTRY)
	ticks(0.3)
	check(s.stage.laundry_staff.size()==2 and s.stage.global_transform.y.is_equal_approx(Vector2(0,0.74)),"laundry projection and staff")
	await photo("upper_laundry")
	walk(s.LaundryRoom.EXIT.get_center())
	ticks(1.3)
	check(s.region=="lunch_hall","laundry to hall")
	s.set_region("corridor2",Vector2(800,530))
	var before:Vector2=s.stage.sibylla.global_position
	var threshold:Vector2=s.stage.doors[800].global_position
	s.play_study()
	check(s.stage.sibylla.global_position.is_equal_approx(before) and s.stage.door.global_position.is_equal_approx(threshold),"study knock preserves placement")
	s.stage.enter_room()
	check(not s.stage.has_meta("ground_view") and s.stage.door.scale==Vector2.ONE,"restore indoor projection")
	s.sound.shutdown()
	s.effects.shutdown()
	print("UPPER MAPS: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func check_gallery(count):
	check(s.stage.doors.size()==count and s.stage.plants.size()==2,"doors and planters")
	check(s.movement_axes().is_equal_approx(Vector2(1,0.74)),"hall perspective and walking speed")
	for door in s.stage.doors.values():
		check(is_equal_approx(door.global_transform.y.length(),0.5),"upright door")
		check(not s.blocked(Vector2(door.position.x,540),s.stage.sibylla),"clear door approach")
