extends SceneTree
var checks=0
var failures=0
const Actor=preload("res://scripts/opening_gate_actor.gd")
func _initialize(): run.call_deferred()
func check(ok: bool,label: String):
	checks+=1
	if not ok: failures+=1
	print("PASS: " if ok else "FAIL: ",label)
func run():
	for hz in [20,60,144]:
		var actor=Actor.new();root.add_child(actor);actor.select_atlas("res://assets/characters/sibylla/walk_everyday_v7.png")
		actor.speed=64;actor.position=Vector2.ZERO;actor.walk_to([Vector2(640,0)])
		for i in range(hz): actor.advance_path(1.0/hz)
		check(absf(actor.position.x-64)<0.01,"one second travels 64 ground units at "+str(hz)+"Hz")
		check(minf(actor.gait_phase,1-actor.gait_phase)<0.001,"one full gait cycle per 64 units at "+str(hz)+"Hz")
		var phase=actor.gait_phase;actor.path.clear();actor.advance_path(1)
		check(actor.gait_phase==phase and not actor.moving and actor.frame==actor.idle_frame(),"stopping plants both feet without advancing animation")
		actor.face(0);check(actor.gait_order().size()==6,"existing six-phase vertical walk is retained")
		actor.queue_free();await process_frame
	var child=Actor.new();root.add_child(child);child.select_atlas("res://assets/characters/haier/walk_child_v4.png")
	check(child.cycle_distance()==56,"child stride is shorter without fast shuffling")
	child.queue_free();await process_frame
	print("GAIT RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
