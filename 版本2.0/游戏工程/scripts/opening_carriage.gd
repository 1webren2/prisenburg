extends Node2D

const WorldProjection=preload("res://scripts/world_projection.gd")
const Coach = preload("res://scripts/opening_coach.gd")
const Landscape = preload("res://scripts/opening_landscape.gd")
const Rain = preload("res://scripts/opening_rain.gd")
const Sound = preload("res://scripts/opening_audio.gd")
const STORY_PATH="res://data/opening_carriage.json"
const PORTRAITS={"西比拉":preload("res://assets/portraits/opening/sibylla_cutout.png"),"布朗管家":preload("res://assets/portraits/opening/brown_cutout.png")}
const STOP_DISTANCE=2000.0
const READING_SPEED=36.0
const ESTABLISH_SECONDS=2.5
var story: Dictionary
var line_index=0
var shown=0.0
var line_age=0.0
var elapsed=0.0
var distance=0.0
var finishing=false
var completed=false
var paused=false
var automatic=false
var world: Node2D
var coach: Node2D
var camera: Camera2D
var landscape: Node2D
var rain: Control
var sound: Node
var dialogue: PanelContainer
var speaker_label: Label
var body_label: RichTextLabel
var chapter: Label
var hint_label: Label
var pause_panel: PanelContainer
var end_panel: PanelContainer
var pause_button: Button
var auto_button: Button
var mute_button: Button
var fade: ColorRect
var closing=false
var silence_remaining=0.0
var silence_next_line=-1
var triggered_events={}
var arrival_distance=STOP_DISTANCE
var castle_cue_index=-1
var portraits_enabled=true
var portrait_frame: PanelContainer
var portrait: TextureRect
var portrait_button: Button
var continuation_pending=false
var continuation_clock=0.0

func _ready():
	get_window().title="普里森堡 · 阴雨中的来路"
	get_tree().auto_accept_quit=false
	story=JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
	assert(story is Dictionary and story.lines.size()==18,"Opening script data missing")
	castle_cue_index=story.lines.find_custom(func(cue): return cue.get("on_enter","")=="reveal_castle")
	assert(castle_cue_index>=0,"Castle cue event missing")
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	world=Node2D.new();WorldProjection.configure_opening(world);add_child(world)
	landscape=Landscape.new();landscape.z_index=-5;world.add_child(landscape)
	coach=Coach.new();coach.position=Vector2(160,590);world.add_child(coach)
	var weather_tint=CanvasModulate.new();weather_tint.color=Color("c5ced5");add_child(weather_tint)
	camera=Camera2D.new();camera.position=Vector2(260,350);add_child(camera)
	var weather_layer=CanvasLayer.new();weather_layer.layer=4;add_child(weather_layer)
	rain=Rain.new();rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);weather_layer.add_child(rain)
	rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sound=Sound.new();add_child(sound)
	build_ui()
	show_line(0)
	dialogue.hide()
	update_camera()
	if "--opening-smoke" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(request_quit)

func panel() -> PanelContainer:
	var item=PanelContainer.new()
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("111d29ed")
	skin.border_color=Color("6f7c83")
	skin.set_border_width_all(1)
	skin.content_margin_left=24;skin.content_margin_right=24
	skin.content_margin_top=16;skin.content_margin_bottom=16
	item.add_theme_stylebox_override("panel",skin)
	return item

func button(text: String,callback: Callable) -> Button:
	var item=Button.new();item.text=text;item.focus_mode=Control.FOCUS_NONE
	item.custom_minimum_size=Vector2(96,34)
	item.pressed.connect(callback)
	return item

var hud
func build_ui():
	var layer=CanvasLayer.new();layer.layer=10;add_child(layer)
	hud=preload("res://scripts/ui/opening_hud.tscn").instantiate();layer.add_child(hud);hud.setup(self)
func reading_limit() -> int:
	return hud.page_end if hud!=null else story.lines[line_index].text.length()
func reading_speed() -> float:
	return 10000.0 if hud!=null and hud.instant else (hud.rate if hud!=null else READING_SPEED)
