extends RefCounted

const SCRIPT = preload("res://data/play/first_etiquette.json")

var game
var stage_kind = ""
var age = 0.0
var approaching = false
var prior_position = Vector2.ZERO
var stopped_for = 0.0
var walking_to_notes = false

func begin():
	var stage = game.stage
	var route = game.props.routed_path(stage.lecture_spot())
	if route.is_empty():
		game.toast("请从课桌旁的过道靠近木板，再开始授课。")
		return
	stage_kind = ""
	age = 0.0
	prior_position = stage.sibylla.position
	stopped_for = 0.0
	walking_to_notes = false
	stage.sibylla.walk_to(route)
	game.mode = "lesson"
	game.held.clear()
	game.dialogue.hide()
	game.portrait_frame.hide()
	approaching = true

func moving() -> bool:
	return not game.stage.sibylla.path.is_empty()

func advance(delta: float):
	if approaching:
		if moving():
			var position: Vector2 = game.stage.sibylla.position
			stopped_for = stopped_for + delta if position == prior_position else 0.0
			prior_position = position
			if stopped_for > 0.75:
				approaching = false
				game.free_control()
				game.toast("教室通道被挡住了。请沿课桌旁的过道再试。")
			return
		approaching = false
		open_lesson()
		return

	if not walking_to_notes:age += delta
	var stage = game.stage
	update_seated_pose()
	if stage_kind == "notes":
		if walking_to_notes:
			if moving():
				var position: Vector2 = stage.sibylla.position
				stopped_for = stopped_for + delta if position == prior_position else 0.0
				prior_position = position
				if stopped_for<0.75:return
				stage.sibylla.path.clear()
			walking_to_notes = false
			age = 0.0
			stage.show_lesson_notes(game.lesson_plan,0)
			stage.lesson_sound("page",stage.to_local(stage.teacher_open_book.global_position),game.sound)
		var marks = mini(6, int(age/0.23))
		if marks != stage.wax_surface.terms:
			stage.lesson_sound("stylus",stage.to_local(stage.wax_surface.global_position),game.sound)
		stage.wax_surface.set_terms(marks)
		if stage.sibylla.position.distance_to(stage.writing_spot()) < 4.0:stage.write_lesson_notes(age < 1.5)

	# Reveal speed and pagination still belong to the normal dialogue HUD.
	game.shown = minf(game.shown+delta*game.reading_speed(),game.reading_limit())
	game.line_age += delta
	if game.automatic and game.line_age >= game.reading_time():input_continue()

func update_seated_pose():
	var stage = game.stage
	var restless = stage_kind in ["mixes_titles","asks_to_rest","insists_brother","corrects_again"]
	var attention = 3 if stage_kind == "notes" or stage.wax_surface.visible else 1
	if stage_kind == "asks_to_rest" or (stage_kind == "corrects_again" and age >= 0.35):
		attention = 2
	var shift = 1.0 if restless and age >= 0.18 else 0.0
	stage.lesson_chair.dress_seat(true,attention,shift,restless)

func open_lesson():
	var lines = lesson_lines(game.lesson_plan)
	game.say(lines)
	game.mode = "lesson"
	game.stage.sibylla.face(0)
	game.set_pupil_seated(true)
	enter_line()

func lesson_lines(plan: Dictionary) -> Array:
	var lines=[]
	for line in SCRIPT.data.lines:
		var text: String = line[2]
		if line[0]=="notes":
			text+= " 我先把家人这一行写出来。" if plan.first=="etiquette" else " 我先把老师这一行写出来。"
		if line[0]=="recall":
			text= ("我们先说头一行。" if plan.method=="steps" else "先想想，你在同谁说话。")
			text+= "在客人面前，伊莎贝尔小姐该怎么叫您的哥哥？" if plan.first=="etiquette" else "现在是上课的时候，伊莎贝尔小姐该怎么称呼我？"
		if line[0]=="mixes_titles":
			text=("沃伯爵……不对，我又不是客人。西比拉小姐，这些都要记吗？" if plan.first=="etiquette" else "克莱尔小姐……是克莱尔老师。可是我方才叫您西比拉小姐，您也答应了呀。")
		if line[0]=="stay_seated":
			text="请坐好，伊莎贝尔小姐。才讲到这里。方才我们也说到了您的哥哥。当着客人的面，您该怎样称呼他？"
		lines.append([line[1],text])
	return lines

func enter_line():
	age = 0.0
	stage_kind = SCRIPT.data.lines[game.line_index][0]
	var stage = game.stage
	game.story.lines[game.line_index].read_seconds = maxf(0.95,0.45+game.story.lines[game.line_index].text.length()/12.0)
	game.hint_label.text = "空格 / 回车 / 点击继续"
	if stage_kind == "notes":
		var path=game.props.routed_path(stage.writing_spot())
		stage.sibylla.walk_to(path)
		walking_to_notes = true
		prior_position = stage.sibylla.position
		stopped_for = 0.0
	if stage_kind == "recall":
		stage.write_lesson_notes(false)
		stage.sibylla.face(2)
	if stage_kind == "asks_to_rest":stage.lesson_sound("chair",stage.student.position,game.sound)
	update_seated_pose()

func input_continue():
	if approaching:return
	if game.hud.reveal_or_page():return
	if game.shown < game.story.lines[game.line_index].text.length():
		game.shown = game.story.lines[game.line_index].text.length()
		game.hud.sync()
		return
	if stage_kind == "notes" and (walking_to_notes or age < 1.5):return
	if stage_kind == "asks_to_rest" and age < 0.30:return
	if stage_kind == "corrects_again" and age < 0.70:return
	game.hud.capture_history()
	if game.line_index+1 < game.story.lines.size():
		game.show_line(game.line_index+1)
		enter_line()
		return
	var stage = game.stage
	stage.write_lesson_notes(false)
	stage.sibylla.face(2)
	stage.lesson_sound("chair",stage.student.position,game.sound)
	stage.lesson_book.show()
	game.free_control()
	game.set_phase("class_try",false)
	game.say([game.Dialogues.data.blocks.class_refusal.back()],"class_refusal")

