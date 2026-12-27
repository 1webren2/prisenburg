extends "res://scripts/study_room.gd"

const LoopState = preload("res://scripts/study_loop_state.gd")
const SAVE_PATH = "user://study_records_experiment_v2.json"
const LEGACY_SAVE_PATH = "user://study_records_experiment_v1.json"
var quest = LoopState.new()
var panel: PanelContainer
var body: Label
var text_scroll: ScrollContainer
var buttons: VBoxContainer
var objective_label: Label
var activity_label: Label
var dialog_key = ""
var dialog_open = false
var marker: Label
var shelf_labels: Array = []

func _ready():
	super._ready()
	get_window().title = "普里森堡 2.0 · 书房调查试验 v2（非正式剧情）"
	sync_npc()

func build_ui():
	super.build_ui()
	# 保留原地图入口；这个独立入口只验证玩法。
	var layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var banner = ColorRect.new()
	banner.position = Vector2(24,50)
	banner.size = Vector2(1100,72)
	banner.color = Color("10171ff2")
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(banner)
	label(layer,LoopState.CONTENT.data.notice,Vector2(34,52),13,Color("d9ad76"))
	objective_label = label(layer,"",Vector2(34,76),18)
	activity_label = label(layer,"",Vector2(34,102),12,Color("b6b6af"))
	panel = PanelContainer.new()
	panel.position = Vector2(126,440)
	panel.custom_minimum_size = Vector2(900,180)
	panel.add_theme_font_override("font",font)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("121b25")
	style.border_color = Color("a68b59")
	style.set_border_width_all(2)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel",style)
	layer.add_child(panel)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	panel.add_child(layout)
	var tag = Label.new()
	tag.text = "试验对白 · 不计入正式剧情"
	tag.add_theme_font_size_override("font_size",13)
	tag.modulate = Color("d9ad76")
	layout.add_child(tag)
	body = Label.new()
	body.custom_minimum_size.x = 830
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size",19)
	text_scroll = ScrollContainer.new()
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(text_scroll)
	text_scroll.add_child(body)
	buttons = VBoxContainer.new()
	layout.add_child(buttons)
	panel.hide()
	marker = label(world,"◆",Vector2.ZERO,16,Color("f1ce7e"))
	marker.scale = Vector2(1,1/DEPTH)
	marker.z_index = 8
	for i in range(3):
		var shelf_tag = label(world,["A-01","B-02","C-03"][i],Vector2(122+i*100,306),13,Color("eddbac"))
		shelf_tag.scale = Vector2(1,1/DEPTH)
		shelf_tag.z_index = 8
		shelf_labels.append(shelf_tag)
	# 原控制提示在此入口覆盖；原对照地图的控制不受影响。
	var help = ColorRect.new()
	help.position = Vector2(24,670)
	help.size = Vector2(1100,28)
	help.color = Color("091017")
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(help)
	label(layer,"WASD 移动   E 交互   J 调查记录   对话 1/2 选择 · Enter/E 继续   F5 保存   F9 读档   F6 重试",Vector2(34,674),14)

func update_actors():
	super.update_actors()
	if sibylla:
		sibylla.demo_input = Vector2.ZERO
		sibylla.set_physics_process(false)
	if dialog_open:
		player.control_enabled = false
		player.set_physics_process(false)
		player.velocity = Vector2.ZERO

func sync_npc():
	update_actors()

func _physics_process(delta):
	super._physics_process(delta)
	if not sibylla or location != "study" or dialog_open or transitioning: return
	var distance = sibylla.position.distance_to(quest.npc_position())
	sibylla.demo_input = sibylla.position.direction_to(quest.npc_position()) if distance > 3 else Vector2.ZERO
	sibylla.set_physics_process(distance > 3)
	if distance <= 3:
		sibylla.frame = sibylla.idle_frame()
		sibylla.moving = false
		sibylla.update_frame()

func nearest_interaction() -> String:
	if dialog_open or transitioning: return ""
	var found = super.nearest_interaction()
	if location == "study" and player.position.distance_to(sibylla.position) < 100:
		var other_distance = INF
		if found != "" and found != "door": other_distance = player.position.distance_to(area.props[found].position)
		if player.position.distance_to(sibylla.position) < other_distance: return "sibylla"
	return found

func interact():
	if dialog_open: return
	var target = nearest_interaction()
	if target == "door":
		super.interact()
	elif not target.is_empty():
		if target == "desk" and quest.stage == "chosen" and quest.approach == "together" and sibylla.position.distance_to(quest.npc_position()) > 3:
			show_dialog("npc_arriving")
			return
		show_dialog(quest.interact(target))

