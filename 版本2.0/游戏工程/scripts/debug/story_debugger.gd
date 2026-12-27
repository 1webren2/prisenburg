extends Node
const Catalog=preload("res://scripts/debug/story_catalog.gd")
var entries=[]
var filtered=[]
var changes=[]
var overlay
var listing
var search
var groups
var details
var status
var order
var method
var launch_button
var resume_button
var changes_button
var badge
var current_entry={}
var loading=false
var previous_paused=false
func _ready():
	get_tree().root.set_meta("story_debug_session",true)
	entries=Catalog.build()
	changes=JSON.parse_string(FileAccess.get_file_as_string("res://data/debug/story_changes.json"))
	build_ui();filter_entries()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--debug-entry="):open_requested.call_deferred(arg.trim_prefix("--debug-entry="))
func open_requested(id):
	for e in entries:
		if e.id==id:launch(e);return
	status.text="该入口已移除，请重新选择。"
func game():
	var value=get_tree().current_scene
	return value if value!=self and is_instance_valid(value) else null
func button(text,callback,parent):
	var b=Button.new();b.text=text;b.pressed.connect(callback);b.custom_minimum_size.y=38;parent.add_child(b);return b
func build_ui():
	var canvas=CanvasLayer.new();canvas.layer=110;add_child(canvas)
	var base=Control.new();base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);base.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(base)
	var font=FontVariation.new();font.base_font=load("res://assets/ui/fonts/NotoSansSC.ttf");font.variation_opentype={2003265652:400.0}
	var theme=Theme.new();theme.default_font=font;theme.default_font_size=17;base.theme=theme
	var skin=StyleBoxFlat.new();skin.bg_color=Color("172126");skin.border_color=Color("879481");skin.set_border_width_all(1)
	theme.set_stylebox("panel","PanelContainer",skin)
	overlay=PanelContainer.new();base.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new();for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,22)
	overlay.add_child(margin);var col=VBoxContainer.new();col.add_theme_constant_override("separation",10);margin.add_child(col)
	var title=Label.new();title.text="普里森堡 · 剧情调试台";title.add_theme_font_size_override("font_size",25);col.add_child(title)
	var hint=Label.new();hint.text="选择位置直接进入 · 游戏中按 F8 返回 · 调试存档独立保存";col.add_child(hint)
	var filters=HBoxContainer.new();col.add_child(filters)
	search=LineEdit.new();search.placeholder_text="搜索人物、台词、任务或节点编号";search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;search.text_changed.connect(func(_v):filter_entries());filters.add_child(search)
	groups=OptionButton.new();groups.add_item("全部剧情")
	var seen=[]
	for e in entries:
		if e.group not in seen:seen.append(e.group);groups.add_item(e.group)
	groups.item_selected.connect(func(_i):filter_entries());filters.add_child(groups)
	changes_button=button("查看全部修改日志",show_all_changes,filters)
	var body=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",16);col.add_child(body)
	listing=ItemList.new();listing.custom_minimum_size.x=495;listing.size_flags_vertical=Control.SIZE_EXPAND_FILL;listing.item_selected.connect(select_entry);listing.item_activated.connect(func(_i):launch_selected());body.add_child(listing)
	var right=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(right)
	details=RichTextLabel.new();details.size_flags_vertical=Control.SIZE_EXPAND_FILL;details.bbcode_enabled=false;right.add_child(details)
	var controls=HBoxContainer.new();right.add_child(controls)
	order=OptionButton.new();order.add_item("蜡版先记家人");order.add_item("蜡版先记老师");controls.add_child(order)
	method=OptionButton.new();method.add_item("逐行写称呼");method.add_item("先列身份");controls.add_child(method)
	var footer=HBoxContainer.new();col.add_child(footer)
	launch_button=button("进入选中位置",launch_selected,footer)
	resume_button=button("返回当前游戏 · F8",close_menu,footer)
	button("从开头正常游玩",func():launch(entries.filter(func(e):return e.get("scene","")=="res://scenes/opening_carriage.tscn")[0]),footer)
	button("重启并载入修改",restart_debugger,footer)
	status=Label.new();status.size_flags_horizontal=Control.SIZE_EXPAND_FILL;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;footer.add_child(status)
	badge=Button.new();badge.text="F8 剧情调试";base.add_child(badge);badge.position=Vector2(965,75);badge.pressed.connect(open_menu);badge.hide()
func restart_debugger():
	if loading:return
	var args=PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"res://scenes/story_debugger.tscn"])
	if not current_entry.is_empty():args.append("--");args.append("--debug-entry="+current_entry.id)
	var pid=OS.create_process(OS.get_executable_path(),args,false)
	if pid<0:status.text="未能重启，请重新打开调试入口。";return
	get_tree().quit()
