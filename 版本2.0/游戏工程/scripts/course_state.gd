extends RefCounted
const CONTENT = preload("res://data/experiments/course_loop.json")
const EVIDENCE = ["lesson_plan","materials","student_work"]
const STAGES = ["locked","available","inspecting","preparing","reviewed","hunting_hook"]
var stage = "locked"
var seen: Array = []
var choice = ""
var spare = false
var door_open = false

func activate():
	if stage == "locked": stage = "available"

func enter():
	if stage == "available": stage = "inspecting"

func objective() -> String:
	match stage:
		"available": return "去走廊左侧教室检查课程（E开门，走过门槛）。"
		"inspecting": return "查看课程安排、材料柜、习作桌（%s/3）；齐后回教师桌决定处理方式。" % seen.size()
		"preparing": return "把备用讲义带回教师桌。" if spare else "到材料柜取一份备用讲义。"
		"reviewed": return "回到走廊，查看左侧墙上的便条。"
		"hunting_hook": return "本轮完成：课程结果影响后续便条；出猎玩法尚未接入。"
	return "先完成书房的记录归档。"

func interact(target: String) -> String:
	if stage == "locked": return "locked"
	if target == "notice":
		if stage in ["reviewed","hunting_hook"]:
			stage = "hunting_hook"
			return "brown_prepared" if choice == "prepare" else "brown_recorded"
		return "notice_wait"
	if target not in EVIDENCE: return "reviewed"
	if stage == "inspecting":
		if target == "lesson_plan" and seen.size() == 3: return "course_offer"
		if target not in seen: seen.append(target)
		return target
	if stage == "preparing":
		if target == "materials":
			if spare: return "already_taken"
			spare = true
			return "take_spare"
		if target == "lesson_plan":
			if not spare: return "need_spare"
			spare = false
			stage = "reviewed"
			return "return_spare"
		return "student_work"
	return "reviewed"

func choose(value: String) -> bool:
	if stage != "inspecting" or seen.size() != 3 or value not in ["prepare","record"]: return false
	choice = value
	stage = "preparing" if value == "prepare" else "reviewed"
	return true

func journal() -> String:
	var lines = ["\n—— 课程检查（试验）——"]
	for key in EVIDENCE:
		if key in seen: lines.append(CONTENT.data[key])
	if choice != "": lines.append("处理："+("补齐讲义" if choice == "prepare" else "仅记录问题"))
	if spare: lines.append("携带：一份备用讲义，尚未放回教师桌。")
	if stage in ["reviewed","hunting_hook"]: lines.append("材料已齐。" if choice == "prepare" else "材料仍有缺口，已记录。")
	return "\n".join(lines)

func serialize() -> Dictionary:
	return {"stage":stage,"seen":seen.duplicate(),"choice":choice,"spare":spare,"door_open":door_open}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size() != 5: return false
	var s = data.get("stage")
	var evidence = data.get("seen")
	var c = data.get("choice")
	if s not in STAGES or not evidence is Array or evidence.size() > 3: return false
	if not data.get("spare") is bool or not data.get("door_open") is bool: return false
	var unique = {}
	for key in evidence:
		if key not in EVIDENCE or unique.has(key): return false
		unique[key] = true
	if s in ["locked","available"] and (not evidence.is_empty() or c != "" or data.spare): return false
	if s == "locked" and data.door_open: return false
	if s == "inspecting" and (c != "" or data.spare): return false
	if s == "preparing" and (c != "prepare" or evidence.size() != 3): return false
	if s in ["reviewed","hunting_hook"] and (c not in ["prepare","record"] or evidence.size() != 3 or data.spare): return false
	stage = s
	seen = evidence.duplicate()
	choice = c
	spare = data.spare
	door_open = data.door_open
	return true
