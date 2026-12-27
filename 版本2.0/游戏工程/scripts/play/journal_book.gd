extends PanelContainer
var game
func open(g,entries):
	game=g
	for child in get_children():child.queue_free()
	size=Vector2(1000,590);position=(g.hud.size-size)/2
	var skin=StyleBoxFlat.new();skin.bg_color=Color("dbcfac");skin.border_color=Color("70543c");skin.set_border_width_all(8);skin.set_content_margin_all(28);add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();col.add_theme_constant_override("separation",16);add_child(col)
	var title=g.hud.label(entries[0][1],24);title.add_theme_color_override("font_color",Color("48382c"));col.add_child(title)
	var pages=HBoxContainer.new();pages.add_theme_constant_override("separation",30);pages.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(pages)
	for half in range(2):
		var text=g.hud.label("",21);text.add_theme_color_override("font_color",Color("493b30"));text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;pages.add_child(text)
		var parts=[]
		for i in range(1+half*2,mini(entries.size(),3+half*2)):parts.append(entries[i][1])
		text.text="\n\n".join(parts)
		if half==0:
			var crease=ColorRect.new();crease.color=Color("b7a580");crease.custom_minimum_size.x=3;pages.add_child(crease)
	col.add_child(g.hud.button("收起手记 · 空格 / 回车",close))
	g.mode="journal";g.dialogue.hide();g.portrait_frame.hide();show()
func close():
	if not visible or game.mode!="journal":return
	hide();game.stage.end_writing();game.free_control();game.finish_message("diary")
