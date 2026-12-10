extends RefCounted
# Metres are world units. Keep character collision sizes and the original
# simulation's house footprint; derive art size from the same standards.
const ADULT_HEIGHT := 1.65
const ADULT_RADIUS := .26
const DOOR_HEIGHT := 1.95
const SINGLE_STOREY := 4.25
const DOUBLE_STOREY := 6.1
const STUMP_MIN := .25
const STUMP_MAX := .52
const PROP_HEIGHTS := {"barrel":.78,"crate":.55,"bench":.48,"table":.90,"door":DOOR_HEIGHT,"window":.80,"bed":.82,"chair":.90,"bottle":.24,"mortar":.28,"plant":.55,"bread":.18,"flour":.48,"produce_red":.45,"produce_green":.45,"stall_blue":2.0,"stall_red":2.0,"stall_green":2.0,"stall_purple":2.0,"oven":1.40,"oven_empty":1.40,"shelf":1.45,"cabinet":1.65,"bookcase":1.70,"bread_display":1.20,"boat":.80,"crane":2.10,"rope":.28,"net":1.30,"screen":1.65,"chest":.64,"pool":.75,"well":1.55,"altar":1.12,"statue":1.65,"organ":2.15,"fountain":1.35,"globe":.90,"lantern":.48,"towel":.70}
static func prop_height(part: String,requested: float) -> float:
	return float(PROP_HEIGHTS.get(part,requested))
static func building_height(id: String) -> float:
	if id.begins_with("building_castle_"): return 10.0
	if id.begins_with("building_tower_"): return 8.0
	if id.begins_with("building_market_"): return 2.4
	if id=="building_wagon": return 2.5
	if id.begins_with("building_church_"): return 8.0
	if id=="building_windmill" or id=="building_observatory": return 7.0
	if id.contains("tall") or id.contains("spire") or id.contains("tower"): return DOUBLE_STOREY
	return SINGLE_STOREY if id.contains("small") or id.contains("thatch") else 5.2