func dialog_text(key: String) -> String:
	return (LoopState.CONTENT.data.journal_title+"\n"+quest.journal()) if key == "journal" else LoopState.CONTENT.data[key]

func show_dialog(key: String):
	dialog_key = key
	dialog_open = true
	message.text = ""
	body.text = dialog_text(key)
	text_scroll.scroll_vertical = 0
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	if key in ["npc_offer","restart_offer"]:
		for i in range(2):
			var button = Button.new()
			button.text = "%d · %s" % [i+1,LoopState.CONTENT.data["choices" if key == "npc_offer" else "restart_choices"][i]]
			if key == "npc_offer": button.pressed.connect(choose_approach.bind("together" if i == 0 else "solo"))
			elif i == 0: button.pressed.connect(restart_experiment)
			else: button.pressed.connect(close_dialog)
			buttons.add_child(button)
	else:
		var button = Button.new()
		button.text = "继续  [E / Enter / Esc]"
		button.pressed.connect(close_dialog)
		buttons.add_child(button)
	panel.show()
	update_actors()
	fit_dialog.call_deferred()

func fit_dialog():
	await get_tree().process_frame
	if not dialog_open: return
	text_scroll.custom_minimum_size.y = clampf(body.get_combined_minimum_size().y,45,310)
	panel.reset_size()
	panel.position.y = minf(440,620-panel.size.y)

func choose_approach(value: String):
	if dialog_key != "npc_offer" or not quest.choose(value): return
	show_dialog("chosen_"+value)

func close_dialog():
	dialog_open = false
	dialog_key = ""
	panel.hide()
	sync_npc()

func restart_experiment():
	if dialog_key != "restart_offer": return
	quest = LoopState.new()
	dialog_open = false
	dialog_key = ""
	panel.hide()
	super.reset_positions()
	sync_npc()
	message.text = "已重新开始；磁盘试验存档未改变。"

func _unhandled_key_input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	if dialog_open:
		if dialog_key in ["npc_offer","restart_offer"]:
			if event.physical_keycode == KEY_1:
				if dialog_key == "npc_offer": choose_approach("together")
				else: restart_experiment()
			elif event.physical_keycode == KEY_2:
				if dialog_key == "npc_offer": choose_approach("solo")
				else: close_dialog()
			elif event.physical_keycode == KEY_ESCAPE: close_dialog()
		elif event.physical_keycode in [KEY_E,KEY_ENTER,KEY_ESCAPE] or (dialog_key == "journal" and event.physical_keycode == KEY_J): close_dialog()
		get_viewport().set_input_as_handled()
		return
	if transitioning or area.door.busy: return
	match event.physical_keycode:
		KEY_E: interact()
		KEY_F5: save_progress()
		KEY_F9: load_progress()
		KEY_F6: show_dialog("restart_offer")
		KEY_J: show_dialog("journal")
		KEY_F2:
			guides = not guides
			update_actors()

func _process(delta):
	super._process(delta)
	if not objective_label: return
	objective_label.text = "目标："+quest.objective()
	var activity = quest.activity()
	if location == "study" and sibylla.position.distance_to(quest.npc_position()) > 3: activity = "前往书桌（遇到挡路会等待）"
	activity_label.text = "时间：%s  ·  西比拉：%s  ·  随身记录：%s" % [quest.period(),activity,"B-02 清单" if quest.stage in ["collected","chosen"] else "无"]
	status.text = "玩法试验 / "+("书房" if location == "study" else "走廊")
	if dialog_open: prompt.text = "先完成当前对话；Esc 可暂时离开。"
	elif nearest_interaction() == "sibylla": prompt.text = "E · 与西比拉交谈"
	var target = "desk" if quest.stage in ["start","chosen"] else "sibylla"
	# 调查阶段不给正确书柜开导航；玩家用可见编号与已记录线索判断。
	marker.visible = location == "study" and not dialog_open and quest.stage not in ["noticed","complete"]
	for tag in shelf_labels: tag.visible = location == "study"
	if marker.visible:
		marker.position = (sibylla.position if target == "sibylla" else area.props[target].position)+Vector2(-8,-145)

func snapshot() -> Dictionary:
	return {"version":LoopState.VERSION,"experiment":LoopState.ID,"quest":quest.serialize(),"location":location,"position":[player.position.x,player.position.y],"npc_position":[sibylla.position.x,sibylla.position.y],"npc_facing":sibylla.facing,"facing":player.facing,"costume":costume,"door_open":door_open}

func valid_point(value: Variant) -> bool:
	if not value is Array or value.size() != 2: return false
	for n in value:
		if not (n is float or n is int) or not is_finite(float(n)): return false
	return true

