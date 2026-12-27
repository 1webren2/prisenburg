extends RefCounted
const SOURCES=[
	["马车入堡","res://data/opening_carriage.json","res://scenes/opening_carriage.tscn"],
	["城堡门前","res://data/opening_gate.json","res://scenes/opening_gate.tscn"],
	["庭院与大厅","res://data/opening_arrival.json","res://scenes/opening_arrival.tscn"],
	["海尔送衣","res://data/play/bedroom_visit.json","visit"],
	["首次书房交谈","res://data/play/study_visit.json","study"]]
const PHASES=["room","knock","meet","escort3","escort2","home_record","record","return_book","home_prepare","prepare","sleep","dress","wake","wait_child","help_child","lead_child","class_start","class_try","class_react","class_return","class_continue","class_pack","morning_done"]
const REGIONS=["bedroom","bedroom","bedroom","corridor3","corridor2","corridor2","bedroom","corridor2","corridor2","bedroom","bedroom","bedroom","corridor3","corridor3","child_room","corridor3","classroom","classroom","classroom","classroom","classroom","classroom","classroom"]
const TITLES=["初入房间／放行李","给海尔开门","出门与海尔会合","三楼跟随海尔","二楼书房门前","书房交谈后返回","书写第一夜日记","敲门归还厚本","归还后回房","前夜自主备课","备课后休息","第二天换装","叫醒伊莎贝尔","门外等待回应","帮助伊莎贝尔整理衣服","带伊莎贝尔去教室","开始前夜准备的课程","拒学前","门边争执与奥布里介入","伊莎贝尔返回座位","继续授课与父亲话题","午饭前收拾教具","收好教具后离开教室"]
static func build():
	var entries=[]
	for i in range(PHASES.size()):
		entries.append({"id":"phase/"+PHASES[i],"group":"自主行动与任务","title":TITLES[i],"type":"phase","phase":PHASES[i],"region":REGIONS[i],"text":"从此任务的可操作位置开始，前置状态自动准备。"})
	entries.append({"id":"planning","group":"最新修改直达","title":"前夜备课选择面板","type":"planning","phase":"prepare","region":"bedroom","text":"查看教典与旧注解，安排第一堂礼仪课的蜡版内容。"})
	var daily=[ ["knock","原走廊敲门，不换镜头","escort2","corridor2"],["stairs","走入楼梯自动换层","home_record","corridor2"],["journal","展开手记与坐姿书写","record","bedroom"],["sleep","躺卧休息与被子遮盖","sleep","bedroom"],["nightgown","晨起衬衣与穿裙状态","help_child","child_room"],["dressing","帮伊莎贝尔整理裙装","help_child","child_room"],["groom","镜前梳发与原文对话","help_child","child_room"],["follow","伊莎贝尔室内跟随","lead_child","child_room"] ]
	daily.append_array([["collect","写完后点击厚本收进背包","return_book","bedroom"],["return","点击书房桌面归还厚本","return_book","study_return"],["unpack","睡前收拾行李与清空床铺","sleep","bedroom"]])
	for item in daily:entries.append({"id":"daily/"+item[0],"group":"最新修改直达","title":item[1],"type":"daily","kind":item[0],"phase":item[2],"region":item[3],"text":"2026-11-27 本轮日常动作与场景衔接修正。"})
	for item in [["lunch_change","bedroom","午间 · 回房换女仆服"],["lunch_down","corridor2","午间 · 二楼下行楼梯"],["lunch_pickup","lunch_hall","午间 · 一楼大厅找海尔"],["lunch_outside","lunch_hall","午间 · 从大厅南主门去外院"],["lunch_meal","lunch_garden","午间 · 树荫下吃饭与小熊玩偶"]]:
		entries.append({"id":"phase/"+item[0],"group":"最新修改直达","title":item[2],"type":"phase","phase":item[0],"region":item[1],"text":"从这个环节开始操作，后续可继续游玩。"})
	entries.append({
		"id":"map/hall_stairs", "group":"最新修改直达", "title":"一楼大厅 · 东楼梯与勤务廊",
		"type":"phase", "phase":"lunch_pickup", "region":"lunch_hall", "from_hall_stairs":true,
		"text":"从一楼东楼梯平台开始。转过矮墙后可往洗衣房，或穿过侧门进大厅找海尔。"
	})
	var lesson=preload("res://data/play/first_etiquette.json")
	for line in lesson.data.lines:
		var title={"opening":"第一堂礼仪课 · 开场","double_title":"第一堂礼仪课 · 夫人夫人","notes":"第一堂礼仪课 · 蜡版与走神","recall":"第一堂礼仪课 · 拒学前"}.get(line[0],"")
		var group="最新修改直达" if not title.is_empty() else "任务对白与晨课"
		if title.is_empty():title=line[1]+" · "+line[2].left(24)
		entries.append({"id":"lesson/"+line[0],"group":group,"title":title,"type":"lesson","phase":"class_start","region":"classroom","kind":line[0],"text":line[2],"source":"res://data/play/first_etiquette.json"})
	var notes=JSON.parse_string(FileAccess.get_file_as_string("res://data/play/first_day.json"))
	for block in ["diary","preparation"]:
		for i in range(notes[block].size()):
			entries.append({"id":"notes/"+block+"/"+str(i),"group":"第一夜日记与备课正文","title":("备课" if block=="preparation" else "日记")+" · "+notes[block][i].text.left(24),"text":notes[block][i].text,"type":"notes","block":block,"line":i,"source":"res://data/play/first_day.json"})
	for source in SOURCES:
		var story=JSON.parse_string(FileAccess.get_file_as_string(source[1]));var lines=story.get("lines",[])
		if story.has("nodes"):
			lines=[]
			for node in story.nodes:lines.append_array(node.lines)
		for i in range(lines.size()):
			var line=lines[i]
			entries.append({"id":source[0]+"/"+line.id,"group":source[0],"title":"%02d  %s · %s"%[i+1,line.speaker,line.text.left(22)],"text":line.text,"type":"cue","scene":source[2],"cue":line.id,"source":source[1]})
	var blocks=JSON.parse_string(FileAccess.get_file_as_string("res://data/play/chapter_dialogues.json")).blocks
	for block in blocks:
		for i in range(blocks[block].size()):
			var line=blocks[block][i]
			entries.append({"id":"block/"+block+"/"+str(i),"group":"任务对白与晨课","title":block+" · "+line[0]+" · "+line[1].left(20),"text":line[1],"type":"block","block":block,"line":i,"source":"res://data/play/chapter_dialogues.json"})
	return entries
