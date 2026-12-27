extends SceneTree

var checks = 0
var failures = 0
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS: " if ok else "FAIL: ",label)
func _initialize(): run.call_deferred()
func run():
	var lab = load("res://scenes/duo_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.set_physics_process(false)
	lab.animated = true
	# 可选反证模式：恢复旧脚框时，偏轴穿行用例应失败。
	if "--legacy-footprint" in OS.get_cmdline_user_args():
		for actor in [lab.player,lab.sibylla]:
			actor.set_body_footprint(Vector2(20,12))
	# 隔离角色碰撞；方块遮挡与自动绕行由 duo_test 验证。
	for block in lab.blocks:
		block.collision_layer = 0
		block.collision_mask = 0
	var center = Vector2(300,160)
	for controlled in [0,1]:
		lab.set_controlled(controlled)
		var actor = lab.player if controlled == 0 else lab.sibylla
		var other = lab.sibylla if controlled == 0 else lab.player
		actor.set_physics_process(false)
		other.set_physics_process(false)
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			other.position = center
			actor.position = center - direction.normalized()*110
			await physics_frame
			var hit = actor.move_and_collide(direction.normalized()*220)
			check(hit != null and hit.get_collider() == other,"actor%s sweep %s blocked by partner" % [controlled,direction])
			check(other.position == center,"inactive partner not pushed %s %s" % [controlled,direction])
		# 旧20宽脚框漏过的偏轴路径：x相差30仍应挡住下半身。
		for offset in [-30,30]:
			other.position = center
			actor.position = center + Vector2(offset,100)
			await physics_frame
			var hit = actor.move_and_collide(Vector2(0,-200))
			check(hit != null and hit.get_collider() == other,"actor%s offset%s no body crossing" % [controlled,offset])
		# 实际物理帧连续移动，验证控制切换没有让另一人失去碰撞。
		other.position = center
		actor.position = center + Vector2(30,75)
		actor.demo_input = Vector2.UP
		actor.set_physics_process(true)
		for i in range(80): await physics_frame
		actor.demo_input = Vector2.ZERO
		actor.set_physics_process(false)
		check(actor.position.y >= center.y+31 and other.position == center,"actor%s live movement stops at lower body" % controlled)
		# 可以绕到角色侧外，不能用巨大整身碰撞堵住整个通道。
		actor.position = center + Vector2(70,75)
		await physics_frame
		check(actor.move_and_collide(Vector2(0,-150)) == null,"actor%s can walk around outside silhouette" % controlled)
	print("DUO COLLISION TEST: ",checks," checks, ",failures," failures")
	lab.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
