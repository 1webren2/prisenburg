extends "res://scripts/study_gameplay.gd"

const CourseState = preload("res://scripts/course_state.gd")
const HuntState = preload("res://scripts/hunt_preparation.gd")
const HUNT_SAVE = "user://hunt_preparation_experiment_v4.json"
@export var hunting_enabled = false
var hunt = HuntState.new()
var supply_tag: Label
const COURSE_SAVE = "user://study_course_experiment_v3.json"
const CLASSROOM = preload("res://scenes/classroom_trial.tscn")
const COURSE_CORRIDOR = preload("res://scenes/course_corridor.tscn")
var course = CourseState.new()
var course_tags: Array = []

func _ready():
	super._ready()
	get_window().title = "普里森堡 2.0 · 书房—课程检查试验"
	if hunting_enabled: get_window().title = "普里森堡 2.0 · 出猎准备试验"

func area_scenes() -> Dictionary:
	return {"study":AREAS.study,"corridor":COURSE_CORRIDOR,"classroom":CLASSROOM}

func build_ui():
	super.build_ui()
	for spec in [["教室 · 课程检查",Vector2(180,70)],["书房",Vector2(722,70)],["便条 · E查看",Vector2(420,422)]]:
		var tag = label(world,spec[0],spec[1],17,Color("ead3a1"))
		tag.scale = Vector2(1,1/DEPTH)
		tag.z_index = 9
		course_tags.append(tag)
	if hunting_enabled:
		supply_tag = label(world,"物资柜 · E",Vector2(894,302),14,Color("ead3a1"))
		supply_tag.scale = Vector2(1,1/DEPTH)
		supply_tag.z_index = 9
	for spec in [["材料柜",Vector2(115,307)],["课程安排",Vector2(408,312)],["习作桌",Vector2(290,450)]]:
		var tag = label(world,spec[0],spec[1],14,Color("ead3a1"))
		tag.scale = Vector2(1,1/DEPTH)
		tag.z_index = 9
		course_tags.append(tag)

func load_area(value: String):
	super.load_area(value)
	if value == "corridor": area.course_door.set_open(course.door_open,false)
	if value == "classroom": area.door.set_open(course.door_open,false)
	if heading: heading.text = "普里森堡 / "+{"study":"书房","corridor":"走廊 · 书房与教室","classroom":"教室（试验布局）"}[value]

func nearest_interaction() -> String:
	if dialog_open or transitioning: return ""
	if hunting_enabled and hunt.stage != "locked" and location == "study" and player.position.distance_to(area.props.cabinet.position) < 100: return "prep_cabinet"
	if location == "corridor":
		if player.position.distance_to(Vector2(256,360)) < 110: return "course_door"
		if player.position.distance_to(Vector2(480,430)) < 100: return "notice"
	if location == "classroom":
		var nearest = ""
		var distance = 110.0
		for key in CourseState.EVIDENCE:
			var d = player.position.distance_to(area.props[key].position)
			if d < distance:
				distance = d
				nearest = key
		if player.position.distance_to(area.doorway) < distance: return "course_door"
		return nearest
	return super.nearest_interaction()

func set_course_door() -> bool:
	if quest.stage != "complete":
		show_dialog("locked")
		return false
	var door = area.course_door if location == "corridor" else area.door
	if door.busy or transitioning: return false
	if course.door_open:
		var feet = Rect2(player.position-Vector2(28,22),Vector2(56,32))
		if feet.intersects(Rect2(door.position-Vector2(96,10),Vector2(192,20)).grow(8)):
			message.text = "先离开教室门槛再关门。"
			return false
	course.door_open = not course.door_open
	door.set_open(course.door_open)
	return true

func interact():
	var target = nearest_interaction()
	if hunting_enabled and course.stage == "hunting_hook":
		hunt.activate()
		if target == "notice":
			show_dialog("hunt_route_offer" if hunt.stage == "available" else ("hunt_frozen" if hunt.stage == "complete" else ("hunt_confirm_offer" if hunt.stage == "ready" else "hunt_checklist")))
			return
		if target in ["desk","prep_cabinet"]:
			if hunt.stage == "complete": show_dialog("hunt_frozen")
			elif hunt.route == "": show_dialog("hunt_before_route")
			elif target == "desk":
				hunt.roster()
				show_dialog("hunt_roster")
			else: show_dialog("hunt_supply_offer")
			return
	if target == "course_door":
		set_course_door()
		return
	if target == "notice" or (location == "classroom" and target in CourseState.EVIDENCE):
		show_dialog(course.interact(target))
		return
	super.interact()