func reading_time() -> float:
	var base=float(story.lines[line_index].read_seconds)
	if hud==null:return base
	var count=hud.page_end-hud.page_start
	var opening=not scene_file_path.is_empty() and scene_file_path.get_file() in ["opening_carriage.tscn","opening_gate.tscn","opening_arrival.tscn"]
	if opening:base*=0.63
	if count<story.lines[line_index].text.length():base=maxf(1.65 if opening else 2.4,base*count/maxf(1,story.lines[line_index].text.length()))
	return maxf(base,count/reading_speed()+(0.8 if opening else 1.2))

func jump_to_first_room(resume: bool):
	if closing:return
	closing=true
	set_process(false)
	fade.color.a=1
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	if resume:get_tree().root.set_meta("resume_formal_game",true)
	sound.shutdown()
	var foley=get("effects")
	if is_instance_valid(foley):foley.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().change_scene_to_file("res://scenes/player_chapter.tscn")

func prepare_reading():
	if hud!=null:hud.begin_line()

func adjust_volume(value: float,channel: String):
	sound.set_level(channel,value)
	if channel=="hooves" and get("effects")!=null: get("effects").set_mix(sound.muted,value)


func show_credits():
	var popup=AcceptDialog.new();popup.title="声音与美术署名";popup.dialog_text="雨声：Ove Melaa（CC0）\n马蹄拟音：EZduzziteh（CC0）\n音乐：cynicmusic · Dark Forest Theme（CC0）\n环境：LPC资源；完整作者与许可见工程 assets/environment/arrival/CREDITS.md\n马车：项目自制素材。角色无语音。"
	add_child(popup);popup.popup_centered(Vector2i(620,220));popup.confirmed.connect(popup.queue_free)

func show_line(index: int):
	line_index=index;shown=0;line_age=0
	var line=story.lines[index]
	speaker_label.text=line.speaker;body_label.text=line.text;body_label.visible_characters=0
	prepare_reading()
	speaker_label.add_theme_color_override("font_color",Color("b8c8d1") if line.kind=="narration" else Color("d3bc8a"))
	chapter.text="第一天 · "+{"road":"阴雨中的来路","forest":"普里森堡外层树林","castle":"雨中的城堡"}[line.section]
	hint_label.text="空格 / 回车 / 点击继续"
	# Trigger by stable cue identity, not by how long someone has been reading.
	# Seeking directly to the following spoken line also restores the shot.
	if index>=castle_cue_index and not triggered_events.has("reveal_castle"):
		triggered_events["reveal_castle"]=true
		landscape.begin_castle_reveal(coach.position.x+440,story.presentation_events.castle_reveal_seconds)
		arrival_distance=distance+140
	refresh_portrait()

func refresh_portrait():
	var cue=story.lines[line_index]
	var show=portraits_enabled and cue.kind=="dialogue" and silence_remaining<=0 and not completed
	portrait_frame.visible=show
	if not show: return
	var texture=PORTRAITS[cue.speaker]
	var crop=AtlasTexture.new();crop.atlas=texture
	crop.region=Rect2(100,60,904,1130) if cue.speaker=="西比拉" else Rect2(90,0,844,1000)
	portrait.texture=crop

func toggle_portraits():
	portraits_enabled=not portraits_enabled;portrait_button.text="立绘：开" if portraits_enabled else "立绘：关"
	refresh_portrait()

func start_window_silence():
	triggered_events["window_silence"]=true
	silence_remaining=story.presentation_events.window_silence_seconds
	silence_next_line=line_index+1
	dialogue.hide();portrait_frame.hide()

func advance_dialogue():
	if hud!=null:hud.capture_history()
	if paused or completed or finishing or silence_remaining>0 or elapsed<ESTABLISH_SECONDS: return
	if hud!=null and hud.reveal_or_page(): return
	if shown<story.lines[line_index].text.length():
		shown=story.lines[line_index].text.length();body_label.visible_characters=-1
		return
	if story.lines[line_index].get("on_leave","")=="window_silence" and not triggered_events.has("window_silence"):
		start_window_silence()
		return
	if line_index+1<story.lines.size(): show_line(line_index+1)
	else:
		finishing=true
		hint_label.text=""

func set_paused(value: bool):
	if closing: return
	paused=value;pause_panel.visible=value;pause_button.text="继续" if value else "暂停"
	rain.frozen=value;landscape.frozen=value;sound.pause_audio(value)

