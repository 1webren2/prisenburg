extends RefCounted
static func select_entries(entries,facts):
	var result=[]
	for entry in entries:
		if entry.id=="day1_197" and not facts.get("luggage",false):continue
		if entry.id=="day1_199" and not facts.get("book",false):continue
		result.append(entry)
	return result
