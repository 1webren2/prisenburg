extends SceneTree
var checks = 0
var failures = 0
var visual = false
func _initialize(): run.call_deferred()
func check(ok,title):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",title)
func settle():
	await physics_frame
	await physics_frame
func photo(route,name):
	if not visual: return
	route.update_camera()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/arrival_"+name+".png")==OK,"capture "+name)
func move_actor(route,at: Vector2,delta: Vector2):
	route.player.position = at
	await settle()
	return route.player.move_and_collide(delta*Vector2(1,preload("res://scripts/world_projection.gd").DEPTH))

func visible_height(actor) -> float:
	var image = actor.sprite.texture.get_image().get_region(actor.sprite.region_rect)
	return image.get_used_rect().size.y*actor.sprite.global_transform.y.length()
func run():
	visual = "--visual" in OS.get_cmdline_user_args()
	var route = load("res://scenes/arrival_route.tscn").instantiate()
	root.add_child(route)
	await settle()
	route.player.set_physics_process(false)
	check(route.location=="exterior" and route.TEXT_STATUS=="experimental_non_canon","isolated experimental route, no formal dialogue")
	check(route.world.y_sort_enabled and route.area.y_sort_enabled,"map and actors sort by foot depth")
	check(route.player.sprite.scale.is_equal_approx(Vector2(1,1/preload("res://scripts/world_projection.gd").DEPTH)),"actor uses one source pixel per screen pixel, without vertical squash")
	check(route.player.sprite.position.is_equal_approx(Vector2(-32,-92/preload("res://scripts/world_projection.gd").DEPTH)),"resized actor remains anchored at the original feet")
	check(route.player.footprint_size==Vector2(28,16) and route.player.body_shape.position==Vector2(0,-3),"collision footprint scales with the artwork")
	check(route.player.speed==40 and route.player.cycle_distance()==16,"speed and stride shrink together to preserve walking cadence")
	var adult_height = visible_height(route.player)
	var child_height = visible_height(route.actors[0])
	print("SCALE: Sibylla=",adult_height,"px, Haier=",child_height,"px, Brown=",visible_height(route.actors[1]),"px")
	check(adult_height>=72 and adult_height<=90,"adult reads at about 80 pixels against architecture")
	check(child_height<adult_height*0.9,"Haier remains visibly smaller than an adult")
	var brown_source_height = route.actors[1].sprite.texture.get_image().get_region(route.actors[1].sprite.region_rect).get_used_rect().size.y
	check(is_equal_approx(visible_height(route.actors[1]),brown_source_height) and visible_height(route.actors[1])>adult_height,"Brown's revised model is taller than Sibylla at the same drawing scale")
	check(88>adult_height and 88/adult_height<1.3,"ordinary dorm door clears a standing adult")
	check(192/adult_height>2 and 192/adult_height<2.7,"ceremonial main door is clearly taller than people")
	check(176/adult_height>1.9,"each facade storey is substantially taller than a person")
	for npc in route.actors:
		check(npc.sprite.scale.is_equal_approx(route.player.sprite.scale),"every map NPC shares the same drawing scale")
		npc.select_atlas(npc.custom_atlas)
		check(npc.speed==40 and npc.cycle_distance()==16,"reselecting an atlas does not accumulate scale or slowdowns")
	# Restore Brown/guard's independent idle art after atlas-reselection checks.
	route.actors[1].select_atlas("res://assets/characters/brown/walk_v2.png","res://assets/characters/brown/idle_v2.png")
	route.actors[2].select_atlas("res://assets/characters/generic_npcs_style_v2/gate_chain_walk.png","res://assets/characters/generic_npcs_style_v2/gate_chain_idle.png")
	check(route.actors.size()==3,"Haier, Brown and generic guard reused without replacing named cast")
	for actor in route.actors: check(not actor.control_enabled,"NPC does not respond to player movement")
	check(route.actors[0].sprite.texture.resource_path.contains("haier"),"small maid uses child's own atlas")
	var debug_event = InputEventKey.new()
	debug_event.physical_keycode = KEY_F2
	debug_event.pressed = true
	route._unhandled_key_input(debug_event)
	await process_frame
	check(route.guides and route.player.show_feet and route.actors[0].show_feet,"F2 exposes scenery and actor footprints")
	route._unhandled_key_input(debug_event)
	await process_frame
	check(route.bridge.fraction==0 and not route.bridge.collider.disabled,"raised bridge blocks central ditch crossing")
	await photo(route,"forest")
	var body_hit = await move_actor(route,Vector2(1104,2420),Vector2(0,-200))
	check(body_hit!=null and body_hit.get_collider()==route.actors[1],"resized actor still collides with Brown instead of passing through him")
	body_hit = await move_actor(route,Vector2(720,2410),Vector2(0,-180))
	check(body_hit!=null and body_hit.get_collider()==route.actors[0],"resized child remains a solid actor")
	var hit = await move_actor(route,Vector2(896,2800),Vector2(0,-480))
	check(hit==null,"forest approach reaches bridge bank without scenery collision")
	route.player.position = Vector2(896,2290)
	await settle()
	check(route.nearest_interaction()=="bridge","bridge action available at near bank")
	await photo(route,"gate_closed")
	hit = route.player.move_and_collide(Vector2(0,-240*preload("res://scripts/world_projection.gd").DEPTH))
	check(hit!=null and hit.get_collider()==route.bridge,"raised bridge cannot be crossed")
	for x in [300,760,1040,1500]:
		hit = await move_actor(route,Vector2(x,2270),Vector2(0,-200))
		check(hit!=null,"ditch cannot be bypassed at x="+str(x))
	route.player.position = Vector2(896,2290)
	await settle()
	route.interact()
	check(route.bridge.busy and not route.bridge.collider.disabled,"lowering keeps collision until settled")
	await create_timer(0.4).timeout
	check(route.bridge.fraction>0 and route.bridge.fraction<1,"bridge has a visible intermediate angle")
	await photo(route,"gate_lowering")
	if route.bridge.busy: await route.bridge.settled
	await settle()
	check(route.bridge_lowered and route.bridge.collider.disabled,"settled bridge is walkable")
	hit = await move_actor(route,Vector2(896,2290),Vector2(0,-610))
	check(hit==null and route.player.position.y<1800,"entire bridge and gate center can be crossed")
	await photo(route,"gate_open")
	hit = await move_actor(route,Vector2(896,1680),Vector2(0,-730))
	check(hit==null,"courtyard has continuous approach past dorm to main building")
	hit = await move_actor(route,Vector2(1250,1750),Vector2(0,240))
	check(hit!=null,"curtain wall remains physical")
	hit = await move_actor(route,Vector2(492,1380),Vector2(0,-180))
	check(hit!=null,"dormitory footprint blocks movement")
	route.player.position = Vector2(896,1430)
	await settle()
	await photo(route,"courtyard")
	hit = await move_actor(route,Vector2(896,890),Vector2(0,-180))
	check(hit!=null and hit.get_collider()==route.hall_door,"closed main door blocks entry")
	check(route.location=="exterior","closed door does not teleport player")
	route.player.position = Vector2(896,850)
	await settle()
	route.interact()
	check(route.hall_open and route.hall_door.busy,"main door opens using visible hinged leaf animation")
	if route.hall_door.busy: await route.hall_door.settled
	await settle()
	check(route.hall_door.visible and route.hall_door.collider.disabled,"open door retains art and clears threshold")
	await photo(route,"main_entrance")
	hit = route.player.move_and_collide(Vector2(0,-120*preload("res://scripts/world_projection.gd").DEPTH))
	check(hit==null,"open main doorway admits adult footprint")
	await settle()
	check(route.location=="hall" and route.reached_hall,"crossing threshold loads separate hall")
	check(route.actors.is_empty(),"outside NPCs are unloaded inside hall")
	check(route.bridge_lowered and route.hall_open,"exterior state survives indoor transition")
	check(route.props.filter(func(p): return p.kind=="table").size()==5,"hall has long tables and raised end layout")
	for table in route.props.filter(func(p): return p.kind=="table"):
		check(table.height<=adult_height*0.75,"banquet table top no longer towers above the smaller adult")
	check(route.player.sprite.scale.is_equal_approx(Vector2(1,1/preload("res://scripts/world_projection.gd").DEPTH)),"entering hall preserves the actor's map scale")
	await photo(route,"hall")
	hit = await move_actor(route,Vector2(896,990),Vector2(0,-570))
	check(hit==null,"central hall aisle stays open")
	hit = await move_actor(route,Vector2(576,900),Vector2(0,-180))
	check(hit!=null,"hall table has physical footprint")
	route.player.position = Vector2(896,1010)
	await settle()
	route.interact()
	await settle()
	check(route.location=="exterior" and route.bridge_lowered,"return to same exterior, bridge state retained")
	check(route.hall_door.is_open,"main door state retained on return")
	check(route.player.position.y==860,"return spawn clears door leaves")
	check(route.actors[0].sprite.scale.is_equal_approx(route.player.sprite.scale),"recreated NPCs keep the same scale after returning outdoors")
	# Use the actual player loop and input actions for the complete open route.
	route.player.position = Vector2(896,2850)
	route.player.speed = 480
	route.player.set_physics_process(true)
	Input.action_press("move_up")
	for i in range(360):
		await physics_frame
		if route.location=="hall": break
	Input.action_release("move_up")
	await settle()
	route.player.set_physics_process(false)
	check(route.location=="hall","real movement input walks forest, bridge, gate, courtyard and hall threshold continuously")
	check(not route.player.moving,"releasing input ends walking animation")
	for file in ["castle.png","forest.png","horse.png","dirt.png","castlefloors_outside.png","treetop.png","trunk.png","CREDITS.md","forest-credits.txt","base-credits.txt","horse-README.txt"]:
		check(FileAccess.file_exists("res://assets/environment/arrival/"+file),"self-contained runtime asset/credit "+file)
	route.queue_free()
	await process_frame
	print("ARRIVAL RESULT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