func filter_entries():
	if listing==null:return
	var term=search.text.strip_edges().to_lower();var group=groups.get_item_text(groups.selected)
	filtered=[];listing.clear()
	for e in entries:
		if groups.selected>0 and e.group!=group:continue
		if not term.is_empty() and not (e.id+e.title+e.text).to_lower().contains(term):continue
		filtered.append(e);listing.add_item(e.group+" · "+e.title);listing.set_item_tooltip(filtered.size()-1,e.title+"\n"+e.text)
	status.text="%d / %d 个入口"%[filtered.size(),entries.size()]
	resume_button.disabled=game()==null
	launch_button.disabled=filtered.is_empty()
	if not filtered.is_empty():listing.select(0);select_entry(0)
	else:details.text="没有匹配的剧情。可清空搜索或切换分类。"
func select_entry(index):
	current_entry=filtered[index]
	var e=current_entry
	details.text=e.title+"\n\n"+e.text+"\n\n节点："+e.id+"\n来源："+e.get("source","自主任务／实机状态")+"\n\n可检查的修改：\n"
	var matching=[]
	for change in changes:
		if change_matches(change,e):matching.append(format_change(change))
	details.text+="\n\n".join(matching) if not matching.is_empty() else "当前版本实机。此处暂无单独登记的修改说明。"
	details.text+="\n进入后可继续正常游玩；F8 随时切换。教学环节可在下方切换前夜方案。"
	details.scroll_to_line(0)

func change_matches(change: Dictionary,entry: Dictionary) -> bool:
	if entry.group in change.get("groups",[]) or entry.get("phase","") in change.get("phases",[]) or entry.id in change.get("entries",[]):return true
	for field in ["added","removed","changed"]:
		for node in change.get(field,[]):
			if node.id==entry.id:return true
	return false

func show_all_changes():
	var records=[]
	for change in changes:records.append(format_change(change))
	details.text="修改日志\n\n"+"\n\n".join(records)
	details.scroll_to_line(0)

func format_change(change: Dictionary) -> String:
	var lines: Array[String]=["• "+change.date+"  "+change.get("title",change.text)]
	if change.has("title"):lines.append(change.text)
	for field in [["added","新增节点"],["removed","删除节点"],["changed","调整与接续"]]:
		if not change.has(field[0]):continue
		var nodes: Array=change[field[0]]
		if nodes.is_empty():
			lines.append(field[1]+" · 无")
			continue
		lines.append(field[1])
		for node in nodes:
			lines.append("  "+node.id+"  "+node.text)
	return "\n".join(lines)
func open_menu():
	if loading:return
	var g=game()
	if g!=null:previous_paused=g.paused;g.set_paused(true);if "held" in g:g.held.clear()
	overlay.show();badge.hide();resume_button.disabled=g==null;search.grab_focus()
func close_menu():
	if loading or game()==null:return
	overlay.hide();badge.show();game().set_paused(previous_paused)
func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F8:
		if overlay.visible:close_menu()
		else:open_menu()
		get_viewport().set_input_as_handled()
func launch_selected():
	if current_entry.is_empty():return
	launch(current_entry)