func unoccupied(point: Vector2,map) -> bool:
	var feet = Rect2(point+Vector2(0,-6)-Vector2(28,16),Vector2(56,32)).grow(-0.2)
	for prop in map.props.values():
		if prop.footprint != Vector2.ZERO and feet.intersects(Rect2(prop.position-Vector2(prop.footprint.x/2,prop.footprint.y),prop.footprint)): return false
	for wall in map.walls:
		var size = wall.get_child(0).shape.size
		if feet.intersects(Rect2(wall.position-size/2,size)): return false
	# 门槛和门扇范围内不保存，避免恢复到开合中的位置。
	if feet.intersects(map.door_rect().grow(18)): return false
	return true

func normalize_snapshot(value: Variant) -> Variant:
	if not value is Dictionary: return null
	var data = value.duplicate(true)
	if data.get("version") == 1 and data.get("experiment") == LoopState.ID:
		var old = LoopState.new()
		if not old.restore_legacy(data.get("quest")): return null
		data.version = LoopState.VERSION
		data.quest = old.serialize()
	return data

func valid_snapshot(value: Variant) -> bool:
	var data = normalize_snapshot(value)
	if not data is Dictionary or data.get("version") != LoopState.VERSION or data.get("experiment") != LoopState.ID: return false
	var state = LoopState.new()
	if not state.restore(data.get("quest")): return false
	if not area_scenes().has(data.get("location")) or not data.get("door_open") is bool: return false
	for field in ["costume","facing","npc_facing"]:
		if not (data.get(field) is int or data.get(field) is float): return false
		var n = float(data[field])
		if not is_finite(n) or n != floorf(n) or n < 0 or n > (2 if field == "costume" else 3): return false
	var at = data.get("position")
	var npc = data.get("npc_position")
	if not valid_point(at) or not valid_point(npc): return false
	var point = Vector2(at[0],at[1])
	var npc_point = Vector2(npc[0],npc[1])
	var bounds = Rect2(76,390,904,306) if data.location == "corridor" else Rect2(76,204,904,440)
	if not bounds.has_point(point) or not Rect2(76,204,904,440).has_point(npc_point): return false
	# 临时构造目标地图，只用于校验，不改变当前游戏；避免读档进家具/角色。
	var candidate = area_scenes()[data.location].instantiate()
	add_child(candidate)
	var feet = Rect2(point+Vector2(0,-6)-Vector2(28,16),Vector2(56,32))
	var valid = unoccupied(point,candidate)
	if data.location == "study":
		if feet.intersects(Rect2(npc_point+Vector2(0,-6)-Vector2(28,16),Vector2(56,32)).grow(-0.2)): valid = false
	remove_child(candidate)
	candidate.queue_free()
	var study_map = area_scenes().study.instantiate()
	add_child(study_map)
	if not unoccupied(npc_point,study_map): valid = false
	remove_child(study_map)
	study_map.queue_free()
	return valid

func save_progress(path = SAVE_PATH) -> bool:
	if dialog_open or transitioning or area.door.busy: return false
	var data = snapshot()
	if not valid_snapshot(data):
		message.text = "请离开门槛或障碍物，再保存。"
		return false
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		message.text = "保存失败，原存档未改动。"
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK: return false
	# 保存前保留上一份；写入临时文件成功后再替换。
	if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path+".bak") != OK: return false
	if DirAccess.rename_absolute(path+".tmp",path) != OK:
		message.text = "保存失败，上一份存档仍保留。"
		return false
	message.text = "试验进度已保存（F9 继续）。"
	return true

func load_progress(path = SAVE_PATH) -> bool:
	if dialog_open or transitioning or area.door.busy: return false
	var legacy = false
	if path == SAVE_PATH and not FileAccess.file_exists(path) and FileAccess.file_exists(LEGACY_SAVE_PATH):
		path = LEGACY_SAVE_PATH
		legacy = true
	if not FileAccess.file_exists(path):
		message.text = "还没有试验存档，请先按 F5。"
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not valid_snapshot(data):
		message.text = "存档格式或位置无效，当前进度未改变。"
		return false
	data = normalize_snapshot(data)
	quest.restore(data.quest)
	actor_locations = [data.location,"study"]
	controlled = 0
	door_open = data.door_open
	load_area(data.location)
	player.position = Vector2(data.position[0],data.position[1])
	player.facing = int(data.facing)
	sibylla.position = Vector2(data.npc_position[0],data.npc_position[1])
	sibylla.facing = int(data.npc_facing)
	set_costume(int(data.costume))
	sync_npc()
	message.text = "已读取旧版试验进度；F5 另存新版，旧文件保留。" if legacy else "已恢复试验进度、人物活动与所在房间。"
	return true