func dialog_text(key: String) -> String:
	if hunting_enabled:
		if key == "hunt_checklist": return hunt.checklist()
		if HuntState.CONTENT.data.has(key): return HuntState.CONTENT.data[key]
		if key == "journal": return super.dialog_text(key)+hunt.journal(course.choice) if hunt.stage != "locked" else super.dialog_text(key)
		if key in ["brown_prepared","brown_recorded"]: return super.dialog_text(key).replace("狩猎准备玩法将在后续小切片实现。","回便条处再按E，开始准备路线、人员与物资。")
	if key == "journal": return super.dialog_text(key)+course.journal()
	if CourseState.CONTENT.data.has(key): return CourseState.CONTENT.data[key]
	return super.dialog_text(key)

func show_dialog(key: String):
	super.show_dialog(key)
	if hunting_enabled and key in ["hunt_route_offer","hunt_supply_offer","hunt_confirm_offer","hunt_checklist"]:
		for child in buttons.get_children():
			buttons.remove_child(child)
			child.queue_free()
		var labels = HuntState.CONTENT.data.route_choices if key == "hunt_route_offer" else (HuntState.CONTENT.data.supply_choices if key == "hunt_supply_offer" else (HuntState.CONTENT.data.confirm_choices if key == "hunt_confirm_offer" else ["继续准备","重新选择路线"]))
		for i in range(2):
			var button = Button.new()
			button.text = "%s · %s" % [i+1,labels[i]]
			button.pressed.connect(hunt_action.bind(i))
			buttons.add_child(button)
		return
	if key != "course_offer": return
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	for i in range(2):
		var button = Button.new()
		button.text = "%s · %s" % [i+1,CourseState.CONTENT.data.course_choices[i]]
		button.pressed.connect(choose_course.bind("prepare" if i == 0 else "record"))
		buttons.add_child(button)

func choose_course(value: String):
	if dialog_key != "course_offer" or not course.choose(value): return
	show_dialog("chosen_"+value)

func _unhandled_key_input(event):
	if hunting_enabled and dialog_open and dialog_key in ["hunt_route_offer","hunt_supply_offer","hunt_confirm_offer","hunt_checklist"] and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1: hunt_action(0)
		elif event.physical_keycode == KEY_2: hunt_action(1)
		elif event.physical_keycode == KEY_ESCAPE: close_dialog()
		get_viewport().set_input_as_handled()
		return
	if dialog_open and dialog_key == "course_offer" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1: choose_course("prepare")
		elif event.physical_keycode == KEY_2: choose_course("record")
		elif event.physical_keycode == KEY_ESCAPE: close_dialog()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_key_input(event)

func hunt_action(index: int):
	match dialog_key:
		"hunt_route_offer":
			var value = "forest" if index == 0 else "road"
			if hunt.choose_route(value): show_dialog("route_"+value)
		"hunt_supply_offer":
			var value = "rope" if index == 0 else "ration"
			if hunt.take(value): show_dialog("supply_"+value)
		"hunt_confirm_offer":
			if index == 0 and hunt.confirm(): show_dialog("hunt_confirmed")
			elif index == 1: close_dialog()
		"hunt_checklist":
			if index == 1: show_dialog("hunt_route_offer")
			else: close_dialog()

func _physics_process(delta):
	super._physics_process(delta)
	if dialog_open or transitioning or not course.door_open: return
	if location == "corridor" and not area.course_door.busy and player.position.x > 194 and player.position.x < 318 and player.position.y < 348:
		travel_to("classroom")
	elif location == "classroom" and not area.door.busy and player.position.x > 690 and player.position.x < 814 and player.position.y > 674:
		travel_to("corridor")

func arrival_position(destination: String) -> Vector2:
	if destination == "classroom": return Vector2(752,600)
	if destination == "corridor" and location == "classroom": return Vector2(256,430)
	return super.arrival_position(destination)

func travel_to(destination: String):
	if destination == "classroom" and quest.stage != "complete": return
	await super.travel_to(destination)
	if destination == "classroom":
		course.enter()
		player.facing = 1
		player.update_frame()
		message.text = "进入教室：检查课程安排、材料与习作。"

