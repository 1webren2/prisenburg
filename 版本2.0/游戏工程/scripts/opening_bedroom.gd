extends "res://scripts/opening_gate.gd"
const BedroomStage=preload("res://scripts/opening_bedroom_stage.gd")
var current_node: Dictionary
var action_cursor=0
var last_performed=0
var visited_cues=[]
var room_last_positions=[]
var room_travel=[0.0,0.0]
var knock: AudioStreamPlayer
var episode_story="res://data/opening_bedroom.json"
var episode_stage=BedroomStage
var episode_name="新房间与海尔"
var next_heading="书房里的吩咐"
var replay_heading="重播新房间"
var auto_continue_study=true
var study_transition_clock=0.0

func _ready():
	auto_continue_arrival=false
	get_window().title="普里森堡 · "+episode_name
	get_tree().auto_accept_quit=false
	story=JSON.parse_string(FileAccess.get_file_as_string(episode_story))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	world=Node2D.new();WorldProjection.configure_opening(world);add_child(world)
	stage=episode_stage.new();world.add_child(stage)
	camera=Camera2D.new();camera.position=Vector2(576,350);camera.zoom=Vector2(1.25,1.25);add_child(camera)
	var weather=CanvasLayer.new();weather.layer=4;add_child(weather)
	rain=Rain.new();weather.add_child(rain);rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);rain.hide();rain.frozen=true
	sound=Sound.new();add_child(sound);sound.music.stop();sound.moving=false;sound.rain_attenuation=0.08
	effects=preload("res://scripts/opening_gate_foley.gd").new();add_child(effects);impact=effects.landing
	knock=AudioStreamPlayer.new();knock.stream=effects.CREAK;knock.volume_db=-19;add_child(knock)
	build_ui()
	end_panel.get_parent().move_child(end_panel,end_panel.get_parent().get_child_count()-1)
	end_panel.get_child(0).get_child(0).text=next_heading+" · 待续"
	end_panel.get_child(0).get_child(0).add_theme_font_size_override("font_size",23)
	end_panel.get_child(0).get_child(1).text=replay_heading
	end_panel.position=Vector2(390,230)
	if get_tree().root.has_meta("opening_preferences"):
		var settings=get_tree().root.get_meta("opening_preferences");get_tree().root.remove_meta("opening_preferences")
		automatic=settings.automatic;portraits_enabled=settings.portraits;sound.muted=settings.muted;sound.levels=settings.levels.duplicate()
	auto_button.text="自动：开" if automatic else "自动：关"
	portrait_button.text="立绘：开" if portraits_enabled else "立绘：关"
	mute_button.text="声音：关" if sound.muted else "声音：开"
	sound.update_mix();effects.set_mix(sound.muted,sound.levels.hooves)
	enter_node(story.entry)
	if "--opening-smoke" in OS.get_cmdline_user_args(): get_tree().create_timer(1).timeout.connect(request_quit)

func enter_node(id: String):
	current_node=story.nodes[story.nodes.find_custom(func(node): return node.id==id)]
	story.lines=current_node.lines
	show_line(0)

func show_line(index: int):
	line_index=index;shown=0;line_age=0;action_cursor=0
	var cue=story.lines[index];visited_cues.append(cue.source_paragraph)
	speaker_label.text=cue.speaker;body_label.text=cue.text;body_label.visible_characters=0
	prepare_reading()
	speaker_label.add_theme_color_override("font_color",Color("b8c8d1") if cue.kind=="narration" else Color("d3bc8a"))
	chapter.text=current_node.title
	hint_label.text="空格 / 回车 / 点击继续"
	refresh_portrait()

func cue_actions() -> Array:
	return story.lines[line_index].get("actions",[])

func action_threshold(action: Dictionary) -> int:
	return story.lines[line_index].text.find(action.at)+action.at.length()

func queue_reached_actions():
	var actions=cue_actions()
	while action_cursor<actions.size() and shown>=action_threshold(actions[action_cursor]):
		stage.enqueue(actions[action_cursor].event)
		action_cursor+=1

func advance_dialogue():
	if hud!=null:hud.capture_history()
	if paused or completed: return
	if hud!=null and hud.reveal_or_page(): return
	if shown<story.lines[line_index].text.length():
		shown=story.lines[line_index].text.length();body_label.visible_characters=-1
		queue_reached_actions();return
	if stage.action_busy(): hint_label.text="稍候 · 动作演出中";return
	if line_index+1<story.lines.size(): show_line(line_index+1)
	elif current_node.has("next"): enter_node(current_node.next)
	else:
		completed=true;dialogue.hide();portrait_frame.hide();end_panel.show();chapter.text="第一夜 · "+next_heading

func step(delta: float):
	if paused or completed: return
	elapsed+=delta;fade.color.a=1-clampf(elapsed/0.8,0,1)
	stage.advance(delta);effects.set_mix(sound.muted,sound.levels.hooves)
	if stage.performed.size()>last_performed:
		var event=stage.performed.back()
		if event in ["crack_door","close_door","open_inside","close_farewell","enter_study","close_study"] and not sound.muted: knock.volume_linear=sound.levels.hooves*0.16;knock.play()
		if event in ["take_clothes","put_luggage","put_clothes"]: effects.on_cue("stow_handkerchief")
		last_performed=stage.performed.size()
	var actors=[stage.sibylla,stage.haier]
	if room_last_positions.is_empty():
		for person in actors: room_last_positions.append(person.position)
	for i in range(2):
		var distance=actors[i].position.distance_to(room_last_positions[i]);room_last_positions[i]=actors[i].position
		if not actors[i].visible: continue
		room_travel[i]+=distance
		var stride=actors[i].cycle_distance()/2.0
		if room_travel[i]>=stride:
			room_travel[i]=fmod(room_travel[i],stride);effects.feet[i].stream=effects.STONE;effects.feet[i].play()
	dialogue.show()
	if stage.action_busy(): return
	line_age+=delta
	var target=minf(shown+delta*reading_speed(),reading_limit())
	var actions=cue_actions()
	if action_cursor<actions.size(): target=minf(target,action_threshold(actions[action_cursor]))
	shown=target;body_label.visible_characters=int(shown);queue_reached_actions()
	if not stage.action_busy(): hint_label.text="空格 / 回车 / 点击继续"
	if automatic and line_age>=reading_time(): advance_dialogue()

func _process(delta):
	step(delta)
	if completed and auto_continue_study and not closing and not paused:
		end_panel.hide()
		chapter.text="第一夜 · 前往书房"
		study_transition_clock+=delta;fade.color.a=minf(1,study_transition_clock/0.8)
		if study_transition_clock>=1.0: continue_to_study()

func continue_to_study():
	if closing: return
	closing=true;set_process(false)
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	sound.shutdown();effects.shutdown();knock.stop();knock.stream=null
	await get_tree().create_timer(0.2).timeout
	get_tree().change_scene_to_file("res://scenes/opening_study.tscn")

func set_paused(value: bool):
	super.set_paused(value)
	if is_instance_valid(knock): knock.stream_paused=value

func request_quit():
	if is_instance_valid(knock): knock.stop();knock.stream=null
	super.request_quit()

func _exit_tree():
	if is_instance_valid(knock): knock.stop();knock.stream=null
	super._exit_tree()