func launch(e,selected_plan={}):
	if loading:return false
	loading=true;status.text="正在重建剧情状态…";launch_button.disabled=true
	await get_tree().process_frame
	var old=game()
	if old!=null:
		old.set_process(false)
		if "sound" in old:old.sound.shutdown()
		if "effects" in old:old.effects.shutdown()
		get_tree().root.remove_child(old);old.queue_free()
	for key in ["opening_preferences","opening_ui_history","castle_arrival_party"]:
		if get_tree().root.has_meta(key):get_tree().root.remove_meta(key)
	var scene=e.get("scene","res://scenes/player_chapter.tscn")
	if scene in ["visit","study"]:scene="res://scenes/player_chapter.tscn"
	var g=load(scene).instantiate();get_tree().root.add_child(g);get_tree().current_scene=g;g.set_process(false)
	g.automatic=true;g.sound.muted=true;g.sound.update_mix()
	var plan=selected_plan.duplicate() if not selected_plan.is_empty() else {"first":"etiquette" if order.selected==0 else "doctrine","method":"steps" if method.selected==0 else "whole"}
	if "checkpoint_ready" in g:g.checkpoint_ready=false
	var seek=false
	match e.type:
		"daily":
			Catalog.fixture(g,e.phase,e.region,plan)
			match e.kind:
				"knock":g.play_study()
				"stairs":g.stage.sibylla.position=Vector2(175,680)
				"journal":g.stage.sibylla.position=Vector2(585,685);g.interact();seek=true
				"collect":g.stage.sibylla.position=Vector2(635,700)
				"return":g.stage.sibylla.position=Vector2(500,735)
				"unpack":g.stage.sibylla.position=Vector2(505,900);g.interact("bed");seek=true
				"sleep":g.stage.sibylla.position=Vector2(505,900);g.interact();seek=true
				"dressing":g.stage.sibylla.position=Vector2(540,855);g.interact();seek=true
				"groom":
					# Start from the actual end of dressing before replaying
					# the move to the mirror.
					g.stage.sibylla.position=g.stage.DRESS_SPOT
					g.stage.animate_help(g.stage.get_meta("student"),1)
					g.finish_message("groom_start")
					seek=true
				"follow":g.stage.sibylla.position=Vector2(685,665);g.stage.get_meta("student").position=Vector2(670,590)
		"phase","planning","lesson":
			Catalog.fixture(g,e.phase,e.region,plan)
			if e.get("from_hall_stairs",false):
				g.place_player(g.stage.ARRIVAL)
				g.stage.sibylla.face(0)
				g.stage.update_visibility(0.0)
				g.stage.HallPlan.frame_player(g.camera,g.stage.sibylla,0.0)
			if e.type=="planning":
				g.stage.begin_writing()
				g.planning.open()
			if e.type=="lesson":
				g.prepared_lesson.begin();seek=true
		"cue":
			if e.scene=="visit":Catalog.fixture(g,"knock","bedroom",plan);g.play_visit()
			elif e.scene=="study":
				Catalog.fixture(g,"escort2","corridor2",plan);g.play_study()
			seek=true
		"notes":
			Catalog.fixture(g,"prepare" if e.block=="preparation" else "record","bedroom",plan)
			var items=[]
			for item in g.Notes.data[e.block]:items.append(["旁白" if e.block=="preparation" else "手记",item.text])
			if e.block=="diary":g.stage.begin_writing();g.journal.open(g,items)
			else:
				g.stage.begin_writing()
				g.say(items,"prep")
				seek=true
		"block":
			var where={"escort":["escort3","corridor3"],"help":["lead_child","child_room"],"morning":["dress","bedroom"],"child_response":["wake","corridor3"],"observation_8":["help_child","child_room"],"class_refusal":["class_try","classroom"],"class_intervention":["class_react","classroom"],"lesson_end":["class_continue","classroom"],"finished":["class_pack","classroom"]}.get(e.block,["record","bedroom"])
			Catalog.fixture(g,where[0],where[1],plan)
			if e.block=="dressing":
				Catalog.fixture(g,"help_child","child_room",plan);g.stage.sibylla.position=g.stage.DRESS_SPOT
			var result=e.block if e.block in ["escort","help","morning","child_response","class_refusal","class_intervention","lesson_end","finished"] else ""
			if e.block=="dressing":result="groom_start"
			if e.block=="help":
				g.stage.sibylla.position=g.stage.COMB_SPOT
				g.stage.get_meta("student").position=g.stage.MIRROR_SPOT
			if e.block=="observation_8":
				if e.line==0:Catalog.fixture(g,"wait_child","corridor3",plan);result="enter_child"
				g.say([g.Dialogues.data.blocks[e.block][e.line]],result);e=e.duplicate();e.seek_line=0
			else:
				if e.block=="observation_4":g.place_player(Vector2(490,825))
				if e.block=="observation_6":g.place_player(Vector2(370,550))
				if e.block=="finished":
					g.place_player(g.stage.supply_spot())
					g.stage.lesson_book.hide();g.stage.lesson_materials.hide()
				g.say(g.Dialogues.data.blocks[e.block],result)
			seek=true
	var reached=not seek
	if seek:
		for i in range(25000):
			if matches(g,e):reached=true;break
			g.step(0.1)
			if i%800==799:await get_tree().process_frame
	if not reached:
		get_tree().root.remove_child(g);g.queue_free();get_tree().current_scene=self
		loading=false;status.text="此节点未能重建，请选择相邻入口。";launch_button.disabled=false;return false
	g.automatic=false;g.sound.muted=false;g.sound.update_mix();g.set_process(true)
	if "checkpoint_ready" in g:g.checkpoint_ready=true
	previous_paused=false;loading=false;status.text="已进入："+e.title;launch_button.disabled=false
	overlay.hide();badge.show();return true
func matches(g,e):
	if e.type=="daily":
		if e.kind=="dressing":return g.mode=="message" and g.performance.action=="dress_child" and g.performance.age>0.45
		if e.kind=="groom":return g.mode=="message" and g.performance.action=="comb" and g.performance.age>0.45
		if e.kind=="unpack":return g.mode=="work" and g.work.get("kind","")=="unpack" and g.work.elapsed>0.6
		if e.kind=="journal":return g.mode=="journal"
		if e.kind=="sleep":return g.mode=="work" and g.stage.resting and g.work.elapsed>0.1
		return g.mode=="work" and g.work.elapsed>0.4
	if e.type=="lesson":return g.mode=="lesson" and g.prepared_lesson.stage_kind==e.kind and not g.prepared_lesson.moving()
	if e.type in ["block","notes"]:return g.mode=="message" and g.line_index==e.get("seek_line",e.line) and not g.performance.concealed()
	return not g.story.get("lines",[]).is_empty() and g.story.lines[g.line_index].id==e.cue
