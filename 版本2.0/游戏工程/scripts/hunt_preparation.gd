extends RefCounted
const CONTENT = preload("res://data/experiments/hunt_preparation.json")
const STAGES = ["locked","available","packing","ready","complete"]
var stage = "locked"
var route = ""
var crew = false
var item = ""
func activate():
	if stage == "locked": stage = "available"
func required_item() -> String:
	return "rope" if route == "forest" else ("ration" if route == "road" else "")
func route_name() -> String:
	return {"":"未选","forest":"林缘勘察","road":"沿路短巡"}[route]
func item_name() -> String:
	return {"":"未取","rope":"绳索","ration":"干粮"}[item]
func refresh():
	stage = "ready" if crew and item == required_item() and route != "" else "packing"
func choose_route(value: String) -> bool:
	if stage not in ["available","packing","ready"] or value not in ["forest","road"]: return false
	route = value
	refresh()
	return true
func take(value: String) -> bool:
	if stage not in ["packing","ready"] or value not in ["rope","ration"]: return false
	item = value
	refresh()
	return true
func roster() -> bool:
	if stage not in ["packing","ready"]: return false
	crew = true
	refresh()
	return true
func confirm() -> bool:
	if stage != "ready": return false
	stage = "complete"
	return true
func objective() -> String:
	if stage == "available": return "到走廊便条处选择出猎路线。"
	if stage == "complete": return "本轮准备完成；J查看结果。野外狩猎尚未接入。"
	if stage == "ready": return "回走廊便条处确认准备结果。"
	var missing = []
	if not crew: missing.append("到书桌核对队伍")
	if item != required_item(): missing.append("到物资柜取"+("绳索" if required_item() == "rope" else "干粮"))
	return "；".join(missing)+"。"
func journal(course_choice: String) -> String:
	return "\n—— 出猎准备（试验）——\n路线：%s\n队伍：%s\n物资：%s\n课程事务：%s\n准备：%s" % [route_name(),"占位名单已核对（无跟随NPC）" if crew else "未核对",item_name(),"讲义已齐" if course_choice == "prepare" else "讲义缺口仍未处理","已确认" if stage == "complete" else "尚未确认"]
func checklist() -> String:
	return "【准备清单】\n路线：%s\n人员名单：%s\n物资：%s（本路线需要%s）\n%s" % [route_name(),"已核对" if crew else "未核对",item_name(),"绳索" if required_item() == "rope" else "干粮",objective()]
func serialize() -> Dictionary:
	return {"stage":stage,"route":route,"crew":crew,"item":item}
func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size() != 4: return false
	var s = data.get("stage")
	var r = data.get("route")
	var c = data.get("crew")
	var i = data.get("item")
	if s not in STAGES or r not in ["","forest","road"] or not c is bool or i not in ["","rope","ration"]: return false
	if s in ["locked","available"]:
		if r != "" or c or i != "": return false
	else:
		if r == "": return false
		var ready = c and i == ("rope" if r == "forest" else "ration")
		if s == "packing" and ready: return false
		if s in ["ready","complete"] and not ready: return false
	stage = s
	route = r
	crew = c
	item = i
	return true
