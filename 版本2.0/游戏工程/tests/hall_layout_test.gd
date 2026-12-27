extends "res://tests/player_agency_test.gd"

# Enter through the service passage without replaying the morning.
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	s=load("res://scenes/player_chapter.tscn").instantiate()
	root.add_child(s)
	await process_frame
	s.set_process(false)
	s.sound.muted=true
	preload("res://scripts/debug/story_catalog.gd").fixture(s,"lunch_pickup","lunch_hall",{"first":"etiquette","method":"steps"})
	check(s.region=="lunch_hall","hall fixture")
	if failures:
		quit(1)
		return
	var hall=s.stage
	var player=hall.sibylla
	var dais:Rect2=hall.Dais.FOOTPRINT
	var left:=Vector2(dais.position.x,dais.end.y)
	check(absf(hall.to_global(left).y-hall.to_global(dais.end).y)<0.01,"level dais foot")
	check(absf(hall.dais_group.to_global(left).y-hall.dais_group.to_global(dais.end).y)<0.01,"level dais rim")
	check(is_zero_approx(hall.global_transform.y.x),"straight central aisle")
	var count=0
	for prop in hall.furnishings:
		if not prop.has_meta("support_top"):continue
		var contact=prop.get_meta("support_contact")
		var expected=prop.get_parent().to_global(contact)-Vector2(0,prop.get_meta("support_top"))
		check(prop.global_position.distance_to(expected)<0.1,prop.kind+" touches surface")
		count+=1
	check(count==9,"six place setting groups, two candlesticks and sideboard jugs")
	var center=(hall.dining_tables[0].position.x+hall.dining_tables[1].position.x)/2
	check(is_equal_approx(center,hall.HallPlan.AISLE_X),"paired tables face the central aisle")
	for x in [600,665]:
		check(not s.blocked(Vector2(x,800),player),"audience approach clear")
	check(s.blocked(Vector2(935,746),player) and s.blocked(Vector2(851,800),player),"wall and bench")
	check(s.blocked(Vector2(640,570),player),"raised steps")
	s.place_player(Vector2(1036,1106))
	walk(Vector2(892,1106))
	walk(Vector2(892,730))
	ticks(1.0)
	check(player.position.distance_to(Vector2(892,730))<6,"east passage from side entrance")
	await photo("hall_east")
	walk(Vector2(892,645))
	walk(Vector2(635,645))
	ticks(0.9)
	check(player.position.distance_to(Vector2(635,645))<6,"walk between dais and tables")
	await photo("hall_tables")
	walk(Vector2(635,1010))
	walk(hall.MEETING)
	ticks(0.5)
	check(player.position.distance_to(hall.MEETING)<6 and s.nearest_target()=="lunch_food","keyboard pickup")
	for point in [Vector2.ZERO,Vector2(-14,-9),Vector2(10,-14)]:
		check(s.props.hit(hall.to_local(hall.tray.to_global(point)))=="lunch_food","tray hit")
	s.props.request("lunch_food")
	check(s.mode!="free","meal conversation")
	read_all()
	check(s.phase=="lunch_outside" and not hall.tray.visible,"tray removed on pickup")
	print("Hall checks: ", checks, ", failures: ", failures)
	quit(failures)
