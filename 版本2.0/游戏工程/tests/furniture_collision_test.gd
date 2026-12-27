extends "res://tests/player_spatial_review_test.gd"
var initial_study_seen=false
var initial_study_aligned=true
var scene_chair_clear=true
func _initialize():
	super._initialize();result_label="FURNITURE"
func advance_time(delta):
	super.advance_time(delta)
	if s.mode=="scene":
		if "location" in s.stage and s.stage.location=="study":
			initial_study_seen=true
			initial_study_aligned=initial_study_aligned and s.stage.desk.collider.shape.size.y==56
		for record in s.Furniture.entries(s.stage):
			if record.id!="chair":continue
			for person in [s.stage.sibylla,s.stage.haier]:
				if person.visible and person.sprite.visible and s.Furniture.overlaps(record.rect,person.position,person.footprint_size/2):scene_chair_clear=false
func entry(id):
	for record in s.Furniture.entries(s.stage):
		if record.id==id:return record
	return {}
func walk_toward(point,direction):
	s.stage.sibylla.position=point
	for i in range(100):s.move_actor(s.stage.sibylla,direction,0.02,true)
	return s.stage.sibylla.position
func extra_checks():
	await super.extra_checks()
	check(initial_study_seen and initial_study_aligned,"initial study dialogue uses the same calibrated physical table as the free return visit")
	check(scene_chair_clear,"clothes visit and farewell paths do not cross the relocated side chair")
	setup("return_book","study_return",Vector2(740,820))
	check(entry("desk").rect.is_equal_approx(Rect2(405,584,190,56)),"study table contact matches all four rendered edges")
	check(s.stage.desk.collider.shape.size==Vector2(190,56) and s.stage.desk.collider.position==Vector2(0,-28),"inherited Godot table shape no longer keeps the oversized 72-unit default")
	for item in [["bench",Vector2(360,835)],["chair",Vector2(500,580)],["case_0",Vector2(335,500)],["case_1",Vector2(405,500)]]:
		check(s.blocked(item[1],s.stage.sibylla),"solid floor contact exists for "+item[0])
	check(not s.blocked(Vector2(500,670),s.stage.sibylla),"empty floor south of study table no longer acts as a wall")
	check(not s.blocked(Vector2(391,570),s.stage.sibylla),"feet can round a table corner without an oversized square corner")
	var study_chair=entry("chair").node;study_chair.hide()
	for sample in [[Vector2(500,740),Vector2.UP,Vector2(500,656)],[Vector2(500,530),Vector2.DOWN,Vector2(500,568)],[Vector2(340,612),Vector2.RIGHT,Vector2(390,612)],[Vector2(700,612),Vector2.LEFT,Vector2(610,612)]]:
		var actual=walk_toward(sample[0],sample[1])
		check(actual.distance_to(sample[2])<2.2,"study desk approach stops at actual body contact from "+str(sample[1])+": "+str(actual))
	study_chair.show()
	var bench=walk_toward(Vector2(360,900),Vector2.UP)
	check(bench.y>=856 and bench.y<859,"bench cannot be walked through and has no extra front barrier")
	s.stage.sibylla.position=Vector2(500,690);await furniture_photo("study")
	var desk=entry("desk").node;desk.position.x+=100
	check(not s.blocked(Vector2(420,612),s.stage.sibylla) and s.blocked(Vector2(650,612),s.stage.sibylla),"moving table carries its collision to the new location")
	desk.scale.x=0.5
	check(not s.blocked(Vector2(530,612),s.stage.sibylla) and s.blocked(Vector2(600,612),s.stage.sibylla),"shrinking table shrinks its collision rather than leaving the old large box")
	desk.hide();check(not s.blocked(Vector2(600,612),s.stage.sibylla),"hidden furniture does not leave an invisible blocker")
	setup("prepare","bedroom",Vector2(740,820))
	check(entry("desk").rect.is_equal_approx(Rect2(529,504,112,56)),"bedroom desk ground contact follows the desk by the window")
	check(entry("bed").rect.is_equal_approx(Rect2(358,640,100,210)),"bed ground contact ends at its frame rather than the old padded rear")
	check(entry("washstand").rect.end.y==650 and not s.blocked(Vector2(805,680),s.stage.sibylla),"washstand no longer blocks empty floor in front of its feet")
	check(entry("chest").rect.end.y==940 and not s.blocked(Vector2(375,960),s.stage.sibylla),"chest front collision is not shifted below the artwork")
	check(entry("chair").rect.end.y==610 and not s.blocked(Vector2(657,710),s.stage.sibylla),"writing stool stands in front of the moved desk and leaves the old floor clear")
	check(not s.blocked(Vector2(515,590),s.stage.sibylla),"rounded table corner leaves the actual bedside passage open")
	await furniture_photo("bedroom")
	setup("help_child","child_room",Vector2(760,850));s.stage.get_meta("student").hide()
	check(entry("bookshelf").is_empty() and not s.blocked(Vector2(450,512),s.stage.sibylla),"removed bookcase leaves no ghost collision")
	check(entry("bed").rect.is_equal_approx(Rect2(333,640,150,210)),"larger child bed scales its footprint without the old extra length")
	check(not s.blocked(Vector2(408,870),s.stage.sibylla),"child bed has no invisible extra strip past its footboard")
	check(entry("cabinet").rect.position.x>750 and entry("cabinet").rect.end.y==1050,"child wardrobe is on the east wall clear of the canopy")
	check(s.blocked(Vector2(790,1040),s.stage.sibylla),"relocated wardrobe moves its physical blocker with it")
	check(entry("vanity").rect.is_equal_approx(Rect2(607.5,484,85,56)),"vanity uses actual table geometry rather than a shifted short box")
	await furniture_photo("child_room")
	setup("class_try","classroom",Vector2(800,800));s.stage.student.hide()
	check(entry("desk").rect.is_equal_approx(Rect2(495,644,170,56)),"classroom table no longer retains excess width or depth")
	check(entry("bookshelf").rect.end.y==500,"classroom shelf ends at its real floor anchor")
	check(not s.blocked(Vector2(580,718),s.stage.sibylla) and s.blocked(Vector2(580,714),s.stage.sibylla),"classroom front contact has a precise reachable boundary")
	await furniture_photo("classroom")
	setup("prepare","corridor3",Vector2(430,750))
	var pot=entry("plant_0")
	check(pot.rect.is_equal_approx(Rect2(415.75,788,28.5,12)),"plant collision matches the pot base, excludes leaves and old excess width")
	check(s.stage.plants[0].z_index==s.stage.sibylla.z_index and s.stage.plants[0].get_parent()==s.stage,"planter participates in the same foot-based Y ordering as people")
	check(not s.blocked(Vector2(460,780),s.stage.sibylla) and s.blocked(Vector2(430,780),s.stage.sibylla),"pot allows side passage but blocks actual contact")
	s.stage.set_plant_watered(0,true);check(s.stage.plants[0].watered and not s.stage.plants[1].watered,"soil moisture stays local to the actual prop")
	await furniture_photo("corridor")
	for fixture in [["prepare","bedroom",Vector2(740,820)],["help_child","child_room",Vector2(760,850)],["return_book","study_return",Vector2(800,740)],["lead_child","corridor3",Vector2(820,650)],["return_book","corridor2",Vector2(800,650)],["class_try","classroom",Vector2(800,800)]]:
		setup(fixture[0],fixture[1],fixture[2]);check_targets_reachable()
func furniture_photo(name):
	if not visual:return
	var overlay=Node2D.new();s.stage.add_child(overlay);overlay.z_index=100
	overlay.draw.connect(func():
		for record in s.Furniture.entries(s.stage):
			overlay.draw_rect(record.rect,Color(0.1,1,0.8,0.15));overlay.draw_rect(record.rect,Color(0.1,1,0.8,0.9),false,2)
	)
	s.fade.color.a=0;s.hud.sync();await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/furniture_fixed_"+name+".png")==OK,"render aligned furniture: "+name)
	overlay.queue_free();await process_frame
