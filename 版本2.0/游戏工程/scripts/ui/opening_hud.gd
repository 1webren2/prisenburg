extends Control
const GOLD=Color("cbb27b")
const INK=Color("172126")
const PAPER=Color("f1eadf")
var game
var font: Font
var font_scale=1.0
var rate=36.0
var opacity=0.97
var instant=false
var page_start=0
var page_end=0
var source=""
var page_boundaries: Array[int]=[]
var menu_shade: ColorRect
var tabs: TabContainer
var history_text: RichTextLabel
var history=[]
var cue_id=""
var return_button: Button
var body_holder: MarginContainer
var settings_path="user://prisenburg_2/ui.cfg"
var restoring=false
var layout_key=[]
var history_key=[]
var geometry_rebuilds=0

func skin(color: Color=INK) -> StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=color;s.border_color=Color("61706d");s.set_border_width_all(1)
	s.content_margin_left=24;s.content_margin_right=24;s.content_margin_top=16;s.content_margin_bottom=16
	return s
func label(text: String,size_px=20) -> Label:
	var l=Label.new();l.text=text;l.add_theme_font_size_override("font_size",size_px);return l
func button(text: String,callback: Callable) -> Button:
	var b=Button.new();b.text=text;b.custom_minimum_size=Vector2(100,40);b.pressed.connect(callback);return b
func panel() -> PanelContainer:
	var result=PanelContainer.new();result.add_theme_stylebox_override("panel",skin());return result
