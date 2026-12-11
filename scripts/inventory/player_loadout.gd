extends RefCounted

const Items = preload("res://scripts/inventory/item_catalog.gd")
const SHORTCUTS := 10

var equipped: Dictionary = {}
var shortcuts: Dictionary = {}

func equip(item: String, bag: Dictionary) -> String:
	if not Items.EQUIPMENT.has(item) or int(bag.get(item, 0)) <= 0:
		return "Esse equipamento não está na mochila."
	var slot: String = Items.EQUIPMENT[item].slot
	if equipped.get(slot, "") == item:
		equipped.erase(slot)
		return "%s guardado na mochila." % item
	equipped[slot] = item
	return "Equipado · %s" % item

func has_equipped(item: String, bag: Dictionary) -> bool:
	return equipped.values().has(item) and int(bag.get(item, 0)) > 0

func assign(index: int, item: String, bag: Dictionary, from: int = -1) -> bool:
	if index < 0 or index >= SHORTCUTS or item.is_empty():
		return false
	if from >= 0:
		if from >= SHORTCUTS or shortcuts.get(from, "") != item:
			return false
		if from == index:
			return true
		var old: String = shortcuts.get(index, "")
		if old.is_empty():
			shortcuts.erase(from)
		else:
			shortcuts[from] = old
	elif int(bag.get(item, 0)) < 1:
		return false
	shortcuts[index] = item
	return true

func protection(bag: Dictionary) -> float:
	var value := 0.0
	for item in equipped.values():
		if int(bag.get(item, 0)) > 0:
			value += float(Items.EQUIPMENT.get(item, {}).get("armor", 0.0))
	return minf(.75,value)

func snapshot() -> Dictionary:
	return {"equipped":equipped.duplicate(), "shortcuts":shortcuts.duplicate()}

func restore(state: Dictionary, bag: Dictionary) -> void:
	equipped.clear()
	shortcuts.clear()
	var saved_gear: Variant = state.get("equipped", {})
	if saved_gear is Dictionary:
		for place in Items.GEAR_SLOTS:
			var item := str(saved_gear.get(place, ""))
			if Items.EQUIPMENT.get(item, {}).get("slot", "") == place and int(bag.get(item, 0)) > 0:
				equipped[place] = item
	var saved_slots: Variant = state.get("shortcuts", {})
	if saved_slots is Dictionary:
		for index in range(SHORTCUTS):
			var item: Variant = saved_slots.get(index, "")
			if item is String and not item.is_empty() and item.length() <= 100:
				shortcuts[index] = item
