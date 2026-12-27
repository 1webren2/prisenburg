extends "res://scripts/opening_gate.gd"
const ArrivalStage=preload("res://scripts/opening_arrival_stage.gd")
const ARRIVAL_STORY="res://data/opening_arrival.json"
const ARRIVAL_PORTRAITS={"奥布里":preload("res://assets/portraits/opening/aubrey_cutout.png"),"伊莎贝尔":preload("res://assets/portraits/opening/isabelle_cutout.png")}
var pending_hall=-1
var transition_age=0.0
var shot_age=0.0
var pending_corridor=-1
var auto_continue_room=true
var room_transition_clock=0.0

func _ready():
	# This segment ends at the next chapter boundary; only the gate auto-hands off.
	auto_continue_arrival=false
	get_window().title="普里森堡 · 外庭院与大厅"
	get_tree().auto_accept_quit=false
	story=JSON.parse_string(FileAccess.get_file_as_string(ARRIVAL_STORY))
	assert(story.lines.size()==45)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	world=Node2D.new();WorldProjection.configure_opening(world);add_child(world)
	stage=ArrivalStage.new();world.add_child(stage)
	camera=Camera2D.new();camera.position=Vector2(576,360);add_child(camera)
	var weather=CanvasLayer.new();weather.layer=4;add_child(weather)
	rain=Rain.new();weather.add_child(rain);rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sound=Sound.new();add_child(sound);sound.music.stop();sound.moving=false
	effects=preload("res://scripts/opening_gate_foley.gd").new();add_child(effects);impact=effects.landing
	build_ui();end_panel.get_parent().move_child(end_panel,end_panel.get_parent().get_child_count()-1)
	end_panel.get_child(0).get_child(0).text="新 房 间"
	end_panel.get_child(0).get_child(1).text="重播庭院与大厅"
	end_panel.position=Vector2(416,260)
	if get_tree().root.has_meta("opening_preferences"):
		var settings=get_tree().root.get_meta("opening_preferences");get_tree().root.remove_meta("opening_preferences")
		automatic=settings.automatic;portraits_enabled=settings.portraits;sound.muted=settings.muted;sound.levels=settings.levels.duplicate()
	auto_button.text="自动：开" if automatic else "自动：关"
	portrait_button.text="立绘：开" if portraits_enabled else "立绘：关"
	mute_button.text="声音：关" if sound.muted else "声音：开"
	sound.update_mix();effects.set_mix(sound.muted,sound.levels.hooves)
	if "--arrival-corridor" in OS.get_cmdline_user_args():
		# Review shortcut uses the actual production scene, route and source cues.
		get_window().title="普里森堡 · 长走廊与大厅"
		end_panel.get_child(0).get_child(1).text="重播走廊与大厅"
		stage.enter_corridor();rain.hide();rain.frozen=true;sound.rain_attenuation=0.10
		show_line(story.lines.find_custom(func(cue): return cue.source_paragraph==67))
	else: show_line(0)
	if "--opening-smoke" in OS.get_cmdline_user_args(): get_tree().create_timer(1).timeout.connect(request_quit)

func show_line(index: int):
	var cue=story.lines[index]
	if cue.source_paragraph==67 and stage.location=="courtyard":
		pending_corridor=index;stage.prepare_entry();dialogue.hide();portrait_frame.hide();return
	if cue.section=="hall" and stage.location!="hall":
		pending_hall=index;stage.prepare_entry();dialogue.hide();portrait_frame.hide();return
	line_index=index;shown=0;line_age=0
	speaker_label.text=cue.speaker;body_label.text=cue.text;body_label.visible_characters=0
	prepare_reading()
	speaker_label.add_theme_color_override("font_color",Color("b8c8d1") if cue.kind=="narration" else Color("d3bc8a"))
	chapter.text="第一天 · "+("长走廊" if stage.location=="corridor" else ("外庭院" if cue.section=="courtyard" else "大厅觐见"))
	hint_label.text="空格 / 回车 / 点击继续"
	var event=cue.get("on_enter","")
	if not event.is_empty() and not triggered_events.has(event):
		triggered_events[event]=true;stage.event(event)
		if event in ["salute","lift_child","return_child"]: effects.on_cue("stow_handkerchief")
	refresh_portrait()

