extends SceneTree
var checks=0
var failures=0
var visual=false
func _initialize():run.call_deferred()
func check(ok: bool,message: String):
	checks+=1
	if not ok:failures+=1
	print("PASS: " if ok else "FAIL: ",message)
func photo(name: String):
	if not visual:return
	await process_frame;await process_frame;RenderingServer.force_draw()
	check(root.get_texture().get_image().save_png("res://artifacts/ui_"+name+".png")==OK,"render "+name)
func run():
	visual="--visual" in OS.get_cmdline_user_args()
	var s=load("res://scenes/opening_bedroom.tscn").instantiate();root.add_child(s)
	await process_frame;s.set_process(false);s.auto_continue_study=false;s.sound.muted=true
	var h=s.hud
	s.elapsed=2;s.fade.color.a=0
	print("METRICS: ",h.font.get_height(22)," body=",s.body_label.size," axes=",h.font.base_font.get_supported_variation_list()," variation=",h.font.variation_opentype)
	check(h.font.base_font.resource_path.ends_with("NotoSansSC.ttf"),"packaged Chinese font is used")
	check(s.auto_button.visible and s.pause_button.visible and not s.portrait_button.is_visible_in_tree(),"top bar retains auto and menu; portrait option is inside menu")
	check(s.pause_button.focus_mode==Control.FOCUS_ALL,"menu buttons support keyboard focus")
	s.shown=s.story.lines[0].text.length();h.sync()
	check(h.page_start==0 and h.page_end==s.story.lines[0].text.length(),"default font displays the current long narration without losing text")
	await process_frame
	print("CONTENT: ",s.body_label.get_content_height()," box=",s.body_label.size)
	check(s.body_label.get_content_height()<=s.body_label.size.y+1,"default long narration fits the actual text control")
	var rebuilds=h.geometry_rebuilds
	for i in range(1000):h.sync()
	check(h.geometry_rebuilds==rebuilds,"1000 unchanged display ticks reuse measured text layout")
	await photo("bedroom_default")
	h.font_scale=2;h.apply_reading();s.shown=0;h.sync()
	check(h.page_boundaries.size()>1,"200 percent text creates display pages")
	check(s.reading_time()<s.story.lines[0].read_seconds,"auto reading budgets only the current enlarged-text page")
	var all="";var current=s.line_index
	for i in range(30):
		s.advance_dialogue();h.sync()
		check(s.line_index==current,"revealing a page does not advance the source cue")
		check(s.body_label.get_content_height()<=s.body_label.size.y+1,"large text page fits its control")
		all+=s.body_label.text
		if h.page_end==h.source.length():break
		s.advance_dialogue();h.sync()
	check(all==s.story.lines[0].text,"all displayed pages reconstruct the exact original cue")
	await photo("large_text")
	# The next cue contains three ordered physical actions. Pages cannot queue
	# action markers beyond their own original-character boundary.
	s.advance_dialogue();s.shown=0;h.sync()
	check(s.story.lines[s.line_index].source_paragraph==113,"all pages complete before the furniture-action cue")
	s.advance_dialogue();h.sync()
	var allowed=[]
	for action in s.cue_actions():
		if s.action_threshold(action)<=s.shown:allowed.append(action.event)
	check(s.stage.queue==allowed,"only markers inside the revealed source range are queued")
	check(s.stage.queue.size()<3,"large-text first page cannot trigger all later actions")
	for i in range(1600):
		s.step(0.05);h.sync()
		if not s.stage.action_busy() and s.shown>=h.page_end:s.advance_dialogue()
		if s.story.lines[s.line_index].source_paragraph!=113:break
	check(s.stage.completed_actions==["stand_up","put_luggage","inspect_cabinet"],"200 percent paging completes every original action exactly once in order")
	s.set_paused(true);h.sync();var before=s.shown
	await process_frame
	check(s.pause_panel.visible and h.menu_shade.visible and h.return_button.has_focus(),"pause modal opens with initial keyboard focus")
	check(h.menu_shade.z_index<s.pause_panel.z_index and s.pause_panel.z_index>s.end_panel.z_index,"modal remains above the boundary card even when controllers reorder children")
	s.step(5);check(s.shown==before,"menu freezes reading and choreography")
	var key=InputEventKey.new();key.physical_keycode=KEY_TAB;key.pressed=true
	Input.parse_input_event(key);await process_frame
	check(s.pause_panel.is_ancestor_of(root.gui_get_focus_owner()),"Tab remains inside the active modal")
	await photo("pause_menu")
	h.tabs.current_tab=2;h.update_history()
	check(not h.history_text.text.contains(s.story.nodes.back().lines.back().text),"history contains no future dialogue")
	await photo("history")
	h.font_scale=1.25;h.rate=24;h.save_settings();h.font_scale=1;h.rate=36;h.load_settings()
	check(h.font_scale==1.25 and h.rate==24,"reading preferences round-trip through the isolated 2.0 config")
	h.font_scale=1;h.rate=36;h.save_settings();h.apply_reading()
	var old_line=s.line_index
	key=InputEventKey.new();key.physical_keycode=KEY_ESCAPE;key.pressed=true
	Input.parse_input_event(key);await process_frame;h.sync()
	check(not s.paused and s.line_index==old_line,"real Escape closes the menu without advancing dialogue")
	check(not h.menu_shade.visible,"resume removes the modal blocker")
	for dim in [Vector2i(1152,720),Vector2i(1280,800),Vector2i(1920,1080),Vector2i(960,600)]:
		root.size=dim;await process_frame;h.layout();h.sync()
		check(s.dialogue.get_global_rect().end.x<=root.get_visible_rect().size.x and s.dialogue.global_position.x>=0,"dialogue fits window "+str(dim))
		check(s.pause_panel.position.x>=0 and s.pause_panel.position.y>=0,"menu centers inside window "+str(dim))
	s.sound.shutdown();s.effects.shutdown();s.knock.stop();s.knock.stream=null
	await create_timer(0.2).timeout;s.queue_free();await process_frame
	print("UI RESULT: ",checks," checks, ",failures," failures");quit(1 if failures else 0)
