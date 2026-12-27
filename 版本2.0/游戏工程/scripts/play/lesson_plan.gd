extends RefCounted
const DEFAULT={"first":"etiquette","method":"steps"}
var game
var panel
var summary
var material
var draft={}
static func valid(value):
	return value is Dictionary and value.size()==2 and value.get("first") in ["etiquette","doctrine"] and value.get("method") in ["steps","whole"]
func open():
	game.performance.reset();game.mode="choice";game.held.clear();game.dialogue.hide();game.portrait_frame.hide()
	draft=game.lesson_plan.duplicate()
	if is_instance_valid(panel):panel.queue_free()
	panel=game.hud.panel();game.hud.add_child(panel);panel.size=Vector2(650,550);panel.position=(game.hud.size-panel.size)/2
	var column=game.hud.column(panel)
	column.add_child(game.hud.label("准备明日课程 · 称呼与问安",23))
	var books=HBoxContainer.new();column.add_child(books)
	books.add_child(game.hud.button("查看教典",func():material.text="教典留待之后讲解。第一堂课先讲如何见客、问安。"))
	books.add_child(game.hud.button("查看旧注解",func():material.text="旧注解里记着对家人、老师和仆从的几种称呼。"))
	material=game.hud.label("先查看材料，再把明日的安排写到蜡版上。",17);material.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(material)
	column.add_child(game.hud.label("蜡版上先记哪一类",19))
	var order=HBoxContainer.new();column.add_child(order)
	order.add_child(game.hud.button("先记家人",func():draft.first="etiquette";refresh()))
	order.add_child(game.hud.button("先记老师",func():draft.first="doctrine";refresh()))
	column.add_child(game.hud.label("记录方式",19))
	var methods=HBoxContainer.new();column.add_child(methods)
	methods.add_child(game.hud.button("按身份逐行写",func():draft.method="steps";refresh()))
	methods.add_child(game.hud.button("先列出身份，再填称呼",func():draft.method="whole";refresh()))
	summary=game.hud.label("",18);summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;summary.custom_minimum_size=Vector2(580,110);column.add_child(summary)
	var footer=HBoxContainer.new();column.add_child(footer)
	footer.add_child(game.hud.button("写下这份安排",confirm))
	footer.add_child(game.hud.button("暂时收起",func():panel.hide();game.stage.end_writing();game.free_control()))
	refresh();books.get_child(0).grab_focus()
func refresh():
	summary.text="先用登门见客的例子讲问安。\n"+("蜡版顺序：家人、老师、仆从。" if draft.first=="etiquette" else "蜡版顺序：老师、家人、仆从。")+"\n"+("每一行同时写身份和称呼。" if draft.method=="steps" else "先写三类身份，再补上各自的称呼。")
func confirm():
	if game.mode!="choice" or not valid(draft):return
	game.lesson_plan=draft.duplicate();panel.hide()
	var items=[]
	for entry in game.Notes.data.preparation:items.append(["旁白",entry.text])
	game.say(items,"prep")
