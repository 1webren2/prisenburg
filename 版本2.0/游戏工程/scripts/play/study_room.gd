extends "res://scripts/opening_study_stage.gd"
var footprints=[]
var corridor_backdrop
var corridor_pose: Node2D
func _exit_tree():
	if is_instance_valid(corridor_backdrop):corridor_backdrop.hide();corridor_backdrop.queue_free();corridor_backdrop=null
func keep_corridor(old):
	corridor_backdrop=old;shell.hide()
	transform=old.transform
	set_meta("ground_view",old.get_meta("ground_view"))
	corridor_pose=Node2D.new()
	old.sibylla.add_child(corridor_pose)
	get_meta("ground_view").stand_at_foot(corridor_pose)
	pose_s.reparent(corridor_pose,false);hand.reparent(corridor_pose,false)
	sibylla.queue_free();sibylla=old.sibylla;sibylla.reparent(self,true)
	haier.queue_free();haier=old.haier;haier.reparent(self,true)
	door.queue_free();door=old.doors[800];door.reparent(self,true)
func start(event):
	super.start(event)
	if event=="knock_study":
		sibylla.path.clear();haier.path.clear()
func enter_room():
	if is_instance_valid(corridor_backdrop):
		corridor_backdrop.queue_free();corridor_backdrop=null
		transform=Transform2D.IDENTITY
		remove_meta("ground_view")
		corridor_pose.scale=Vector2.ONE
		door.scale=Vector2.ONE
		sibylla.update_frame()
	shell.show()
	super.enter_room()
	# The initial conversation and the later free visit share the same props.
	# Keep their physical contacts identical without changing the old preview.
	preload("res://scripts/play/furniture_layout.gd").install(self,"study_return")