func column(parent: Node) -> VBoxContainer:
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",12);parent.add_child(v);return v
func setup(owner_game):
	game=owner_game;load_settings();texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var t=preload("res://scripts/ui/opening_theme.tres").duplicate(true)
	font=t.default_font
	t.set_color("font_color","Label",PAPER);t.set_color("default_color","RichTextLabel",PAPER)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s=skin(Color("243137") if state=="hover" else INK)
		s.content_margin_left=14;s.content_margin_right=14;s.content_margin_top=6;s.content_margin_bottom=6
		if state in ["focus","pressed"]: s.border_color=GOLD;s.set_border_width_all(2)
		if state=="disabled": s.bg_color=Color("1b2428")
		t.set_stylebox(state,"Button",s)
	t.set_color("font_color","Button",PAPER);t.set_color("font_focus_color","Button",GOLD)
	for tab_type in ["TabContainer","TabBar"]:
		t.set_stylebox("panel",tab_type,skin())
		for state in ["tab_selected","tab_unselected","tab_hovered","tab_focus"]:
			var tile=skin(Color("29383c") if state=="tab_selected" else INK)
			tile.content_margin_left=12;tile.content_margin_right=12;tile.content_margin_top=6;tile.content_margin_bottom=6
			if state in ["tab_selected","tab_focus"]:tile.border_color=GOLD
			t.set_stylebox(state,tab_type,tile)
		t.set_color("font_selected_color",tab_type,GOLD);t.set_color("font_unselected_color",tab_type,Color("bec7c5"))

	t.set_color("font_disabled_color","Button",Color("a7afab"));theme=t
	if get_tree().root.has_meta("opening_ui_history"): history=get_tree().root.get_meta("opening_ui_history")
	else: get_tree().root.set_meta("opening_ui_history",history)
	game.chapter=label("",20);add_child(game.chapter)
	game.chapter.position=Vector2(32,24)
	var top=HBoxContainer.new();add_child(top);top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left=-264;top.offset_right=-32;top.offset_top=20
	game.auto_button=button("自动：关",game.toggle_auto);top.add_child(game.auto_button)
	game.pause_button=button("菜单",func(): game.set_paused(not game.paused));top.add_child(game.pause_button)
	game.dialogue=panel();add_child(game.dialogue)
	game.dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	game.dialogue.offset_left=32;game.dialogue.offset_right=-32;game.dialogue.offset_top=-256;game.dialogue.offset_bottom=-24
	var v=column(game.dialogue);v.add_theme_constant_override("separation",6)
	game.speaker_label=label("",24);v.add_child(game.speaker_label)
	body_holder=MarginContainer.new();body_holder.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(body_holder)
	game.body_label=RichTextLabel.new();game.body_label.bbcode_enabled=false;game.body_label.scroll_active=false
	game.body_label.add_theme_font_override("normal_font",font);game.body_label.add_theme_font_size_override("normal_font_size",22)
	game.body_label.add_theme_constant_override("line_separation",4);body_holder.add_child(game.body_label)
	game.hint_label=label("空格 继续",16);game.hint_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;v.add_child(game.hint_label)
	for c in [v,body_holder,game.body_label,game.speaker_label,game.hint_label]:c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var accents=Node2D.new();game.dialogue.add_child(accents);accents.draw.connect(draw_accents.bind(accents));game.dialogue.resized.connect(accents.queue_redraw)
	game.portrait_frame=PanelContainer.new();add_child(game.portrait_frame)
	game.portrait_frame.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	game.portrait_frame.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	game.portrait_frame.offset_left=40;game.portrait_frame.offset_right=210;game.portrait_frame.offset_top=-496;game.portrait_frame.offset_bottom=-256
	game.portrait_frame.clip_contents=true;game.portrait_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	game.portrait=TextureRect.new();game.portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;game.portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	game.portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE;game.portrait_frame.add_child(game.portrait);game.portrait_frame.hide()
	# Compatible boundary panel: heading and replay stay as its first two rows.
	game.end_panel=panel();add_child(game.end_panel);var end=column(game.end_panel)
	end.add_child(label("当前内容至此",26));end.add_child(button("重播本段",game.replay_current_scene));end.add_child(button("退出游戏",game.request_quit));game.end_panel.hide()
	game.fade=ColorRect.new();game.fade.color=Color.BLACK;game.fade.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(game.fade);game.fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_shade=ColorRect.new();menu_shade.z_index=10;menu_shade.color=Color(0.01,0.02,0.025,0.72);menu_shade.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(menu_shade);menu_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);menu_shade.hide()
	game.pause_panel=panel();game.pause_panel.z_index=11;add_child(game.pause_panel);var settings=column(game.pause_panel)
	settings.add_child(label("普里森堡 · 暂停",26))
	return_button=button("继续游戏",func():game.set_paused(false));settings.add_child(return_button)
	if game.scene_file_path.get_file() in ["opening_carriage.tscn","opening_gate.tscn","opening_arrival.tscn"] and not get_tree().root.has_meta("story_debug_session"):
		var shortcuts=HBoxContainer.new();settings.add_child(shortcuts)
		shortcuts.add_child(button("跳到第一夜卧室",func():game.jump_to_first_room(false)))
		if preload("res://scripts/play/play_save.gd").read_slot("auto")!=null:
			shortcuts.add_child(button("读取上次进度",func():game.jump_to_first_room(true)))
	tabs=TabContainer.new();tabs.custom_minimum_size=Vector2(0,340);settings.add_child(tabs)
	var display=column(tabs);display.name="阅读"
	var scale_row=HBoxContainer.new();display.add_child(scale_row);scale_row.add_child(label("文字大小"))
	var sizes=OptionButton.new();for value in [100,125,150,200]:sizes.add_item(str(value)+"%")
	scale_row.add_child(sizes);sizes.item_selected.connect(func(index):font_scale=[1.0,1.25,1.5,2.0][index];apply_reading();save_settings())
	add_slider(display,"显字速度",10,70,rate,func(value):rate=value;save_settings())
	add_slider(display,"面板不透明度",0.8,1,opacity,func(value):opacity=value;apply_reading();save_settings())
	var toggle=CheckButton.new();toggle.text="文字立即显示";display.add_child(toggle);toggle.toggled.connect(func(value):instant=value;save_settings())
	game.portrait_button=button("立绘：开",func():game.toggle_portraits();save_settings());display.add_child(game.portrait_button)
	var audio=column(tabs);audio.name="声音"
	for spec in [["rain","环境"],["hooves","音效"],["music","音乐"]]:
		add_slider(audio,spec[1],0,1,game.sound.levels[spec[0]],func(value):game.adjust_volume(value,spec[0]);save_settings())
	game.mute_button=button("声音：开",func():game.toggle_mute();save_settings());audio.add_child(game.mute_button)
	var log_page=column(tabs);log_page.name="回看"
	history_text=RichTextLabel.new();history_text.bbcode_enabled=false;history_text.custom_minimum_size=Vector2(0,300);history_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;log_page.add_child(history_text)
	tabs.tab_changed.connect(func(_index):update_history())
	var help=column(tabs);help.name="操作"
	var instructions=label("空格 / 回车 / 点击：显字与继续
Esc：菜单与返回　Tab：切换控件
方向键：菜单导航与调整
A：自动　M：声音　P：立绘
回看只收录本次已显示的台词。",18);help.add_child(instructions)
	help.add_child(button("素材署名",game.show_credits))
	game.pause_panel.hide()
	sizes.select([1.0,1.25,1.5,2.0].find(font_scale));toggle.set_pressed_no_signal(instant)
	apply_reading();resized.connect(layout);layout()
func add_slider(parent: Node,title: String,minimum: float,maximum: float,value: float,callback: Callable):
	var row=HBoxContainer.new();parent.add_child(row);var title_label=label(title,18);title_label.custom_minimum_size.x=170;row.add_child(title_label)
	var slider=HSlider.new();slider.min_value=minimum;slider.max_value=maximum;slider.step=1 if maximum>1 else 0.01;slider.value=value;slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slider.custom_minimum_size=Vector2(130,32);row.add_child(slider)
	var number=label(str(roundi(value)) if maximum>1 else str(roundi(value*100))+"%",16);number.custom_minimum_size.x=52;row.add_child(number)
	slider.value_changed.connect(func(v):number.text=str(roundi(v)) if maximum>1 else str(roundi(v*100))+"%";callback.call(v))
func layout():
	if game==null:return
	var w=minf(560,size.x-64);var h=minf(500,size.y-64)
	game.pause_panel.position=(size-Vector2(w,h))/2;game.pause_panel.size=Vector2(w,h)
	game.end_panel.size=Vector2(360,180);game.end_panel.position=(size-game.end_panel.size)/2
	body_holder.add_theme_constant_override("margin_right",maxi(0,int(size.x-64-48-880)))
	if not source.is_empty(): paginate()
func apply_reading():
	if game==null:return
	game.body_label.add_theme_font_size_override("normal_font_size",roundi(22*font_scale))
	var s=skin();s.bg_color=Color(INK,opacity);game.dialogue.add_theme_stylebox_override("panel",s)
	if not source.is_empty():paginate()
func save_settings():
	if restoring:return
	var cfg=ConfigFile.new();cfg.set_value("reading","scale",font_scale);cfg.set_value("reading","rate",rate);cfg.set_value("reading","opacity",opacity);cfg.set_value("reading","instant",instant)
	cfg.set_value("display","portraits",game.portraits_enabled);cfg.set_value("audio","muted",game.sound.muted)
	for key in game.sound.levels:cfg.set_value("audio",key,game.sound.levels[key])
	DirAccess.make_dir_recursive_absolute("user://prisenburg_2");cfg.save(settings_path)
func load_settings():
	var cfg=ConfigFile.new();if cfg.load(settings_path)!=OK:return
	font_scale=float(cfg.get_value("reading","scale",1.0));font_scale=font_scale if font_scale in [1.0,1.25,1.5,2.0] else 1.0;rate=clampf(float(cfg.get_value("reading","rate",36.0)),10,70);opacity=clampf(float(cfg.get_value("reading","opacity",0.97)),0.8,1);instant=bool(cfg.get_value("reading","instant",false))
	game.portraits_enabled=bool(cfg.get_value("display","portraits",true));game.sound.muted=bool(cfg.get_value("audio","muted",false))
	for key in game.sound.levels:game.sound.set_level(key,float(cfg.get_value("audio",key,game.sound.levels[key])))
func begin_line():
	capture_history();source=game.story.lines[game.line_index].text;cue_id=game.story.lines[game.line_index].id;page_start=0;paginate()
func paginate():
	page_boundaries.clear();var width=minf(880,maxf(200,size.x-112))-24;var pixels=roundi(22*font_scale)
	var max_lines=3 if font_scale==1.0 else maxi(1,int(120.0/(font.get_height(pixels)+4)))
	var x=0.0;var lines=1;var start=0
	for i in range(source.length()):
		var advance=font.get_string_size(source[i],HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
		if source[i]=="\n" or x+advance>width:
			lines+=1;x=0
			if lines>max_lines:page_boundaries.append(i);start=i;lines=1
		x+=advance
	if start<source.length():page_boundaries.append(source.length())
	page_end=source.length()
	for boundary in page_boundaries:
		if boundary>page_start:page_end=boundary;break
func reveal_or_page() -> bool:
	# shown and action thresholds always stay in the ORIGINAL cue's index space.
	if page_end>=source.length() and page_start==0:return false
	if game.shown<page_end:
		game.shown=page_end
		if game.has_method("queue_reached_actions"):game.queue_reached_actions()
		sync();return true
	var stage=game.get("stage")
	if stage!=null and stage.has_method("action_busy") and stage.action_busy():return true
	if page_end<source.length():
		page_start=page_end
		for boundary in page_boundaries:
			if boundary>page_start:page_end=boundary;break
		game.line_age=0;sync();return true
	return false
func capture_history():
	if source.is_empty() or game==null:return
	var count=mini(int(game.shown),source.length());if count<=0:return
	var key=[cue_id,count,game.speaker_label.text]
	if key==history_key:return
	history_key=key
	var text=source.substr(0,count);var found=-1
	for i in range(history.size()):
		if history[i].id==cue_id:found=i;break
	var item={"id":cue_id,"speaker":game.speaker_label.text,"text":text}
	if found>=0:history[found]=item
	else:history.append(item)
func update_history():
	capture_history();var parts=PackedStringArray()
	for item in history:parts.append(item.speaker+"
"+item.text)
	history_text.text="

".join(parts) if not parts.is_empty() else "尚无已显示的台词。"
func sync():
	if game==null:return
	game.auto_button.text="自动：开" if game.automatic else "自动：关"
	game.portrait_button.text="立绘：开" if game.portraits_enabled else "立绘：关"
	game.mute_button.text="声音：关" if game.sound.muted else "声音：开"
	game.pause_button.text="返回" if game.paused else "菜单"
	menu_shade.visible=game.paused
	if game.pause_panel.visible!=game.paused:game.pause_panel.visible=game.paused
	game.auto_button.focus_mode=Control.FOCUS_NONE if game.paused else Control.FOCUS_ALL
	game.pause_button.focus_mode=Control.FOCUS_NONE if game.paused else Control.FOCUS_ALL
	if game.paused:
		if not game.pause_panel.has_meta("focused"):
			game.pause_panel.set_meta("focused",true);return_button.grab_focus();update_history()
	else:
		game.pause_panel.remove_meta("focused")
		var focused=get_viewport().gui_get_focus_owner()
		if focused!=null and game.pause_panel.is_ancestor_of(focused):focused.release_focus()
	if source.is_empty():return
	var key=[source,page_start,page_end,font_scale,size.x]
	if key!=layout_key:
		layout_key=key;geometry_rebuilds+=1
		var page_text=source.substr(page_start,page_end-page_start)
		var width=minf(880,maxf(200,size.x-112))-24;var pixels=roundi(22*font_scale)
		var lines=1;var used=0.0
		for ch in page_text:
			var advance=font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
			if used+advance>width:lines+=1;used=0
			used+=advance
		var height=clampf(103+lines*(font.get_height(pixels)+4),152,244)
		game.dialogue.offset_top=-24-height
		game.portrait_frame.offset_bottom=-24-height;game.portrait_frame.offset_top=-264-height
		game.body_label.text=page_text
	game.body_label.visible_characters=mini(int(game.shown)-page_start,page_end-page_start)
	if game.shown>=page_end:game.body_label.visible_characters=-1
	if game.dialogue.visible and not game.paused:
		game.hint_label.text="空格 继续阅读" if page_end<source.length() else ("自动播放中" if game.automatic else "空格 继续")
		var stage=game.get("stage")
		if stage!=null and stage.has_method("action_busy") and stage.action_busy():game.hint_label.text="等待动作完成"
	capture_history()
func _process(_delta):sync()
func _input(event):
	if game==null or not game.paused:return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB:
		var candidates=[]
		for c in game.pause_panel.find_children("*","Control",true,false):
			if c.is_visible_in_tree() and c.focus_mode==Control.FOCUS_ALL:candidates.append(c)
		if not candidates.is_empty():
			var current=candidates.find(get_viewport().gui_get_focus_owner())
			candidates[posmod(current+(-1 if event.shift_pressed else 1),candidates.size())].grab_focus()
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
		game.set_paused(false);get_viewport().set_input_as_handled()

func draw_accents(c: CanvasItem):
	var w=game.dialogue.size.x;var h=game.dialogue.size.y
	for anchor in [Vector2(5,5),Vector2(w-5,5),Vector2(5,h-5),Vector2(w-5,h-5)]:
		var dx=1 if anchor.x<w/2 else -1;var dy=1 if anchor.y<h/2 else -1
		c.draw_line(anchor,anchor+Vector2(14*dx,0),GOLD,2)
		c.draw_line(anchor,anchor+Vector2(0,14*dy),GOLD,2)
	c.draw_rect(Rect2(23,21,3,18),GOLD)
