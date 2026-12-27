extends SceneTree
var checks=0
var failures=0
var visual=false
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)
func photo(scene,label: String):
	if not visual: return
	scene.body_label.visible_characters=-1
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/arrival_"+label+".png")==OK,"render "+label)

func seating_detail(scene):
	if not visual: return
	var position=scene.camera.position
	var zoom=scene.camera.zoom
	var overlay=scene.chapter.get_parent()
	overlay.hide();scene.camera.position=scene.stage.dais_group.to_global(Vector2(620,454))-Vector2(0,36);scene.camera.zoom=Vector2(2.1,2.1)
	await photo(scene,"seating_detail")
	scene.camera.position=position;scene.camera.zoom=zoom;overlay.show()

func overview(scene,label: String):
	if not visual: return
	scene.chapter.get_parent().hide()
	await photo(scene,label)
	if label in ["corridor_layout","corridor_passing_layout","corridor_arrived","corridor_wide_1600","corridor_wide_1920"]:
		var frame=root.get_texture().get_image()
		var covered=true
		# Check the actual viewport rim: missing scene geometry previously exposed
		# the clear colour along the bottom and at both ends of the camera pan.
		for x in range(4,frame.get_width()-4,16):
			for y in [4,frame.get_height()-5]:
				var color=frame.get_pixel(x,y)
				if color.r+color.g+color.b<0.16: covered=false
		for y in range(4,frame.get_height()-4,16):
			for x in [4,frame.get_width()-5]:
				var color=frame.get_pixel(x,y)
				if color.r+color.g+color.b<0.16: covered=false
		check(covered,"camera rim has actual ground or architecture throughout "+label)
	scene.chapter.get_parent().show()

func gallery_routes_clear(stage) -> bool:
	for person in [stage.brown,stage.sibylla,stage.haier]:
		var start=person.position
		for target in person.path:
			if not is_zero_approx(target.x-start.x) and not is_zero_approx(target.y-start.y): return false
			for i in range(101):
				var foot=start.lerp(target,i/100.0)
				if not stage.Gallery.FLOOR.has_point(foot): return false
				for support in stage.decor_footprints:
					if support.grow(24).has_point(foot): return false
				for maid in stage.maids:
					if maid.position.distance_to(foot)<50: return false
			start=target
	return true