func _process(delta):
	if quest.stage == "complete": course.activate()
	super._process(delta)
	if not objective_label: return
	for i in range(course_tags.size()): course_tags[i].visible = location == ("corridor" if i < 3 else "classroom")
	if location == "classroom":
		var alpha = 0.35 if absf(player.position.x-752) < 190 and player.position.y > 310 and player.position.y < 660 else 1.0
		area.door.modulate.a = alpha
		for key in ["pillar624","pillar880"]: area.props[key].modulate.a = alpha
	if quest.stage == "complete":
		objective_label.text = "目标："+course.objective()
		if course.stage in ["available","reviewed"] and location == "corridor" and not dialog_open:
			marker.visible = true
			marker.position = Vector2(248,200) if course.stage == "available" else Vector2(472,330)
		activity_label.text = "时间：午后 · 西比拉留在书房处理记录 · 课程材料："+("备用讲义随身携带" if course.spare else ("已齐" if course.choice == "prepare" and course.stage in ["reviewed","hunting_hook"] else "待检查/有缺口"))
	if not dialog_open:
		match nearest_interaction():
			"course_door": prompt.text = "E · "+("关教室门；走过门口换景" if course.door_open else "打开教室门")
			"notice": prompt.text = "E · 查看走廊便条"
	status.text = "玩法试验 / "+{"study":"书房","corridor":"走廊","classroom":"教室"}[location]
	if hunting_enabled:
		if course.stage == "hunting_hook": hunt.activate()
		if supply_tag: supply_tag.visible = location == "study" and hunt.stage != "locked"
		if hunt.stage != "locked":
			objective_label.text = "目标："+hunt.objective()
			activity_label.text = "路线：%s · 名单：%s · 物资：%s · 课程事务：%s" % [hunt.route_name(),"已核对" if hunt.crew else "未核对",hunt.item_name(),"已处理" if course.choice == "prepare" else "有缺口"]
			if not dialog_open and nearest_interaction() == "prep_cabinet": prompt.text = "E · 查看出行物资柜"
			marker.visible = not dialog_open and hunt.stage != "complete" and ((location == "corridor" and hunt.stage in ["available","ready"]) or (location == "study" and hunt.stage == "packing"))
			if marker.visible: marker.position = Vector2(472,330) if location == "corridor" else ((area.props.desk.position if not hunt.crew else area.props.cabinet.position)+Vector2(-8,-130))

func restart_experiment():
	if dialog_key == "restart_offer": hunt = HuntState.new()
	if dialog_key == "restart_offer": course = CourseState.new()
	super.restart_experiment()

func snapshot() -> Dictionary:
	var data = super.snapshot()
	data.course = course.serialize()
	if hunting_enabled: data.hunt = hunt.serialize()
	return data

func book_complete(data: Dictionary) -> bool:
	var book = data.get("quest")
	return book is Dictionary and book.get("stage") == "complete"

func normalize_snapshot(value: Variant) -> Variant:
	var data = super.normalize_snapshot(value)
	if data is Dictionary and not data.has("course"):
		var initial = CourseState.new()
		if book_complete(data): initial.activate()
		data.course = initial.serialize()
	if hunting_enabled and data is Dictionary and not data.has("hunt"):
		var initial = HuntState.new()
		var course_data = data.get("course")
		if course_data is Dictionary and course_data.get("stage") == "hunting_hook": initial.activate()
		data.hunt = initial.serialize()
	return data

func valid_snapshot(value: Variant) -> bool:
	var data = normalize_snapshot(value)
	if not data is Dictionary: return false
	var state = CourseState.new()
	if not state.restore(data.get("course")): return false
	if hunting_enabled:
		var prep = HuntState.new()
		if not prep.restore(data.get("hunt")): return false
		if state.stage != "hunting_hook" and prep.stage != "locked": return false
	if not book_complete(data) and state.stage != "locked": return false
	if data.get("location") == "classroom" and state.stage in ["locked","available"]: return false
	if not super.valid_snapshot(data): return false
	if data.location == "corridor":
		var feet = Rect2(Vector2(data.position[0],data.position[1])-Vector2(28,22),Vector2(56,32))
		if feet.intersects(Rect2(142,322,228,76)): return false
	return true

func save_progress(path = "") -> bool:
	if path.is_empty(): path = HUNT_SAVE if hunting_enabled else COURSE_SAVE
	if location == "corridor" and area.course_door.busy: return false
	return super.save_progress(path)

func load_progress(path = "") -> bool:
	if path.is_empty(): path = HUNT_SAVE if hunting_enabled else COURSE_SAVE
	if hunting_enabled and path == HUNT_SAVE and not FileAccess.file_exists(path):
		for old in [COURSE_SAVE,SAVE_PATH,LEGACY_SAVE_PATH]:
			if FileAccess.file_exists(old):
				path = old
				break
	if location == "corridor" and area.course_door.busy: return false
	if path == COURSE_SAVE and not FileAccess.file_exists(path):
		for old in [SAVE_PATH,LEGACY_SAVE_PATH]:
			if FileAccess.file_exists(old):
				path = old
				break
	if not FileAccess.file_exists(path): return super.load_progress(path)
	var data = normalize_snapshot(JSON.parse_string(FileAccess.get_file_as_string(path)))
	if not valid_snapshot(data):
		message.text = "课程存档无效，当前进度未改变。"
		return false
	# 先恢复课程门状态，基础读档再据此实例化对应房间。
	var previous = course.serialize()
	course.restore(data.course)
	if not super.load_progress(path):
		course.restore(previous)
		return false
	if hunting_enabled: hunt.restore(data.hunt)
	message.text = "已恢复课程检查与书房进度；旧试验文件保留。"
	return true
