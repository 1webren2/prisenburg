extends "res://scripts/opening_carriage.gd"

const Stage=preload("res://scripts/opening_gate_stage.gd")
const GATE_STORY="res://data/opening_gate.json"
const HAIER_PORTRAIT=preload("res://assets/portraits/opening/haier_cutout.png")
var stage: Node2D
var impact: AudioStreamPlayer
var effects: Node
var impact_played=false
var completion_age=0.0
var auto_continue_arrival=true
var arrival_transition_clock=0.0

func _ready():
	if get_tree().root.has_meta("castle_arrival_party"):
		get_tree().root.remove_meta("castle_arrival_party")
	get_window().title="普里森堡 · 城堡门前"
	get_tree().auto_accept_quit=false
	story=JSON.parse_string(FileAccess.get_file_as_string(GATE_STORY))
	assert(story is Dictionary and story.lines.size()==32,"Gate author script missing")
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	world=Node2D.new();WorldProjection.configure_opening(world);add_child(world)
	stage=Stage.new();world.add_child(stage)
	var tint=CanvasModulate.new();tint.color=Color("c5ced5");add_child(tint)
	# Keep the raised roof view and the near-bank party inside the dialogue
	# safe area. Framing changes uniformly; sprite/ground angles stay fixed.
	camera=Camera2D.new();camera.position=Vector2(576,300);camera.zoom=Vector2(0.90,0.90);add_child(camera)
	var weather=CanvasLayer.new();weather.layer=4;add_child(weather)
	rain=Rain.new();weather.add_child(rain);rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sound=Sound.new();add_child(sound)
	sound.music.stop() # The road score already ended; do not repeat it at the cut.
	sound.moving=false
	effects=preload("res://scripts/opening_gate_foley.gd").new();add_child(effects)
	impact=effects.landing
	build_ui()
	end_panel.get_parent().move_child(end_panel,end_panel.get_parent().get_child_count()-1)
	var rows=end_panel.get_child(0)
	rows.get_child(0).text="外 庭 院"
	rows.get_child(1).text="重播门前段"
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_panel.offset_left=-170;end_panel.offset_right=170
	end_panel.offset_top=-76;end_panel.offset_bottom=76
	if get_tree().root.has_meta("opening_preferences"):
		var settings=get_tree().root.get_meta("opening_preferences")
		get_tree().root.remove_meta("opening_preferences")
		automatic=settings.automatic;portraits_enabled=settings.portraits
		sound.muted=settings.muted;sound.levels=settings.levels.duplicate()
	auto_button.text="自动：开" if automatic else "自动：关"
	portrait_button.text="立绘：开" if portraits_enabled else "立绘：关"
	mute_button.text="声音：关" if sound.muted else "声音：开"
	sound.update_mix()
	effects.set_mix(sound.muted,sound.levels.hooves)
	show_line(0)
	if "--opening-smoke" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(request_quit)

func show_line(index: int):
	line_index=index;shown=0;line_age=0
	var line=story.lines[index]
	stage.stage_attention(line.source_paragraph)
	speaker_label.text=line.speaker;body_label.text=line.text;body_label.visible_characters=0
	prepare_reading()
	speaker_label.add_theme_color_override("font_color",Color("b8c8d1") if line.kind=="narration" else Color("d3bc8a"))
	chapter.text="第一天 · "+{"gate":"城堡门口","bridge":"吊桥前","haier":"小女仆海尔"}[line.section]
	hint_label.text="空格 / 回车 / 点击继续"
	var event=line.get("on_enter","")
	if not event.is_empty() and not triggered_events.has(event):
		triggered_events[event]=true;stage.event(event)
		effects.on_cue(event)
	refresh_portrait()

