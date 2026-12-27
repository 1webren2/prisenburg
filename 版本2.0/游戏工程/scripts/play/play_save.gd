extends RefCounted
const ROOT="user://prisenburg_2/play/"
const PHASES=["room","knock","meet","escort3","escort2","home_record","record","return_book","home_prepare","prepare","sleep","dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"]
const LUNCH_REGIONS={
	"lunch_change":["corridor3","bedroom"], "lunch_down":["bedroom","corridor3","corridor2"],
	"lunch_pickup":["lunch_hall","laundry_room"], "lunch_outside":["lunch_hall","laundry_room"], "lunch_meal":["lunch_garden"],
	"lunch_return":["lunch_garden"], "lunch_done":["lunch_hall","laundry_room"]
}
const REGIONS=["bedroom","corridor3","corridor2","study_return","child_room","classroom","lunch_hall","lunch_garden","laundry_room"]
static func valid(d):
	if not d is Dictionary or d.get("version")!=1 or d.get("player")!="sibylla":return false
	if d.has("lesson_plan") and not preload("res://scripts/play/lesson_plan.gd").valid(d.lesson_plan):return false
	if (d.get("phase") not in PHASES and not LUNCH_REGIONS.has(d.get("phase"))) or d.get("region") not in REGIONS:return false
	if not d.get("facts") is Dictionary or not d.get("diary") is Array:return false
	for value in d.facts.values():
		if not value is bool:return false
	for key in d.facts:
		if key not in ["luggage","haier_arrived","clothes","summoned","book","book_packed","unpacked","written","returned","prepared","night_complete","teacher","child_ready","lesson","water","plants","water_can","plant_2_0","plant_2_1","plant_3_0","plant_3_1","demo_read","demo_bow"]:return false
	if d.facts.size()>40 or d.diary.size()>5:return false
	for id in d.diary:
		if id not in ["day1_195","day1_196","day1_197","day1_198","day1_199"]:return false
	var expected=["day1_195","day1_196","day1_197","day1_198","day1_199"]
	if not d.facts.get("luggage",false):expected.erase("day1_197")
	if d.facts.get("written",false) and d.diary!=expected and d.diary!=["day1_195","day1_196","day1_197","day1_198","day1_199"]:return false
	if d.facts.get("returned",false) and not (d.facts.get("written",false) and d.facts.get("book",false)):return false
	var allowed={
		"room":["bedroom"],"knock":["bedroom"],"meet":["bedroom","corridor3"],"escort3":["corridor3"],"escort2":["corridor2"],
		"help_child":["child_room","corridor3","bedroom"],"lead_child":["child_room","corridor3","bedroom"],
		"home_record":["corridor2","corridor3"],"record":["bedroom","corridor3","corridor2"],
		"return_book":["bedroom","corridor3","corridor2","study_return"],"home_prepare":["study_return","corridor2","corridor3"],
		"prepare":["bedroom","corridor3","corridor2"],"sleep":["bedroom","corridor3","corridor2"],"dress":["bedroom","corridor3","corridor2"],
		"wake":["bedroom","corridor3"],"wait_child":["bedroom","corridor3"]}
	var night=["bedroom","corridor3","corridor2","study_return"]
	if LUNCH_REGIONS.has(d.phase):
		if d.region not in LUNCH_REGIONS[d.phase]:return false
		for key in ["written","returned","prepared","teacher","child_ready","lesson"]:
			if not d.facts.get(key,false):return false
		if d.phase!="lunch_change" and d.get("outfit")!="servant":return false
	elif d.phase.begins_with("class_") or d.phase=="morning_done":
		if d.region!="classroom":return false
	elif d.region not in allowed.get(d.phase,night):return false
	var late=d.phase not in ["room","knock","meet"]
	if late and not d.facts.get("summoned",false):return false
	if d.phase not in ["room","knock","meet","escort3","escort2"] and not d.facts.get("book",false):return false
	if d.phase in ["return_book","home_prepare","prepare","sleep","dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"] and not d.facts.get("written",false):return false
	if d.phase in ["home_prepare","prepare","sleep","dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"] and not d.facts.get("returned",false):return false
	if d.phase in ["sleep","dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"] and not d.facts.get("prepared",false):return false
	if d.phase in ["help_child","lead_child","class_start","class_try","class_return","class_react","class_continue","class_pack","morning_done"] and not d.facts.get("teacher",false):return false
	if (d.phase.begins_with("class_") or d.phase=="morning_done") and not d.facts.get("child_ready",false):return false
	if not d.get("escort") is Array or d.escort.size()>8 or not d.get("guide") is Array or d.guide.size()!=2:return false
	for point in d.escort+[d.guide]:
		if not point is Array or point.size()!=2:return false
		for n in point:
			if not (n is float or n is int) or not is_finite(float(n)) or absf(float(n))>5000:return false
	if not d.get("position") is Array or d.position.size()!=2:return false
	for n in d.position:
		if not (n is float or n is int) or not is_finite(float(n)) or absf(float(n))>5000:return false
	if d.has("waiting_student"):
		if not d.waiting_student is Array or (not d.waiting_student.is_empty() and not valid_point(d.waiting_student)):return false
	for key in ["seated","exit_active"]:
		if d.has(key) and not d[key] is bool:return false
	if d.has("actors"):
		if not d.actors is Dictionary or d.actors.size()>3:return false
		for key in d.actors:
			if key not in ["haier","student","aubrey"]:return false
			var actor=d.actors[key]
			if not actor is Dictionary or not valid_point(actor.get("position")) or not actor.get("visible") is bool or not valid_facing(actor.get("facing")):return false
			if not actor.get("path") is Array or actor.path.size()>8:return false
			for point in actor.path:
				if not valid_point(point):return false
	var facing=d.get("facing")
	return (facing is int or facing is float) and is_finite(float(facing)) and float(facing)==floorf(float(facing)) and int(facing)>=0 and int(facing)<=3 and d.get("outfit") in ["everyday","vest","servant"]
