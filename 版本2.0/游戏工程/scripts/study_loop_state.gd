extends RefCounted

# 临时玩法数据与正式文本、1.0 存档完全分离。
const CONTENT = preload("res://data/experiments/study_loop.json")
const ID = "study_records_experiment_v1"
const VERSION = 2
const STAGES = ["start","noticed","chosen","collected","returned","complete"]
var stage = "start"
var approach = ""
var inspected: Array = []

func objective() -> String:
	return CONTENT.data.objectives[stage]

func period() -> String:
	return "午后" if stage == "complete" else "上午"

func activity() -> String:
	if stage == "complete": return "整理归档记录" if approach == "together" else "复核归档记录"
	if approach == "together": return "在书桌旁等待核对"
	return "整理书册"

func npc_position() -> Vector2:
	return Vector2(570,438) if approach == "together" or stage == "complete" else Vector2(540,480)

func choose(value: String) -> bool:
	if stage != "collected" or value not in ["together","solo"]: return false
	approach = value
	stage = "chosen"
	return true

func interact(target: String) -> String:
	if target == "desk":
		if stage == "start":
			stage = "noticed"
			return "desk_start"
		if stage == "noticed": return "desk_reminder"
		if stage == "collected": return "desk_locked"
		if stage == "chosen":
			stage = "returned"
			return "desk_"+approach
		return "desk_returned" if stage == "returned" else "desk_complete"
	if target.begins_with("bookshelf"):
		if target not in ["bookshelf0","bookshelf1","bookshelf2"]: return "observe"
		if stage == "start": return "shelf_early"
		if not target in inspected: inspected.append(target)
		if stage == "noticed":
			if target != "bookshelf1": return "shelf_wrong_"+target
			stage = "collected" if approach == "" else "chosen"
			return "shelf_found"
		return "shelf_repeat"
	if target == "sibylla":
		if stage == "start": return "shelf_early"
		if stage == "noticed": return "npc_hint"
		if stage == "collected": return "npc_offer"
		if stage == "returned":
			stage = "complete"
			return "npc_complete_"+approach
		if stage == "complete": return "npc_repeat_"+approach
		return "npc_wait"
	return "observe"

func serialize() -> Dictionary:
	return {"stage":stage,"approach":approach,"inspected":inspected.duplicate()}

func journal() -> String:
	if stage == "start": return "尚无线索。先查看书桌上的记录夹。"
	var lines = ["记录夹：缺少 B-02《物资清单》，存放位置为同编号书柜。"]
	for shelf in ["bookshelf0","bookshelf1","bookshelf2"]:
		if shelf in inspected: lines.append(CONTENT.data.journal_shelves[shelf])
	if stage in ["collected","chosen"]: lines.append("随身携带：B-02 物资清单（尚未归档）。")
	if approach != "": lines.append("处理方式："+("共同核对" if approach == "together" else "独自归档"))
	if stage in ["returned","complete"]: lines.append("归档：清单已放回书桌，不再随身携带。")
	if stage == "complete": lines.append("结果："+activity()+"；时间为午后。")
	return "\n".join(lines)

func restore_legacy(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 2: return false
	var s = value.get("stage","")
	var a = value.get("approach","")
	if s not in STAGES: return false
	if (s in ["start","noticed"] and a != "") or (s not in ["start","noticed"] and a not in ["together","solo"]): return false
	stage = "noticed" if s == "chosen" else ("chosen" if s == "collected" else s)
	approach = a
	inspected = ["bookshelf1"] if s in ["collected","returned","complete"] else []
	return true

func restore(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 3: return false
	var s = value.get("stage","")
	var a = value.get("approach","")
	var shelves = value.get("inspected")
	if s not in STAGES: return false
	if not shelves is Array or shelves.size() > 3: return false
	var unique = {}
	for shelf in shelves:
		if shelf not in ["bookshelf0","bookshelf1","bookshelf2"] or unique.has(shelf): return false
		unique[shelf] = true
	if s in ["start","collected"]:
		if a != "": return false
	elif s == "noticed":
		if a not in ["","together","solo"]: return false
	elif a not in ["together","solo"]: return false
	if s == "start" and not shelves.is_empty(): return false
	if s in ["collected","chosen","returned","complete"] and not "bookshelf1" in shelves: return false
	if s == "noticed" and "bookshelf1" in shelves: return false
	stage = s
	approach = a
	inspected = shelves.duplicate()
	return true
