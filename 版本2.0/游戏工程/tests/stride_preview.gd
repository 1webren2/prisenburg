extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var prefix="feet_preview" if "--feet-only" in OS.get_cmdline_user_args() else "stride_preview"
	if "--normal-feet" in OS.get_cmdline_user_args(): prefix="normal_feet_preview"
	if "--body-motion" in OS.get_cmdline_user_args(): prefix="body_motion_preview"
	if "--connected-ankles" in OS.get_cmdline_user_args(): prefix="connected_ankle_preview"
	if "--whole-stride" in OS.get_cmdline_user_args(): prefix="whole_stride_preview"
	if "--foot-tracks" in OS.get_cmdline_user_args(): prefix="foot_tracks_preview"
	if "--two-feet" in OS.get_cmdline_user_args(): prefix="two_feet_preview"
	root.size=Vector2i(512,360)
	root.content_scale_size=Vector2i(512,360)
	var stage=Node2D.new()
	root.add_child(stage)
	var bg=ColorRect.new()
	bg.size=Vector2(512,360); bg.color=Color("26363b"); stage.add_child(bg)
	var actors=[]
	for i in range(2):
		var plane=Node2D.new(); plane.scale=Vector2(2,1.3); stage.add_child(plane)
		var p=load("res://scripts/arrival_actor.gd").new(); plane.add_child(p)
		p.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
		p.set_physics_process(false); p.position=Vector2(78+i*100,210); p.facing=i; p.moving=true
		actors.append(p)
	for frame in range(6):
		for p in actors: p.frame=frame; p.update_frame()
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://artifacts/%s_%s.png"%[prefix,frame])
	stage.queue_free()
	await process_frame
	quit()
