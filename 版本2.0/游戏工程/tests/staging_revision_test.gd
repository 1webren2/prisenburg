extends "res://tests/furniture_collision_test.gd"
var pair_samples=0
var pair_distance_ok=true
var pair_walking=false
var pair_worst=0.0
func _initialize():
	super._initialize();result_label="STAGING"
func advance_time(delta):
	super.advance_time(delta)
	if s.mode=="scene" and "pair_phase" in s.stage and s.stage.pair_phase=="walk":
		pair_samples+=1
		pair_worst=maxf(pair_worst,s.stage.haier.position.distance_to(s.stage.sibylla.position+Vector2(40,-18)))
		pair_distance_ok=pair_distance_ok and s.stage.haier.position.distance_to(s.stage.sibylla.position+Vector2(40,-18))<4
		pair_walking=pair_walking or s.stage.haier.moving
func extra_checks():
	await super.extra_checks()
	check(pair_samples>10 and pair_distance_ok and pair_walking,"Sibylla leads Haier together with walking frames and a stable hand distance before both sit")
	setup("knock","bedroom",Vector2(750,550));var at=s.stage.sibylla.position;s.interact();ticks(1.4)
	check(s.stage.sibylla.position==at and not s.stage.performed.has("hear_haier"),"answering Haier preserves the player's door position without replaying a cupboard route")
	for i in range(3000):
		if s.stage.pair_phase=="walk":break
		advance_time(0.04);s.advance_dialogue()
	ticks(0.6);await furniture_photo("paired_walk");read_all()
	setup("escort3","corridor3",Vector2(820,540));s.stage.haier.position=Vector2(750,620);s.escort_waypoints=[Vector2(s.ESCORT_LANDING.x,620),s.ESCORT_LANDING];ticks(12)
	check(s.stage.haier.position.distance_to(s.ESCORT_LANDING)<7 and s.stage.sibylla.position==Vector2(820,540),"Haier waits beside the stairs while the player stays still")
	check(s.region=="corridor3","guide reaching stairs alone does not drag the player to the next floor")
	await furniture_photo("stairs_waiting")
	s.stage.sibylla.position=Vector2(175,730);ticks(1)
	check(s.region=="corridor2" and s.phase=="escort2","player enters the stairs before Haier continues downstairs")
	ticks(12);check(s.mode=="free" and s.stage.haier.position.distance_to(Vector2(855,550))<7,"Haier waits beside the study door without starting a scene")
	s.stage.sibylla.position=Vector2(800,540);at=s.stage.sibylla.position;s.interact();ticks(1.8)
	check(s.mode=="scene" and s.stage.sibylla.position==at,"pressing E knocks at the player's current spot instead of walking away and back")
	check(not str(s.story).contains("将门轻轻带上"),"formal study has no redundant close-door narration")
	read_all();check(s.phase=="home_record","silent exit actions still finish the study and deliver the next task")