static func valid_point(point):
	if not point is Array or point.size()!=2:return false
	for n in point:
		if not (n is float or n is int) or not is_finite(float(n)) or absf(float(n))>5000:return false
	return true
static func valid_facing(value):
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=0 and int(value)<=3
static func write(slot,data):
	if slot not in ["auto","preview","slot1","slot2","slot3"] or not valid(data):return false
	DirAccess.make_dir_recursive_absolute(storage_root())
	var path=storage_root()+slot+".json";var temp=path+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify(data));f.close()
	if not valid(JSON.parse_string(FileAccess.get_file_as_string(temp))):return false
	if FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path,path+".bak")!=OK:return false
	return DirAccess.rename_absolute(temp,path)==OK
static func read_slot(slot):
	if slot not in ["auto","preview","slot1","slot2","slot3"]:return null
	var directories=[storage_root()]
	# Earlier full-game launchers redirected APPDATA into the project.
	# A valid file in the shared directory always takes precedence.
	if OS.get_name()=="Windows" and storage_root()==ROOT and OS.has_environment("LOCALAPPDATA"):
		var default_appdata=OS.get_environment("LOCALAPPDATA").get_base_dir().path_join("Roaming")
		var actual_appdata=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
		if actual_appdata.nocasecmp_to(default_appdata.replace("\\","/").simplify_path())==0:
			directories.append("res://artifacts/opening_launch_appdata/Godot/app_userdata".path_join(ProjectSettings.get_setting("application/config/name")).path_join(ROOT.trim_prefix("user://")))
	for directory in directories:
		for suffix in [".json",".json.bak"]:
			var path=directory.path_join(slot+suffix)
			if FileAccess.file_exists(path):
				var parser=JSON.new()
				if parser.parse(FileAccess.get_file_as_string(path))==OK and valid(parser.data):return parser.data
	return null
static func storage_root():
	var loop=Engine.get_main_loop()
	return ROOT+"debug/" if loop is SceneTree and loop.root.has_meta("story_debug_session") else ROOT
