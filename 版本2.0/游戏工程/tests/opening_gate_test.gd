extends SceneTree

var checks=0
var failures=0
var visual=false
func _initialize(): run.call_deferred()
func check(value: bool,label: String):
	checks+=1
	if not value: failures+=1
	print("PASS: " if value else "FAIL: ",label)

func cue(scene,paragraph: int):
	scene.show_line(scene.story.lines.find_custom(func(line): return line.source_paragraph==paragraph))

func tick(scene,seconds: float):
	for i in range(roundi(seconds*20)): scene.step(0.05)

func silhouette_rect(person) -> Rect2:
	var image=person.sprite.texture.get_image()
	if person.sprite.region_enabled: image=image.get_region(Rect2i(person.sprite.region_rect))
	var used=image.get_used_rect()
	var a=person.sprite.to_global(Vector2(used.position))
	var b=person.sprite.to_global(Vector2(used.end))
	return Rect2(a,b-a)

func photo(scene,name: String):
	if not visual: return
	if scene.dialogue.visible:
		scene.shown=scene.story.lines[scene.line_index].text.length();scene.body_label.visible_characters=-1
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/gate_"+name+".png")==OK,"render "+name)

func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var scene=load("res://scenes/opening_gate.tscn").instantiate()
	root.add_child(scene);await process_frame
	scene.auto_continue_arrival=false;scene.set_process(false);scene.sound.muted=true;scene.sound.update_mix()
	check(scene.story.lines.size()==32 and scene.story.text_status=="author_confirmed_script","32 confirmed author cues, not prototype text")
	check(scene.story.lines.filter(func(line): return line.kind=="dialogue").size()==13,"13 original spoken cues")
	check(scene.story.lines.filter(func(line): return line.kind=="narration").size()==19,"19 separating narration cues")
	check(scene.story.lines.all(func(line): return not line.has("choices")),"no invented gate decisions")
	check(scene.world.scale==Vector2(1,preload("res://scripts/world_projection.gd").DEPTH),"gate retains the accepted top-down projection")
	check(scene.stage.get_children().any(func(item):return item.get_script()==preload("res://scripts/formal_gate_architecture.gd")),"formal gate scene uses the production architecture instead of the standalone reviewer")
	check(not scene.sound.music.playing and not scene.sound.moving,"road score does not restart and hoof mix stops after parking")
	check(scene.stage.john.visible and scene.stage.john.sprite.material is ShaderMaterial,"driver attends disembarkation with a local dark-skin palette variant")
	scene.advance_dialogue();scene.advance_dialogue()
	check(scene.line_index==0 and scene.stage.action_busy(),"fast clicks cannot skip the disembarkation")
	tick(scene,3)
	check(scene.stage.brown.moving and scene.stage.sibylla.moving,"both passengers use walking atlas frames while leaving the carriage")
	await photo(scene,"disembark")
	var paused_position=scene.stage.sibylla.position
	scene.set_paused(true);tick(scene,10)
	check(scene.stage.sibylla.position==paused_position and scene.rain.frozen and scene.sound.suspended and (not scene.impact.playing or scene.impact.stream_paused),"pause freezes actors, rain and any active effect audio")
	scene.set_paused(false);tick(scene,8)
	check(scene.stage.passengers_out and not scene.stage.brown.moving and not scene.stage.sibylla.moving,"passengers reach separate planted positions")
	check(scene.effects.mud_steps>0 and scene.effects.chain_starts==0,"walking from the coach plays mud steps without premature chain noise")
	check(scene.impact.stream.resource_path.ends_with("bridge_land.ogg"),"landing uses the selected CC0 wood recording instead of the old noise placeholder")
	check(scene.stage.brown.position.distance_to(scene.stage.sibylla.position)>45,"adult ground footprints remain separated")
	var silhouettes=[silhouette_rect(scene.stage.brown),silhouette_rect(scene.stage.sibylla),silhouette_rect(scene.stage.haier)]
	check(not silhouettes[0].intersects(silhouettes[1]) and not silhouettes[0].intersects(silhouettes[2]) and not silhouettes[1].intersects(silhouettes[2]),"waiting dialogue keeps three separate readable body silhouettes")
	check(not scene.stage.guard.visible and scene.stage.bridge.fraction==0,"no soldier or lowered bridge before their source cues")
	var disembark_time=scene.stage.disembark_clock
	scene.show_line(0);tick(scene,0.1)
	check(scene.stage.disembark_clock==disembark_time,"re-entering a source cue does not duplicate a completed action")
	cue(scene,28)
	check(scene.stage.brown.facing==2 and scene.stage.sibylla.facing==3,"arrival greeting opens the group toward each other rather than lining up their backs")
	check(scene.portrait_frame.visible and scene.portrait.texture.atlas.resource_path.ends_with("haier_cutout.png"),"Haier's own transparent portrait appears for her first greeting")
	check(scene.portrait.texture.atlas.get_image().detect_alpha()!=Image.ALPHA_NONE,"Haier portrait has real alpha")
	await photo(scene,"greeting")
	scene.shown=0;scene.body_label.visible_characters=0
	var greeting_index=scene.line_index
	var key=InputEventKey.new();key.physical_keycode=KEY_SPACE;key.pressed=true
	Input.parse_input_event(key);await process_frame
	check(scene.line_index==greeting_index and scene.shown==scene.story.lines[greeting_index].text.length(),"real space input reveals a gate line before advancing it")
	var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	click.position=scene.dialogue.global_position+Vector2(100,60)
	root.push_input(click,true);await process_frame
	check(scene.line_index==greeting_index+1,"real dialogue-box click advances exactly one gate cue")
	cue(scene,30)
	check(scene.stage.brown.facing==1 and scene.stage.sibylla.facing==1,"looking up at the gate intentionally changes both adults' attention")
	check(not scene.stage.guard.visible,"empty tower remains empty while Sibylla looks up")
	cue(scene,32)
	check(scene.stage.guard.visible,"mercenary appears only when the source says he leans out")
	cue(scene,33)
	check(not scene.portrait_frame.visible,"guard is not assigned somebody else's portrait")
	await photo(scene,"guard")
	cue(scene,37);tick(scene,0.1)
	check(not scene.stage.cloth.visible and scene.stage.cloth_mode=="offer" and scene.stage.cloth_owner=="brown","handkerchief receipt records Brown as owner without a floating prop")
	scene.shown=scene.story.lines[scene.line_index].text.length();scene.advance_dialogue()
	check(scene.story.lines[scene.line_index].source_paragraph==37,"rapid advance waits for the handkerchief receipt cue to finish")
	var offered_from=scene.stage.cloth.position;tick(scene,1)
	check(not scene.stage.cloth.visible and scene.stage.cloth.position==offered_from,"handkerchief stays stowed instead of flying between actors")
	cue(scene,38);await photo(scene,"handkerchief")
	cue(scene,41);tick(scene,1)
	check(scene.stage.cloth_mode=="return" and scene.stage.cloth_owner=="sibylla" and not scene.stage.cloth.visible,"returned handkerchief is stowed by Sibylla on its narration")
	cue(scene,43)
	check(not scene.stage.cloth.visible,"Sibylla puts the handkerchief away")
	cue(scene,46)
	check(scene.stage.sibylla.facing==3,"Sibylla turns toward Haier instead of facing away during the conversation")
	cue(scene,53)
	var haier=scene.stage.haier
	var before=haier.umbrella.to_global(haier.umbrella.p(haier.umbrella.GRIP))
	tick(scene,0.65)
	var hand=haier.sprite.to_global(Vector2(32,92)+haier.HAND_GRIP)
	var after=haier.umbrella.to_global(haier.umbrella.p(haier.umbrella.GRIP))
	check(scene.stage.tilt>0.2,"umbrella visibly tilts away from Brown on the frightened reaction")
	check(after.distance_to(hand)<0.01 and after.distance_to(before)<0.01,"tilting pivots around the fist, never lets the umbrella float away")
	await photo(scene,"umbrella_tilt")
	cue(scene,56);tick(scene,0.8)
	check(is_zero_approx(scene.stage.tilt),"umbrella returns to the held neutral pose during Haier's apology")
	cue(scene,58)
	var stationary_steps=scene.effects.steps
	tick(scene,20)
	check(scene.effects.steps==stationary_steps,"stationary dialogue never continues a looping footstep bed")
	check(scene.stage.bridge.fraction==0 and scene.stage.hit_count==0,"long or fast reading cannot lower the bridge before the final narration")
	cue(scene,59);tick(scene,1.4)
	check(scene.stage.bridge.fraction>0 and scene.stage.bridge.fraction<1,"bridge visibly rotates through intermediate positions")
	check(scene.effects.chain_starts==1,"chain winch starts once on the bridge-lowering cue")
	scene.shown=scene.story.lines[scene.line_index].text.length();scene.advance_dialogue()
	check(not scene.finishing and not scene.stage.crossing,"input cannot walk the party over a partly lowered bridge")
	await photo(scene,"bridge_lowering")
	var fraction=scene.stage.bridge.fraction
	scene.set_paused(true);tick(scene,10)
	check(scene.stage.bridge.fraction==fraction,"pause also freezes the bridge")
	scene.set_paused(false);tick(scene,1.5)
	check(scene.stage.bridge.fraction==1 and scene.stage.hit_count==1 and scene.impact_played,"bridge hits the ground once and plays its selected wooden impact")
	check(scene.impact.volume_linear==0,"mute includes the bridge impact")
	check(scene.effects.chain.volume_linear==0 and scene.effects.cloth.volume_linear==0,"mute includes chain and fabric effects")
	scene.toggle_mute()
	check(scene.impact.volume_linear>0,"effect audio follows the sound toggle")
	scene.toggle_mute()
	await photo(scene,"bridge_down")
	scene.advance_dialogue()
	check(scene.finishing and scene.stage.crossing and not scene.dialogue.visible,"finished gate narration releases the party to cross")
	tick(scene,4)
	check(scene.stage.brown.position.y<640 and scene.stage.sibylla.position.y<730,"Brown leads, Sibylla follows toward the open bridge")
	check(scene.stage.haier.position.y<640 and scene.stage.haier.escorting,"Haier walks across with the party instead of staying outside")
	check(scene.effects.wood_steps>0 and not scene.effects.chain.playing,"crossing changes footsteps to wood and stops the chain mechanism")
	check(absf(scene.stage.brown.position.y-scene.stage.sibylla.position.y)<15,"adults remain nearly abreast instead of leaving Sibylla trailing beyond the umbrella")
	var canopy_top=haier.umbrella.to_global(haier.umbrella.canopy(haier.umbrella.CROWN))
	var shaft_bottom=haier.umbrella.to_global(haier.umbrella.p(haier.umbrella.GRIP))
	check(absf(canopy_top.x-shaft_bottom.x)<0.01,"neutral canopy centre and handle share one vertical shaft axis")
	await photo(scene,"crossing")
	if visual:
		scene.camera.zoom=Vector2(3,3)
		scene.camera.position=haier.global_position+Vector2(0,-75)
		await photo(scene,"umbrella_formation")
		scene.camera.zoom=Vector2.ONE;scene.camera.position=Vector2(576,360)
	var both_sheltered=true
	for i in range(40):
		var centre=haier.position+Vector2(haier.current_grip.x,30)
		for person in [scene.stage.brown,scene.stage.sibylla]:
			if person.position.y>400:
				var radius=haier.umbrella.CANOPY_WIDTH*0.5*haier.umbrella.canopy_width_scale
				var relative=(person.position-centre)/Vector2(radius,radius)
				both_sheltered=both_sheltered and relative.length_squared()<1
		tick(scene,0.05)
	check(both_sheltered,"both adults stay within the shared umbrella ground footprint throughout the exposed crossing")
	check(scene.stage.haier.sprite.texture.resource_path.ends_with("umbrella_back_walk_v2.png") and scene.stage.haier.sprite.region_rect.position.y==0,"escort uses the dedicated forward-bent carrying arm and approved animated feet")
	var escort_grip=scene.stage.haier.sprite.to_global(Vector2(32,92)+scene.stage.haier.current_grip)
	check(escort_grip.distance_to(scene.stage.haier.umbrella.to_global(scene.stage.haier.umbrella.p(scene.stage.haier.umbrella.GRIP)))<0.01,"walking hand and umbrella remain attached")
	var walking_image=haier.sprite.texture.get_image().get_region(Rect2i(haier.sprite.region_rect))
	var hand_color=walking_image.get_pixelv(Vector2i(Vector2(32,92)+haier.current_grip))
	check(hand_color.a>0.5 and hand_color.r>0.5 and hand_color.r>hand_color.b,"walking grip registers to a visible hand rather than transparent padding")
	check(haier.current_grip.y<-30,"back-view umbrella grip is raised at chest height, not behind the hips")
	check(haier.umbrella.z_index<haier.sprite.z_index and not haier.umbrella.draw_canopy and haier.canopy_overlay.visible and not haier.canopy_overlay.draw_shaft,"torso hides the forward arm/shaft while the separate canopy remains above the party")
	var old_walk=load("res://assets/characters/haier/walk_child_v4.png").get_image()
	var new_walk=haier.sprite.texture.get_image()
	var feet_preserved=true
	for column in range(5):
		for y in range(78,96):
			for x in range(64):
				var original=old_walk.get_pixel(column*64+x,96+y)
				var held=new_walk.get_pixel(column*64+x,y)
				if original.a!=held.a or (original.a>0 and original!=held): feet_preserved=false
	check(feet_preserved,"all five approved hem and foot frames are preserved beneath the corrected carrying arm")
	var previous_frame=haier.walking_frame
	tick(scene,0.15)
	check(haier.walking_frame!=previous_frame,"Haier advances walking poses while accompanying the group")
	tick(scene,12)
	check(scene.completed and scene.stage.crossed and not scene.stage.brown.visible and not scene.stage.sibylla.visible and not scene.stage.haier.visible,"all three companions reach the doorway before the courtyard boundary")
	check(scene.effects.stone_steps>0,"footsteps change again to stone inside the gate passage")
	check(scene.stage.hit_count==1,"crossing does not replay the bridge impact")
	tick(scene,1)
	check(scene.end_panel.visible and scene.fade.color.a==1,"courtyard title appears after a complete gate crossing")
	await photo(scene,"courtyard_boundary")
	scene.sound.shutdown();scene.effects.shutdown()
	await create_timer(0.2).timeout
	scene.queue_free();await process_frame
	# A complete automatic run validates every cue and the action waits in order.
	var automatic_scene=load("res://scenes/opening_gate.tscn").instantiate()
	root.add_child(automatic_scene);await process_frame
	automatic_scene.auto_continue_arrival=false;automatic_scene.set_process(false);automatic_scene.automatic=true;automatic_scene.sound.muted=true
	var visited={};var duration=0.0
	for i in range(7000):
		visited[automatic_scene.line_index]=true
		automatic_scene.step(0.05);duration+=0.05
		if automatic_scene.completed: break
	check(visited.size()==32 and automatic_scene.completed,"automatic playback covers all 32 author cues and complete crossing")
	check(automatic_scene.stage.hit_count==1 and automatic_scene.stage.passengers_out,"automatic playback completes disembarkation and one bridge lowering")
	print("GATE TIMING: ",duration," seconds")
	automatic_scene.sound.shutdown();automatic_scene.effects.shutdown()
	await create_timer(0.2).timeout
	automatic_scene.queue_free();await process_frame
	print("GATE RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
