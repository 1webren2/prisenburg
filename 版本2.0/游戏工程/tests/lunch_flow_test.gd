extends "res://tests/player_agency_test.gd"

func _initialize():
	super._initialize()
	result_label="LUNCH FLOW"

func photo(name):
	await super.photo(name)
	if name!="morning_end":return
	check(s.load_game("auto") and s.phase=="morning_done","the pre-lunch checkpoint resumes in the classroom")
	walk(Vector2(780,571));walk(Vector2(820,540));act()
	check(s.region=="corridor3" and s.phase=="lunch_change","the classroom door opens into its own corridor")
	walk(Vector2(820,540));act()
	check(s.region=="bedroom","the player returns to her own room")
	walk(Vector2(760,725));walk(Vector2(505,725));walk(Vector2(505,550));walk(Vector2(370,550));act()
	check(s.phase=="lunch_down" and s.outfit=="servant","the wardrobe changes the actual sprite before lunch")
	walk(Vector2(505,550));walk(Vector2(505,725));walk(Vector2(760,725));walk(Vector2(760,550));act();ticks(1.3);walk(Vector2(760,475))
	walk(Vector2(820,690));walk(Vector2(175,690));walk(Vector2(175,738));ticks(1.3)
	check(s.region=="corridor2","the upstairs stair leads to the second-floor landing")
	walk(Vector2(962,650));walk(Vector2(962,747));ticks(0.85)
	check(s.region=="lunch_hall" and s.phase=="lunch_pickup","the separate down stair enters the first-floor hall")
	if s.region!="lunch_hall":print(s.region," ",s.phase," ",s.stage.sibylla.position," ",s.notice.text);return
	check(s.stage.sibylla.position.y>s.stage.STAIR_ENTRY.y and s.stage.sibylla.position.y<s.stage.ARRIVAL.y,"transition draws the player between the top and bottom landings")
	var stair= s.stage.HallPlan
	var stair_camera_x: float=s.camera.get_screen_center_position().x
	var person=s.stage.sibylla
	var foot:=Vector2(32,92)
	var foot_offset: Vector2=person.sprite.to_global(foot)-person.global_position
	check(foot_offset.is_equal_approx(Vector2(0,-stair.stair_elevation(person.position.y))) and foot_offset.y<0,"the sprite foot anchor sits at the projected stair elevation")
	check(s.camera.zoom.x>1.0 and stair_camera_x>s.stage.MEETING.x,"the descent starts framed by the east stairs rather than by the entire hall")
	check(s.stage.hall_cover.visible and not ("laundry_staff" in s.stage) and not s.targets().has("lunch_food"),"the stair view draws the laundry exterior without loading its interior")
	var feet_on_screen: Vector2=s.stage.sibylla.get_global_transform_with_canvas().origin
	check(feet_on_screen.x<s.get_viewport_rect().size.x*0.78,"the stair close-up keeps Sibylla away from the edge of the screen")
	await super.photo("lunch_stair_descent")
	ticks(1.9)
	check(s.stage.sibylla.position.distance_to(s.stage.ARRIVAL)<3,"the player visibly follows the stair flight to the lower landing")
	await super.photo("lunch_stair")
	check(s.blocked(Vector2(969,950),s.stage.sibylla) and not s.blocked(s.stage.HallPlan.SIDE_OPENING,s.stage.sibylla),"the same wall that draws the east wing leaves one walkable opening")
	check(s.blocked(s.stage.GARDEN_THRESHOLD,s.stage.sibylla),"the main door blocks the actual threshold while closed")
	check(s.save_game("slot2",false) and s.load_game("slot2") and s.stage.hall_cover.visible,"loading at the foot of the stairs frames the stair area immediately")
	var corridor_y: float=s.stage.HallPlan.SIDE_OPENING.y
	check(is_equal_approx(stair.STAIR_END,stair.WASH_DOOR.end.y) and not s.blocked(Vector2(stair.STAIR_LEFT,stair.STAIR_FOOT.y),s.stage.sibylla),"aligned stair and door share a walkable landing")
	walk(Vector2(s.stage.ARRIVAL.x,corridor_y));walk(Vector2(1036,corridor_y))
	walk(Vector2(1036,1064));ticks(0.4)
	check(s.region=="lunch_hall" and s.blocked(Vector2(1157,868),s.stage.sibylla),"the laundry's full-height east wall is solid beside the flight")
	check(s.stage.laundry_door_fraction>0.9,"the recessed door is visibly open by the time the player reaches it")
	await super.photo("lunch_laundry_door")
	walk(Vector2(1036,986));ticks(1.0)
	check(s.region=="laundry_room" and s.phase=="lunch_pickup","crossing the laundry doorstep loads a separate room without advancing the lunch")
	if s.region!="laundry_room":return
	check(s.stage.laundry_staff[0].position.distance_to(s.stage.BASIN)<40 and s.stage.laundry_staff[1].position.distance_to(s.stage.RINSE)<40 and s.stage.laundry_staff[1].wringing and s.stage.laundry_staff[0].clock>0,"the workers use separate wash and rinse tubs")
	check(s.blocked(s.stage.BASIN,s.stage.sibylla),"the basin footprint is solid in the separate interior")
	await super.photo("lunch_laundry")
	check(s.save_game("slot2",false) and s.load_game("slot2") and s.region=="laundry_room","a save inside the laundry restores the interior")
	walk(Vector2(1036,988));ticks(1.0)
	check(s.region=="lunch_hall" and s.stage.sibylla.position.distance_to(stair.WASH_HALL_RETURN)<5,"leaving the laundry returns to the service passage, without replaying stair descent")
	if s.region!="lunch_hall":return
	walk(Vector2(1036,corridor_y));walk(Vector2(969,corridor_y))
	check(s.stage.hall_cover.modulate.a>0.0 and s.stage.hall_cover.modulate.a<1.0,"crossing the threshold begins a gradual reveal")
	walk(Vector2(764,corridor_y));walk(s.stage.MEETING)
	check(not ("laundry_staff" in s.stage) and not s.stage.hall_cover.visible,"entering the hall reveals the hall without exposing the laundry interior")
	check(s.nearest_target()=="lunch_food" and s.stage.tray.visible,"Haier and the reserved food are by the service table")
	check(s.camera.get_screen_center_position().x<stair_camera_x-80,"lunch camera follows Sibylla horizontally from the stairs to Haier")
	await super.photo("lunch_hall")
	act();read_all()
	check(s.phase=="lunch_outside" and not s.stage.tray.visible,"food is put away for the walk outside")
	check(s.save_game("slot2",false) and s.load_game("slot2"),"lunch departure restores Haier and the consumed table prop")
	var old_hall=s.snapshot()
	old_hall.erase("hall_layout")
	old_hall.position=[893,1196]
	old_hall.actors.haier.position=[830,1200]
	check(s.Store.write("slot2",old_hall) and s.load_game("slot2") and s.stage.sibylla.position==s.stage.MEETING and s.stage.haier.position==s.stage.HAIER_SPOT,"an older departure save restores the pair at the new table without restoring food")
	walk(Vector2(764,1102));walk(s.stage.GARDEN_DOOR);ticks(4)
	await super.photo("lunch_south_exit")
	act();ticks(1.3)
	check(s.region=="lunch_garden" and s.phase=="lunch_meal","Haier follows the player out to the courtyard")
	if s.region!="lunch_garden":print(s.region," ",s.phase," ",s.stage.sibylla.position," ",s.stage.haier.position," ",s.notice.text);return
	check(s.camera.zoom.is_equal_approx(Vector2.ONE),"the hall camera does not carry its zoom into the garden")
	check(not s.stage.tray.visible,"the outdoor meal spot is empty before the pair reaches it")
	await super.photo("lunch_garden_empty")
	walk(Vector2(840,830));walk(Vector2(517,830));ticks(4)
	act()
	check(s.mode=="message" and s.stage.sibylla_seated.visible and s.stage.haier_seated.visible and s.stage.tray.visible,"the food is placed after both characters reach their seats")
	s.shown=s.reading_limit()
	await super.photo("lunch_garden")
	read_all()
	check(s.phase=="lunch_return" and not s.stage.tray.visible and not s.stage.tray.bread and not s.stage.tray.porridge,"food and tray are cleared after the toy conversation")
	check(s.save_game("slot2",false) and s.load_game("slot2") and not s.stage.tray.bread,"lunch consumption survives reload")
	walk(Vector2(860,830));walk(Vector2(860,560));ticks(4);act();ticks(1.3)
	check(s.region=="lunch_hall" and s.phase=="lunch_done" and s.mode=="free","returning with Haier ends at a stable hall checkpoint")
	await super.photo("lunch_return_hall")