func refresh_portrait():
	var cue=story.lines[line_index]
	var known=PORTRAITS.has(cue.speaker) or cue.speaker=="海尔"
	portrait_frame.visible=portraits_enabled and cue.kind=="dialogue" and known and not finishing and not completed
	if not portrait_frame.visible: return
	var texture=HAIER_PORTRAIT if cue.speaker=="海尔" else PORTRAITS[cue.speaker]
	var crop=AtlasTexture.new();crop.atlas=texture
	if cue.speaker=="西比拉": crop.region=Rect2(100,60,904,1130)
	elif cue.speaker=="布朗管家": crop.region=Rect2(90,0,844,1000)
	else: crop.region=Rect2(0,0,texture.get_width(),minf(texture.get_height(),texture.get_width()*1.4))
	portrait.texture=crop

func advance_dialogue():
	if hud!=null:hud.capture_history()
	if paused or completed or finishing: return
	if hud!=null and hud.reveal_or_page(): return
	if shown<story.lines[line_index].text.length():
		shown=story.lines[line_index].text.length();body_label.visible_characters=-1;return
	if stage.action_busy():
		hint_label.text="稍候 · 动作演出中";return
	if line_index+1<story.lines.size(): show_line(line_index+1)
	else:
		finishing=true;dialogue.hide();portrait_frame.hide();stage.begin_crossing()

func step(delta: float):
	if paused: return
	if completed:
		completion_age+=delta;fade.color.a=minf(1,completion_age/0.7)
		if not auto_continue_arrival: end_panel.show()
		return
	elapsed+=delta
	fade.color.a=1-clampf(elapsed/1.0,0,1)
	stage.advance(delta)
	effects.set_mix(sound.muted,sound.levels.hooves)
	effects.track(stage)
	if stage.hit_count>0 and not impact_played:
		impact_played=true;impact.play()
	if stage.crossed:
		get_tree().root.set_meta("castle_arrival_party",JSON.parse_string(FileAccess.get_file_as_string("res://data/castle_arrival_continuity.json")))
		completed=true;dialogue.hide();portrait_frame.hide();chapter.text="第一天 · 外庭院"
		return
	if finishing: return
	dialogue.show()
	line_age+=delta
	shown=minf(shown+delta*reading_speed(),reading_limit())
	body_label.visible_characters=int(shown)
	if not stage.action_busy(): hint_label.text="空格 / 回车 / 点击继续"
	if automatic and line_age>=reading_time(): advance_dialogue()

func set_paused(value: bool):
	if closing: return
	paused=value;pause_panel.visible=value;pause_button.text="继续" if value else "暂停"
	rain.frozen=value;sound.pause_audio(value)
	if effects: effects.set_paused(value)

func toggle_mute():
	super.toggle_mute()
	if effects: effects.set_mix(sound.muted,sound.levels.hooves)

func update_camera(): pass
func _process(delta):
	step(delta)
	if completed and auto_continue_arrival and not closing and not paused:
		end_panel.hide()
		chapter.text="第一天 · 外庭院"
		arrival_transition_clock+=delta
		fade.color.a=minf(1,arrival_transition_clock/0.8)
		if arrival_transition_clock>=1.0: continue_to_arrival()

func continue_to_arrival():
	if closing: return
	closing=true;set_process(false);rain.frozen=true
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	sound.shutdown();effects.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().change_scene_to_file("res://scenes/opening_arrival.tscn")

func show_credits():
	var popup=AcceptDialog.new();popup.title="声音与美术署名"
	popup.dialog_text="雨声：Ove Melaa\n马蹄拟音：EZduzziteh\n来路音乐：cynicmusic\n泥地与木桥脚步：TinyWorlds\n铁链绞盘拟音：bart\n布料、木件吱声和落桥木撞击：Kenney\n以上音频采用CC0，完整来源随游戏附带。角色无配音。\n\n环境与通用NPC：LPC素材，按各自署名及许可使用。"
	add_child(popup);popup.popup_centered(Vector2i(640,300));popup.confirmed.connect(popup.queue_free)

func replay_current_scene():
	get_tree().root.remove_meta("opening_ui_history")
	if closing: return
	closing=true;set_process(false);rain.frozen=true
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	sound.shutdown();effects.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().reload_current_scene()

func request_quit():
	if effects: effects.shutdown()
	super.request_quit()

func _exit_tree():
	if effects: effects.shutdown()