func toggle_auto():
	automatic=not automatic;auto_button.text="自动：开" if automatic else "自动：关"

func toggle_mute():
	sound.muted=not sound.muted;mute_button.text="声音：关" if sound.muted else "声音：开";sound.update_mix()

func _input(event):
	# The entire dialogue panel is one hit target, including text and padding.
	# Consume it once before child controls can intercept or duplicate a click.
	if dialogue==null or paused or not dialogue.visible: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if dialogue.get_global_rect().has_point(event.position):
			advance_dialogue()
			get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if paused:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: advance_dialogue();get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_ESCAPE: set_paused(not paused)
		elif event.physical_keycode==KEY_A: toggle_auto()
		elif event.physical_keycode==KEY_M: toggle_mute()
		elif event.physical_keycode==KEY_P: toggle_portraits()

func update_camera():
	camera.position=Vector2(roundf(coach.position.x+100),350)

func step(delta: float):
	if paused: return
	var old_elapsed=elapsed
	elapsed+=delta
	fade.color.a=1.0-clampf(elapsed/1.4,0,1)
	landscape.advance_reveal(delta)
	if silence_remaining>0:
		var spent=minf(delta,silence_remaining)
		silence_remaining=maxf(0,silence_remaining-spent)
		advance_world(spent,distance+18.0*spent)
		if silence_remaining<=0:
			show_line(silence_next_line)
			dialogue.show()
		return
	dialogue.visible=elapsed>=ESTABLISH_SECONDS and not completed
	var text_delta=maxf(0,elapsed-maxf(old_elapsed,ESTABLISH_SECONDS))
	line_age+=text_delta
	shown=minf(shown+text_delta*reading_speed(),reading_limit())
	body_label.visible_characters=int(shown)
	var cue=story.lines[line_index]
	if automatic and not finishing and not completed and line_age>=reading_time(): advance_dialogue()
	if silence_remaining>0: return
	cue=story.lines[line_index]
	var previous=40.0 if line_index==0 else story.lines[line_index-1].travel_to
	var progress=clampf(line_age/cue.read_seconds,0,1)
	var ceiling=arrival_distance if finishing else lerpf(previous,cue.travel_to,progress)
	if elapsed<ESTABLISH_SECONDS: ceiling=40.0*elapsed/ESTABLISH_SECONDS
	if triggered_events.has("reveal_castle"): ceiling=minf(ceiling,arrival_distance)
	advance_world(delta,ceiling)
	if finishing and distance>=arrival_distance and landscape.reveal_time>=story.presentation_events.castle_minimum_view_seconds and not completed:
		completed=true;dialogue.hide();portrait_frame.hide();sound.moving=false
		continuation_pending=true

func advance_world(delta: float,ceiling: float):
	var before=distance
	var speed=28.0
	if finishing: speed=24.0
	# Never move backwards after a manual skip or at the next cue boundary.
	distance=maxf(distance,minf(ceiling,distance+speed*delta))
	coach.position.x=160+distance
	coach.advance(distance-before,delta)
	sound.moving=distance-before>0.01
	var shade=0.0 if story.lines[line_index].section=="road" else 0.07
	world.modulate=world.modulate.lerp(Color(1-shade,1-shade,1-shade,1),minf(1,delta*0.7))
	update_camera()

func _process(delta):
	step(delta)
	if continuation_pending and not paused and not closing:
		continuation_clock+=delta
		fade.color.a=clampf((continuation_clock-0.4)/0.8,0,1)
		if continuation_clock>=1.2: continue_to_gate()

func continue_to_gate():
	if closing: return
	closing=true;set_process(false);rain.frozen=true
	get_tree().root.set_meta("opening_preferences",{"automatic":automatic,"portraits":portraits_enabled,"muted":sound.muted,"levels":sound.levels.duplicate()})
	sound.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().change_scene_to_file("res://scenes/opening_gate.tscn")

func replay_current_scene():
	get_tree().root.remove_meta("opening_ui_history")
	if closing: return
	closing=true;set_process(false);sound.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().reload_current_scene()

func request_quit():
	if closing: return
	closing=true;set_process(false);rain.frozen=true;sound.shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: request_quit()
