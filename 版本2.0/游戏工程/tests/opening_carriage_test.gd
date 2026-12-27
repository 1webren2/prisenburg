extends SceneTree
var checks=0
var failures=0
var visual=false

func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)

func photo(scene,name: String):
	if not visual: return
	if scene.dialogue.visible:
		scene.shown=scene.story.lines[scene.line_index].text.length()
		scene.body_label.visible_characters=-1
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/opening_"+name+".png")==OK,"render "+name)

func fresh_opening():
	var scene=load("res://scenes/opening_carriage.tscn").instantiate()
	root.add_child(scene);await process_frame
	scene.set_process(false);scene.sound.muted=true;scene.sound.update_mix()
	return scene

func dispose(scene):
	scene.sound.shutdown();await create_timer(0.2).timeout
	scene.queue_free();await process_frame

func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var scene=load("res://scenes/opening_carriage.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	check(scene.story.text_status=="author_confirmed_script","formal script is distinct from experimental text")
	check(scene.story.lines.size()==18,"complete carriage sequence has 18 author cues")
	check(scene.story.lines.filter(func(line): return line.kind=="narration").size()==10,"ten original narration cues restored")
	check(scene.story.lines.filter(func(line): return line.kind=="dialogue").size()==8,"eight original spoken lines retained")
	check(scene.story.lines.filter(func(line): return line.kind=="dialogue").all(func(line): return line.speaker in ["西比拉","布朗管家"]),"only Sibylla and Brown speak")
	check(scene.story.lines[3].kind=="dialogue" and scene.story.lines[4].kind=="narration" and scene.story.lines[5].kind=="dialogue","narration separates Brown's consecutive spoken lines")
	check(scene.story.lines.all(func(line): return line.post_pause>=1.0 and line.read_seconds>=5),"every cue has reading time and breathing room")
	check(scene.story.lines.all(func(line): return not line.has("choices")),"no invented first-day narrative choices")
	check(scene.world.scale==Vector2(1,preload("res://scripts/world_projection.gd").DEPTH),"same top-down ground projection as existing game")
	check(scene.coach.get_parent()==scene.world,"carriage stays in projected outside world")
	check(scene.rain.DROP_COUNT>100,"visible rain layer is present")
	check(scene.sound.music.stream.get_length()>30,"background music decodes")
	check(scene.sound.music.stream.get_length()>90 and not scene.sound.music.stream.loop,"full 93-second score plays once, not a five-second music loop")
	check(scene.sound.hooves.stream.get_length()>1,"horse foley decodes")
	check(scene.sound.rain_players[0].stream.get_length()>5,"rain recording decodes")
	check(not scene.sound.rain_players[0].stream.loop,"non-seamless rain not hard-looped")
	check(scene.sound.hooves.pitch_scale<1,"hoof playback slowed for muddy travel")
	check(scene.sound.music.playing and scene.sound.hooves.playing and scene.sound.rain_players[0].playing,"three sound layers started")
	var start=scene.distance
	scene.step(1)
	check(not scene.dialogue.visible and scene.distance>start,"opening establishes moving carriage and rain before text")
	scene.step(2)
	check(scene.distance>start,"carriage advances along road")
	check(scene.coach.phase>0,"horse and wheels use travelled distance")
	check(is_equal_approx(scene.camera.position.x,roundf(scene.coach.position.x+100)),"camera follows carriage from outside")
	check(scene.fade.color.a==0,"opening fade clears")
	scene.step(60)
	check(not scene.landscape.castle.visible,"castle cannot appear just because a slow reader waits sixty seconds")
	for phase in [0.0,0.26,0.51,0.76]:
		scene.coach.pace=20;scene.coach.phase=phase
		var rig=scene.coach.rig_geometry()
		var native=scene.coach.HORSE.get_image().get_region(Rect2i(rig.frame*64,85,64,85)).get_used_rect()
		var rendered_hoof=rig.horse_at.y+(native.end.y-1)*1.5
		check(absf(rendered_hoof-rig.ground)<=0.01,"horse toe and carriage sole share ground in phase "+str(phase))
		check(rig.far_shaft.x<rig.far_collar.x and rig.near_shaft.x<rig.near_collar.x,"both traces run forward from original shaft tips to collar")
		check(absf(rig.near_shaft.y-rig.near_collar.y)<7,"near trace follows horse flank instead of crossing below it")
	scene.show_line(0)
	scene.advance_dialogue()
	check(scene.line_index==0 and scene.body_label.visible_characters==-1,"first input completes current text instead of skipping it")
	scene.advance_dialogue()
	check(scene.line_index==1,"second input advances one line")
	scene.show_line(0)
	var input=InputEventKey.new();input.physical_keycode=KEY_SPACE;input.pressed=true
	Input.parse_input_event(input);await process_frame
	check(scene.line_index==0 and scene.shown==scene.story.lines[0].text.length(),"actual keyboard input reveals current text")
	input=InputEventKey.new();input.physical_keycode=KEY_SPACE;input.pressed=true;input.echo=true
	Input.parse_input_event(input);await process_frame
	check(scene.line_index==0,"held-key repeat cannot skip dialogue")
	var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
	# Inject through the real viewport input dispatcher in logical coords;
	# headless DisplayServer window coordinates are not the rendered viewport.
	mouse.position=scene.dialogue.global_position+Vector2(100,60)
	root.push_input(mouse,true);await process_frame
	check(scene.line_index==1,"actual click on dialogue advances exactly one line")
	scene.set_paused(true)
	start=scene.distance
	var text_time=scene.shown
	scene.step(5);scene.advance_dialogue()
	check(scene.distance==start and scene.shown==text_time and scene.line_index==1,"pause freezes carriage and dialogue")
	check(scene.rain.frozen and scene.sound.suspended,"pause includes rain and audio")
	scene.set_paused(false)
	check(not scene.rain.frozen and not scene.sound.suspended,"resume restores weather and audio")
	scene.sound.elapsed=5
	scene.sound.update_mix()
	check(scene.sound.music.volume_linear>0 and scene.sound.music.volume_linear<scene.sound.rain_players[0].volume_linear,"music stays beneath rain bed")
	scene.toggle_mute()
	check(scene.sound.music.volume_linear==0 and scene.sound.hooves.volume_linear==0 and scene.sound.rain_players[0].volume_linear==0,"mute affects all layers")
	scene.toggle_mute();scene.sound.set_level("music",0)
	check(scene.sound.music.volume_linear==0 and scene.sound.rain_players[0].volume_linear>0,"music can be muted independently")
	scene.sound.set_level("music",0.4)
	scene.sound.music.seek(12.0)
	scene.show_line(1);scene.show_line(2)
	check(scene.sound.music.get_playback_position()>=11.9,"changing narration/dialogue does not restart music")
	scene.sound.music.stop();scene.sound._process(0.1)
	check(not scene.sound.music.playing,"finished score is not automatically restarted")
	scene.sound.music.play(12.0)
	# A real seek tests the overlap transition without waiting for a full recording.
	scene.sound.rain_players[0].seek(scene.sound.rain_players[0].stream.get_length()-1)
	scene.sound._process(0.1)
	check(scene.sound.fade_clock>=0 and scene.sound.rain_players[1].playing,"rain crossfade starts next actual player near recording end")
	scene.sound._process(2.1)
	check(scene.sound.active_rain==1 and scene.sound.fade_clock<0,"rain crossfade hands off cleanly")
	scene.show_line(3)
	check(scene.portrait_frame.visible and scene.portrait.texture.atlas.resource_path.ends_with("brown_cutout.png"),"Brown's existing portrait appears only on his speech")
	check(scene.portrait.texture.atlas.get_image().detect_alpha()!=Image.ALPHA_NONE,"Brown portrait has real transparent pixels")
	check(scene.portrait_frame.get_theme_stylebox("panel") is StyleBoxEmpty,"portrait host has no opaque background or border")
	await photo(scene,"brown_portrait")
	scene.show_line(7)
	check(scene.portrait_frame.visible and scene.portrait.texture.atlas.resource_path.ends_with("sibylla_cutout.png"),"Sibylla's existing portrait appears on her speech")
	check(scene.portrait.texture.atlas.get_image().detect_alpha()!=Image.ALPHA_NONE,"Sibylla portrait has real transparent pixels")
	await photo(scene,"sibylla_portrait")
	scene.toggle_portraits();check(not scene.portrait_frame.visible,"portraits can be switched off")
	scene.toggle_portraits();check(scene.portrait_frame.visible,"portrait toggle restores current speaker")
	var quiet=await fresh_opening()
	quiet.elapsed=3
	quiet.show_line(15);quiet.shown=quiet.story.lines[15].text.length();quiet.advance_dialogue()
	check(quiet.silence_remaining==10 and not quiet.dialogue.visible and not quiet.portrait_frame.visible,"background and preceding dialogue finish before the ten-second quiet interval")
	for i in range(50): quiet.advance_dialogue()
	check(quiet.silence_remaining==10 and quiet.line_index==15,"rapid clicks cannot consume the quiet interval")
	start=quiet.distance;quiet.step(5)
	check(quiet.distance>start and quiet.silence_remaining==5,"carriage and weather continue during the quiet interval")
	await photo(quiet,"window_silence")
	quiet.set_paused(true);quiet.step(30)
	check(quiet.silence_remaining==5,"pause does not consume quiet-interval time")
	quiet.set_paused(false);quiet.step(4.9)
	check(quiet.silence_remaining>0 and not quiet.dialogue.visible,"quiet interval remains blank until ten full seconds")
	quiet.step(0.1)
	check(quiet.line_index==16 and quiet.silence_remaining==0 and quiet.dialogue.visible,"castle description follows the quiet interval directly")
	quiet.show_line(15);quiet.shown=quiet.story.lines[15].text.length();quiet.advance_dialogue()
	check(quiet.line_index==16 and quiet.silence_remaining==0,"the same quiet-interval event cannot fire twice")
	check(quiet.story.lines[quiet.line_index].source_paragraph==23 and quiet.landscape.castle.visible,"no background exposition remains after the quiet interval; castle reveal starts immediately")
	await dispose(quiet)
	scene.distance=80;scene.coach.position.x=240;scene.show_line(0);scene.shown=scene.story.lines[0].text.length()
	scene.step(0.1)
	await photo(scene,"rain_road")
	scene.camera.zoom=Vector2(2,2)
	await photo(scene,"coach_alignment")
	scene.camera.zoom=Vector2.ONE
	scene.distance=1000;scene.coach.position.x=1160;scene.show_line(10);scene.step(0.1)
	scene.shown=scene.story.lines[10].text.length();scene.body_label.visible_characters=-1
	await photo(scene,"forest")
	scene.distance=1810;scene.coach.position.x=1970;scene.update_camera();scene.show_line(16)
	check(scene.landscape.castle.visible and scene.landscape.castle.modulate.a==0,"castle reveal begins exactly on its description cue")
	scene.step(2)
	check(scene.landscape.castle.modulate.a>0 and scene.landscape.castle.modulate.a<1,"castle emerges gradually through the rain")
	await photo(scene,"castle_emerging")
	scene.step(2);scene.show_line(17)
	check(scene.landscape.castle.modulate.a==1,"castle finishes emerging before arrival")
	var haier=scene.landscape.castle.haier
	check(haier.name=="HaierWaiting" and haier.sprite.texture.resource_path.ends_with("holding_umbrella_v1.png"),"Haier uses the dedicated one-hand umbrella pose at the gate")
	var holding_image=haier.sprite.texture.get_image()
	check(holding_image.get_size()==Vector2i(64,96) and holding_image.get_used_rect().size.y==66,"holding pose retains the approved child height and frame")
	scene.shown=scene.story.lines[17].text.length();scene.body_label.visible_characters=-1
	await photo(scene,"castle")
	var umbrella=scene.landscape.castle.haier.umbrella
	check(umbrella.scene_file_path.ends_with("rain_umbrella.tscn") and umbrella.CANOPY_WIDTH>=60,"Haier holds the independent reusable umbrella model")
	check(umbrella.CROWN.y<umbrella.GRIP.y,"canopy and shaft connect down to the hand grip")
	var hand_pixel=Vector2(32,92)+haier.HAND_GRIP
	check(haier.sprite.to_global(hand_pixel).distance_to(umbrella.to_global(umbrella.p(umbrella.GRIP)))<0.01,"umbrella shaft endpoint meets the actual sprite hand in world coordinates")
	var fist=holding_image.get_pixelv(Vector2i(hand_pixel))
	check(fist.a>0.9 and fist.r>0.5 and fist.r>fist.b*1.2,"shaft is registered inside a visible skin-tone fist, not empty space")
	check(umbrella.z_index>haier.sprite.z_index and umbrella.SHAFT_END.y<umbrella.GRIP.y,"side shaft remains visible over hair but stops before the gripping fingers")
	scene.camera.zoom=Vector2(3,3)
	scene.camera.position=scene.landscape.castle.haier.global_position+Vector2(0,-50)
	await photo(scene,"haier_umbrella")
	scene.camera.zoom=Vector2.ONE;scene.update_camera()
	scene.shown=scene.story.lines[17].text.length();scene.advance_dialogue()
	check(scene.finishing and not scene.completed,"last dialogue begins approach rather than jumping into old prototype")
	scene.step(100)
	check(scene.completed and scene.distance==scene.arrival_distance,"carriage stops before the event-staged gate without overshooting")
	check(not scene.dialogue.visible and not scene.end_panel.visible and scene.continuation_pending,"stopped carriage continues into the formal gate scene without a premature end card")
	check(not scene.sound.moving and scene.coach.pace>=0,"hooves stop when carriage stops")
	await photo(scene,"arrival")
	for mode in ["fast","slow"]:
		var sample=await fresh_opening()
		sample.elapsed=3
		if mode=="fast":
			# Rush every cue before the window break, then finish the mandatory wait.
			for i in range(16):
				sample.shown=sample.story.lines[sample.line_index].text.length();sample.advance_dialogue()
			sample.step(10)
			while sample.line_index<16:
				sample.shown=sample.story.lines[sample.line_index].text.length();sample.advance_dialogue()
		else:
			sample.distance=1680;sample.coach.position.x=1840;sample.update_camera();sample.show_line(16)
		var gate_x=sample.landscape.castle.global_position.x-sample.camera.position.x+root.get_visible_rect().size.x/2
		check(sample.landscape.castle.visible and gate_x>150 and gate_x<root.get_visible_rect().size.x-100,"castle is in frame on its cue for "+mode+" reading")
		var anchor=sample.landscape.castle.position.x
		sample.step(0.25);sample.show_line(16)
		check(sample.landscape.castle.position.x==anchor and sample.landscape.reveal_time>0,"re-entering castle cue does not restart or relocate reveal")
		sample.shown=sample.story.lines[16].text.length();sample.advance_dialogue()
		sample.shown=sample.story.lines[17].text.length();sample.advance_dialogue()
		check(not sample.completed,"fast final clicks cannot cut off castle appearance")
		for i in range(100):
			sample.step(0.1)
			if sample.completed: break
		check(sample.completed and sample.landscape.reveal_time>=4,"arrival waits until castle reveal is visible and vehicle reaches its stop")
		await dispose(sample)
	var automatic_scene=await fresh_opening()
	automatic_scene.toggle_auto()
	var visited={}
	var duration=0.0
	for i in range(1600):
		visited[automatic_scene.line_index]=true
		automatic_scene.step(0.1)
		duration+=0.1
		if automatic_scene.completed: break
	check(visited.size()==18 and automatic_scene.completed,"automatic playback presents all narration and dialogue and reaches castle")
	check(duration>=130 and duration<155,"automatic opening includes reading time and a full ten-second quiet interval")
	print("TIMING: automatic opening ",duration," seconds")
	await dispose(automatic_scene)
	scene.sound.shutdown()
	await create_timer(0.2).timeout # Let the audio thread consume decoder stop commands.
	scene.queue_free();await create_timer(0.2).timeout
	print("OPENING RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