static func fixture(g,phase,region,plan):
	var rank=PHASES.find(phase)
	if phase.begins_with("lunch_"):rank=PHASES.size()
	g.loading=true;g.mode="free";g.phase=phase;g.held.clear();g.waiting_student={};g.escort_waypoints=[];g.work={}
	g.facts={"luggage":rank>0,"haier_arrived":rank>=1,"clothes":rank>=2,"summoned":rank>=2,"book":rank>=5,"written":rank>=7,"returned":rank>=8,"prepared":rank>=10,"night_complete":rank>=11,"teacher":rank>=12,"child_ready":rank>=15,"lesson":rank>=21}
	g.facts.book_packed=rank>=8 or (phase=="return_book" and region!="bedroom");g.facts.unpacked=rank>=11
	g.diary=["day1_195","day1_196","day1_197","day1_198","day1_199"] if g.facts.written else []
	g.outfit="vest" if rank>=12 else "everyday";g.lesson_plan=plan.duplicate();g.wait_clock=3
	if phase.begins_with("lunch_") and phase!="lunch_change":g.outfit="servant"
	var point=Vector2(580,780) if region=="classroom" else Vector2(760,540)
	if region=="bedroom":point=Vector2(585,685) if phase in ["prepare","record"] else Vector2(505,820)
	if phase=="knock":point=Vector2(760,550)
	if phase=="sleep":point=Vector2(490,825)
	if phase=="dress":point=Vector2(370,550)
	if phase=="meet":point=Vector2(760,550)
	if region=="corridor2":point=Vector2(800,540)
	if phase in ["wake","wait_child"]:point=Vector2(560,540)
	if phase=="help_child":point=Vector2(540,855)
	if phase=="class_react":point=Vector2(740,650)
	if phase=="lunch_change":point=Vector2(370,550)
	if phase in ["lunch_pickup","lunch_outside"]:point=g.LunchHall.MEETING
	if phase=="lunch_meal":point=g.LunchGarden.MEAL_SPOT+Vector2(0,56)
	g.set_region(region,point);g.free_control();g.fade_age=1;g.fade.color.a=0;g.loading=false;g.autosave_slot="preview"
	if phase=="lunch_meal":g.stage.haier.position=Vector2(600,825)
	if phase=="class_continue" and region=="classroom":
		g.place_player(g.stage.class_desk_spot());g.face_pair(g.stage.sibylla,g.stage.student)
	if phase in ["escort3","escort2"]:
		g.stage.haier.show();g.stage.haier.position=Vector2(750,620) if phase=="escort3" else Vector2(855,550)
		g.escort_waypoints=[Vector2(g.ESCORT_LANDING.x,620),g.ESCORT_LANDING] if phase=="escort3" else []
	if phase=="class_return":g.stage.student.position=Vector2(800,540);g.stage.pupil_to_seat()
	if phase in ["class_pack","morning_done"]:g.stage.student.hide();g.student_seat.hide()
	g.update_ui()