func refresh_portrait():
	var cue=story.lines[line_index]
	if not ARRIVAL_PORTRAITS.has(cue.speaker): super.refresh_portrait();return
	portrait_frame.visible=portraits_enabled and cue.kind=="dialogue" and not finishing and not completed
	if not portrait_frame.visible: return
	var texture=ARRIVAL_PORTRAITS[cue.speaker]
	var crop=AtlasTexture.new();crop.atlas=texture
	crop.region=Rect2(0,0,texture.get_width(),minf(texture.get_height(),texture.get_width()*1.35));portrait.texture=crop

func advance_dialogue():
	if hud!=null:hud.capture_history()
	if paused or completed or finishing or pending_hall>=0 or pending_corridor>=0: return
	if hud!=null and hud.reveal_or_page(): return
	if shown<story.lines[line_index].text.length(): shown=story.lines[line_index].text.length();body_label.visible_characters=-1;return
	if stage.action_busy(): hint_label.text="稍候 · 动作演出中";return
	if line_index+1<story.lines.size(): show_line(line_index+1)
	else:
		finishing=true;dialogue.hide();portrait_frame.hide();stage.sibylla.walk_to([Vector2(665,850)])

func frame_corridor():
	# Bounds are based on the visible viewport, not just the default window.
	# Keep the lower cutaway and both map ends outside every camera position.
	var viewport_size=get_viewport_rect().size
	var fit=maxf(1.0,maxf(viewport_size.x/(stage.Gallery.FLOOR.size.x-48),viewport_size.y/900.0))
	camera.zoom=Vector2.ONE*fit
	var half=viewport_size/(2*fit)
	var left=stage.Gallery.FLOOR.position.x+half.x+24
	var right=stage.Gallery.FLOOR.end.x-half.x-24
	var bottom=world.to_global(Vector2(0,stage.Gallery.FRONT_Y-30/stage.D-20)).y
	camera.position=Vector2(roundf(clampf((stage.brown.position.x+stage.sibylla.position.x)/2,maxf(576,left),minf(1640,right))),minf(360,floorf(bottom-half.y-12)))

func step(delta: float):
	if paused: return
	if completed: end_panel.show();return
	elapsed+=delta;shot_age+=delta
	stage.advance(delta);effects.set_mix(sound.muted,sound.levels.hooves);effects.track(stage)
	if stage.location=="corridor":
		frame_corridor()
	if pending_corridor>=0:
		if stage.at_door and stage.door.open_fraction>=1:
			transition_age+=delta;fade.color.a=minf(1,transition_age/0.6)
			if transition_age>=0.6:
				stage.enter_corridor();rain.hide();rain.frozen=true;sound.rain_attenuation=0.10
				effects.last_positions.clear();effects.travel=[0.0,0.0,0.0]
				var next=pending_corridor;pending_corridor=-1;transition_age=0;shot_age=0;show_line(next)
		return
	if pending_hall>=0:
		if stage.at_door and stage.door.open_fraction>=1:
			transition_age+=delta;fade.color.a=minf(1,transition_age/0.6)
			if transition_age>=0.6:
				stage.enter_hall();camera.position=stage.to_global(Vector2(689,692))-Vector2(0,42);camera.zoom=Vector2.ONE*0.88;rain.hide();rain.frozen=true;sound.rain_attenuation=0.10
				effects.last_positions.clear();effects.travel=[0.0,0.0,0.0]
				var next=pending_hall;pending_hall=-1;shot_age=0;show_line(next)
		return
	fade.color.a=1-clampf(shot_age/0.7,0,1)
	if finishing:
		if stage.brown.path.is_empty() and stage.sibylla.path.is_empty():
			completed=true;end_panel.show();chapter.text="第一天 · 安顿"
		return
	line_age+=delta;shown=minf(shown+delta*reading_speed(),reading_limit());body_label.visible_characters=int(shown)
	dialogue.show()
	if not stage.action_busy(): hint_label.text="空格 / 回车 / 点击继续"
	if automatic and line_age>=reading_time(): advance_dialogue()

func _process(delta):
	step(delta)
	if completed and auto_continue_room and not closing and not paused:
		end_panel.hide()
		chapter.text="第一天 · 三楼的新房间"
		room_transition_clock+=delta;fade.color.a=minf(1,room_transition_clock/0.8)
		if room_transition_clock>=1.0: continue_to_room()

func continue_to_room():
	if closing: return
	closing=true;set_process(false);rain.frozen=true
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	sound.shutdown();effects.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().change_scene_to_file("res://scenes/player_chapter.tscn")