func gallery_resizes(scene):
	if not visual: return
	var original=root.size
	for size in [Vector2i(1600,900),Vector2i(1920,1080)]:
		root.size=size
		await process_frame;await process_frame
		scene.frame_corridor()
		await overview(scene,"corridor_wide_"+str(size.x))
	root.size=original
	await process_frame;await process_frame
	scene.frame_corridor()
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var scene=load("res://scenes/opening_arrival.tscn").instantiate();root.add_child(scene)
	await process_frame;scene.set_process(false);scene.sound.muted=true
	scene.auto_continue_room=false
	check(scene.story.lines.size()==45,"45 confirmed courtyard and hall cues")
	check(scene.stage.haier.visible and not scene.stage.haier_at_hall_door,"Haier enters the courtyard with both visitors")
	check(scene.world.scale==Vector2(1,preload("res://scripts/world_projection.gd").DEPTH),"same ground projection and actor scale")
	check(is_equal_approx(scene.world.position.y,86.25),"opening anchor matches the approved specimen")
	for person in [scene.stage.brown,scene.stage.sibylla,scene.stage.haier]:
		check(is_equal_approx(person.sprite.global_scale.x,person.sprite.global_scale.y),"party artwork remains upright at native aspect ratio")
	check(scene.stage.furnishings.filter(func(item): return item.kind in ["well","barrels"]).all(func(item): return item.specimen_art),"courtyard uses approved well and barrel artwork")
	var clear_route=true
	for y in range(400,891,10):
		for x in [610,695]:
			if scene.stage.courtyard_dorm.grow(20).has_point(Vector2(x,y)): clear_route=false
			for footprint in scene.stage.decor_footprints:
				if footprint.grow(22).has_point(Vector2(x,y)): clear_route=false
	check(clear_route,"visitors skirt dormitory and all furnishings with body clearance")
	check(scene.stage.decor_footprints.size()>=9,"working court contains material storage, water supply and seating")
	var exits_clear=true
	var well_access_clear=true
	for footprint in scene.stage.decor_footprints:
		if footprint.intersects(Rect2(270,750,80,90)): exits_clear=false
		if footprint.intersects(Rect2(885,865,90,60)): well_access_clear=false
	check(exits_clear,"dormitory doorway has an unobstructed exit apron")
	check(well_access_clear,"well has a clear standing and bucket-handling area")
	var dorm_open=false
	for item in scene.stage.area.get_children():
		if item.get_script()==scene.stage.Portal and item!=scene.stage.door:
			dorm_open=item.open_fraction>0.5 and item.open_fraction<0.9
			check(item.HEIGHT*item.scale.y>=96,"domestic door has adult head clearance rather than a 73px dollhouse opening")
	check(dorm_open,"dormitory is visibly ajar rather than a closed-door backdrop")
	check(scene.stage.maids.is_empty(),"maids tend plants in the later corridor, not the crowded service courtyard")
	for i in range(30): scene.step(0.1)
	await photo(scene,"courtyard")
	await overview(scene,"courtyard_layout")
	var position=scene.stage.sibylla.position
	scene.set_paused(true);scene.step(20)
	check(scene.stage.sibylla.position==position,"pause freezes courtyard walking")
	scene.set_paused(false);scene.automatic=true
	var visited={};var pictures={};var duration=3.0
	for i in range(6500):
		visited[scene.line_index]=true
		var paragraph=scene.story.lines[scene.line_index].source_paragraph
		if scene.stage.location=="corridor" and scene.pending_hall>=0 and scene.stage.at_door and not pictures.has("corridor_arrived"):
			pictures["corridor_arrived"]=true
			check(scene.stage.haier.path.is_empty() and scene.stage.haier.visible and scene.stage.door.open_fraction>=1,"all three escorts reach the open hall threshold before the scene transition")
			await overview(scene,"corridor_arrived")
		if not pictures.has(paragraph) and scene.pending_hall<0:
			pictures[paragraph]=true
			if paragraph==67:
				# Allow the real fade-in to finish before inspecting/rendering it.
				# A successfully saved black transition frame is not a useful shot.
				for settle in range(8): scene.step(0.1)
				check(scene.stage.haier.visible,"silent Haier remains present past the dormitory")
				check(scene.stage.location=="corridor" and not scene.rain.visible,"after the outer court, the party enters a separate covered long passage")
				var wall=scene.stage.Authored.GALLERY_END_WALL
				var floor_rect=scene.stage.Authored.GALLERY_FLOOR
				check(wall.position.x>=floor_rect.position.x and wall.end.x==floor_rect.end.x and wall.position.y==floor_rect.position.y,"hall entrance is part of the same north wall and stays inside the gallery footprint")
				var gallery=scene.stage.Gallery
				var clear_gallery=true
				for footprint in scene.stage.decor_footprints:
					if footprint.grow(28).intersects(gallery.WALK_BAND): clear_gallery=false
				for maid in scene.stage.maids:
					if gallery.WALK_BAND.grow(28).has_point(maid.position): clear_gallery=false
				check(clear_gallery,"ornamental containers and working maids leave a continuous body-width reception route")
				check(gallery_routes_clear(scene.stage),"all three actual paths remain cardinal, on the floor and clear of plant supports and maids")
				var haier_region=scene.stage.haier.sprite.texture.get_image().get_region(Rect2i(scene.stage.haier.sprite.region_rect))
				check(haier_region.get_used_rect().has_area() and scene.stage.haier.sprite.texture.resource_path.contains("/haier/"),"Haier has her own visible umbrella-free walking model indoors")
				check(scene.stage.maids.size()==2 and scene.stage.maids[0].position.distance_to(scene.stage.maids[1].position)>400,"working maids are spaced across successive corridor bays")
				check(floor_rect.size.x>floor_rect.size.y*scene.stage.D*5.5,"long gallery runs horizontally so the arcade and its ground supports remain legible")
				check(not gallery.GARDEN.intersects(gallery.HALL_VOLUME),"ornamental garden and inhabited hall occupy separate non-overlapping ground footprints")
				var door_back=scene.stage.door.position-Vector2(0,80)
				check(gallery.HALL_VOLUME.has_point(door_back) and not gallery.GARDEN.has_point(door_back) and scene.stage.door.show_interior,"the hall doorway leads into the building volume and reveals indoor floor and panelling")
				var garden_props=scene.stage.furnishings.filter(func(p): return p.kind=="gallery_urn")
				check(garden_props.size()==2 and garden_props.all(func(p): return p.position.y<gallery.WALK_BAND.position.y-60 and p.get_script()==scene.stage.GalleryPlant),"authored ornamental shrubs use fitted stone urns in two distinct tending bays")
				check(gallery.BAYS.size()==4 and scene.stage.area.get_children().any(func(item): return item.get_script()==preload("res://scripts/arrival_corridor_front.gd")),"four recessed arcade bays and a low cutaway wall form one roofless-view building volume")
				check(scene.stage.door.open_fraction==0 and scene.stage.door_clock<0,"hall door stays closed while the visitors are still far down the gallery")
				check(not scene.stage.furnishings.any(func(p): return p.kind=="watering_can"),"rainy-day leaf tending does not require an unattended modern watering can")
				check(scene.stage.maids[0].pivot.transform.x.y>0.1,"working upper body bends at the pelvis while legs stay planted")
				check(not scene.stage.maids[0].get_meta("watching") and not scene.stage.maids[1].get_meta("watching"),"maids begin tending plants before visitors come alongside")
				await photo(scene,"corridor");await overview(scene,"corridor_layout")
				await gallery_resizes(scene)
				for j in range(57): scene.step(0.1)
				check(scene.stage.maids[0].look_facing==0,"maid turns towards the visitors when they pass directly in front of her")
				await photo(scene,"corridor_facing_party")
				for j in range(33): scene.step(0.1)
				check(scene.stage.maids[0].get_meta("watching") and not scene.stage.maids[1].get_meta("watching"),"nearer maid notices the passing party while the distant maid continues work")
				check(scene.stage.maids[0].look_facing==2 and scene.stage.maids[0].upper.region_rect.position.x==128,"maid follows visitors to the east instead of looking back to the empty west")
				var maid=scene.stage.maids[0]
				maid.advance(0,true,maid.position+Vector2(0,180))
				check(maid.look_facing==0 and maid.upper.region_rect.position.x==0,"maid faces the visitor standing directly south of her")
				scene.stage.advance(0)
				check(scene.camera.position.x>576 and scene.camera.position.y==360,"camera follows the horizontal passage without changing its ground perspective")
				await photo(scene,"corridor_passing")
				await overview(scene,"corridor_passing_layout")
				var saved_position=scene.stage.sibylla.position
				var saved_camera=scene.camera.position
				var saved_phase=scene.stage.maids[1].phase
				scene.set_paused(true);scene.step(2)
				check(scene.stage.sibylla.position==saved_position and scene.camera.position==saved_camera and scene.stage.maids[1].phase==saved_phase,"pause freezes the new gallery camera, walking and tending together")
				scene.set_paused(false)
				check(scene.stage.door.get_script()==scene.stage.Portal and scene.stage.door.HEIGHT+12<wall.size.y,"authored gallery portal fits entirely within its own far wall")
				var clipped_ok=true
				var portal=scene.stage.door
				for fraction in [0.0,0.5,1.0]:
					portal.open_fraction=fraction
					for side in [0,1]:
						var left=-portal.width/2 if side==0 else 0.0
						var right=left+portal.width/2
						var q=PackedVector2Array([portal.project(left,0,side),portal.project(right,0,side),portal.project(right,portal.HEIGHT,side),portal.project(left,portal.HEIGHT,side)])
						for face in portal.clipped(q):
							for vertex in face:
								if not Geometry2D.is_point_in_polygon(vertex,portal.opening()): clipped_ok=false
				check(clipped_ok,"closed, half-open and fully-open door leaves stay inside the same arch mask")
				portal.open_fraction=0.85;portal.queue_redraw()
				var cam_position=scene.camera.position;var cam_zoom=scene.camera.zoom
				scene.camera.position=scene.world.to_global(scene.stage.door.position)+Vector2(0,-80);scene.camera.zoom=Vector2(2.5,2.5)
				await overview(scene,"portal_open_detail")
				scene.camera.position=cam_position;scene.camera.zoom=cam_zoom;portal.open_fraction=0;portal.queue_redraw()
			if paragraph==70:
				check(scene.stage.location=="hall" and not scene.rain.visible,"hall is a separate sheltered scene")
				check(not scene.stage.haier.visible and scene.stage.haier_at_hall_door,"Haier stops outside the hall, not outside the castle")
				check(scene.sound.rain_attenuation<0.2,"exterior rain becomes quiet indoors")
				check(scene.stage.aubrey.visible and scene.stage.isabelle.position.x<scene.stage.aubrey.position.x,"lord and smaller sister seated at his right hand")
				check(scene.stage.seated_isabelle.visible and not scene.stage.isabelle.sprite.visible,"dedicated seated child replaces cropped standing model")
				var used=scene.stage.seated_isabelle.texture.get_image().get_used_rect()
				check(used.size.y==62 and used.size.x<=40,"chair and child retain compact native pixel scale")
				check(scene.stage.head_table.position==Vector2(640,480) and scene.stage.head_table.width==360,"main table keeps its original centered placement and width")
				var dais_shift: Vector2=scene.stage.dais_group.global_position-scene.stage.global_position
				check(dais_shift.is_equal_approx(Vector2(0,-28)),"dais has a real 28px screen elevation")
				var same_platform=true
				for item in [scene.stage.aubrey,scene.stage.isabelle,scene.stage.aubrey_chair,scene.stage.empty_child_chair,scene.stage.head_table]:
					if item.get_parent()!=scene.stage.dais_group: same_platform=false
				check(same_platform,"family, chairs and main table share the raised support plane")
				check(scene.stage.brown.get_parent()!=scene.stage.dais_group and scene.stage.sibylla.get_parent()!=scene.stage.dais_group,"visitors remain on the lower hall floor")
				check(scene.stage.Dais.step_end_y()<610,"descending stairs finish before the visitors' standing positions")
				check(scene.stage.brown.position-scene.stage.sibylla.position==Vector2(-65,-14),"Brown actually reaches Sibylla's left-front side, with only a small forward offset")
				check(scene.stage.Dais.FOOTPRINT.position.y==330,"raised floor's rear edge meets the elevated back wall and hearth")
				check(is_equal_approx(scene.stage.head_table.table_top_depth_px(),56*scene.stage.D),"table's 56-unit ground depth uses the floor's projection")
				check(is_equal_approx(scene.stage.head_table.table_front_height_px()+scene.stage.head_table.table_top_depth_px(),scene.stage.head_table.height),"front and back of tabletop resolve to one horizontal plane")
				var matching_tables=scene.stage.dining_tables.size()==2
				for item in scene.stage.dining_tables:
					matching_tables=matching_tables and item.depth>item.width and is_equal_approx(item.height,scene.stage.head_table.table_front_height_px())
				check(matching_tables,"two lengthwise banquet tables share the head table's physical height")
				check(scene.stage.garden_gate.position==scene.stage.HallPlan.DOOR and scene.stage.garden_gate.open_fraction==1.0,"audience entrance uses the same south main door as lunch")
				check(scene.stage.isabelle.position.distance_to(scene.stage.aubrey.position)<=55,"sister's adjacent seat shortens the lift towards her brother")
				check(scene.stage.aubrey_chair.position.y<scene.stage.aubrey.position.y,"lord's chair back renders behind his body")
				var supported=0
				var surfaces_valid=true
				var hearth_on_wall=false
				var cupboard_at_service_end=false
				var hearth_left=1000.0
				var column_right=0.0
				for item in scene.stage.furnishings:
					if item.has_meta("support_top"):
						supported+=1
						var support=item.get_parent()
						var contact: Vector2=item.get_meta("support_contact")
						var expected: Vector2=support.to_global(contact)-Vector2(0,item.get_meta("support_top"))
						var depth: float=support.depth if support in scene.stage.dining_tables else (support.TABLE_GROUND_DEPTH if support==scene.stage.head_table else 16.0)
						var margin=35 if item.kind=="tableware" else 15
						if item.global_position.distance_to(expected)>0.08 or absf(contact.y)>depth or absf(contact.x)+margin>item.get_meta("support_width")/2: surfaces_valid=false
						if item.get_parent()==scene.stage.area: surfaces_valid=false
					if item.kind=="fireplace":
						hearth_on_wall=item.get_meta("wall_y",0)==330 and item.position.is_equal_approx(Vector2(322,348))
						hearth_left=item.position.x-58
					if item.kind=="column" and item.position.x<500: column_right=item.position.x+16
					if item.kind=="sideboard": cupboard_at_service_end=item.position.y>900
				check(supported==9 and surfaces_valid,"all dishes, jugs and candles are supported by furniture, within its usable top surface")
				check(hearth_on_wall,"hearth is against the north wall rather than standing in circulation space")
				check(hearth_left>column_right+12,"fireplace and left column have separate non-overlapping floor supports")
				check(cupboard_at_service_end,"serving cupboard belongs to the entrance/service end, away from the family dais")
				check(scene.stage.aubrey_hall_pose.texture.resource_path.ends_with("aubrey_wool.png") and not scene.stage.aubrey.sprite.visible,"hall uses its own dark wool costume while retaining the original actor")
				check(scene.stage.isabelle_hands.visible and scene.stage.isabelle_hands.get_child_count()==2,"both forearms rest above the table while torso stays behind it")
				var child_bottom=scene.stage.seated_isabelle.to_global(Vector2(32,used.end.y)).y
				var apron_bottom=scene.stage.head_table.global_position.y-scene.stage.head_table.table_front_height_px()+scene.stage.head_table.TABLE_SLAB
				print("SEATING MEASURE: child=",child_bottom," apron=",apron_bottom)
				check(child_bottom<apron_bottom and scene.stage.seated_isabelle.get_parent()==scene.stage.isabelle,"real seated lower body stays behind the projected tabletop, without a detached shoe layer")
				var relics=[]
				for item in scene.stage.furnishings:
					if item.kind in ["armour","sword"]: relics.append(item.kind)
				check(relics.size()==2 and "armour" in relics and "sword" in relics,"original heirloom sword and complete armour flank the founder portrait")
				var old_clock=scene.stage.clock
				var old_pose=scene.stage.seated_isabelle.position
				scene.set_paused(true);scene.step(2)
				check(scene.stage.clock==old_clock and scene.stage.seated_isabelle.position==old_pose,"pause freezes seated listening motion as well as walking")
				scene.set_paused(false)
				await photo(scene,"hall")
				await overview(scene,"hall_layout")
				await seating_detail(scene)
			if paragraph==78:
				check(scene.portrait_frame.visible and scene.portrait.texture.atlas.resource_path.ends_with("aubrey_cutout.png"),"Aubrey's own transparent portrait")
				await photo(scene,"aubrey")
			if paragraph==90:
				check(scene.stage.child_lap and scene.stage.isabelle.position.distance_to(scene.stage.aubrey.position)<50 and scene.stage.isabelle.z_index==1,"girl moves in front of her brother on the original embrace cue")
				check(is_equal_approx(scene.stage.isabelle.sprite.global_position.y-scene.stage.isabelle.global_position.y,-110),"picked-up child is lifted physically rather than sinking behind the enlarged tabletop")
				check(not scene.stage.seated_isabelle.visible and scene.stage.empty_child_chair.visible,"lifting child leaves empty chair at original table-side position")
				check(not scene.stage.isabelle_hands.visible and not scene.stage.seated_isabelle.visible,"lifting child hides all seated-only layers together")
				await photo(scene,"teaching")
			if paragraph==100:
				check(scene.portrait.texture.atlas.resource_path.ends_with("isabelle_cutout.png"),"Isabelle's own portrait on her only spoken reply")
				await photo(scene,"isabelle")
			if paragraph==103:
				check(scene.story.lines[scene.line_index].text=="奥布里将伊莎贝尔放回原位，拍了拍她的头。","return narration preserves the child and head-pat actions without repeating the next speaker")
				var same_line=scene.line_index
				scene.advance_dialogue();scene.advance_dialogue()
				check(scene.line_index==same_line and scene.stage.action_busy(),"rapid clicks cannot skip the return-child animation after shortening its narration")
			if paragraph==106:
				check(scene.story.lines[scene.line_index].text=="布朗直起身。" and scene.story.lines[scene.line_index].read_seconds<5,"Brown's retained movement uses a short reading interval instead of an empty speech-tag pause")
			if paragraph==104:
				check(not scene.stage.child_lap,"girl returns to her original seat before room arrangements")
				check(scene.stage.seated_isabelle.visible and scene.stage.isabelle.position.distance_to(scene.stage.CHILD_SEAT)<0.1,"returned child resumes seated pose in the same chair")
				check(scene.stage.isabelle_hands.visible and scene.stage.seated_isabelle.visible,"returning child restores the single seated body and supported arms")
			if paragraph==110: await photo(scene,"founder_portrait")
		scene.step(0.1);duration+=0.1
		if scene.completed: break
	check(visited.size()==45 and scene.completed,"automatic playback visits every cue and finishes the departure")
	check(scene.stage.haier_at_hall_door,"Haier continuity retained through the entire hall sequence")
	check(scene.effects.stone_steps>0,"courtyard and hall use stone footsteps")
	scene._process(2.0)
	check(not scene.closing and scene.end_panel.visible and scene.fade.color.a<0.01,"chapter ending stays visible without restarting courtyard through inherited gate handoff")
	print("ARRIVAL TIMING: ",duration)
	scene.sound.shutdown();scene.effects.shutdown();await create_timer(0.2).timeout
	scene.queue_free();await process_frame
	# Actual gate -> courtyard scene replacement, not just direct test loading.
	var gate=load("res://scenes/opening_gate.tscn").instantiate();root.add_child(gate);current_scene=gate
	await process_frame;gate.set_process(false);gate.sound.muted=true;gate.automatic=true
	for i in range(4000):
		gate.step(0.1)
		if gate.completed: break
	gate.set_process(true);await create_timer(1.8).timeout
	check(current_scene!=null and current_scene.scene_file_path.ends_with("opening_arrival.tscn"),"real gate handoff enters courtyard scene")
	var arrival=current_scene;arrival.set_process(false)
	check(arrival.automatic and arrival.sound.muted,"playback and volume settings survive gate handoff")
	arrival.sound.shutdown();arrival.effects.shutdown();await create_timer(0.2).timeout
	arrival.queue_free();await process_frame
	print("ARRIVAL RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
