extends Control

const MAP_RIM = preload("res://assets/third_party/kenney_ui/adventure/minimap_ring_brown_detail.png")
const MAP_ARROW = preload("res://assets/third_party/kenney_ui/adventure/minimap_arrow_a.png")
const Discovery = preload("res://scripts/exploration.gd")
const Regions = preload("res://scripts/regions.gd")
const GOLD := Color("#e6ca8b")
const PAPER := Color("#eee3c6")
var discovery: Discovery
var world
var local_map := false
var focus := Vector2.ZERO
var position_on_map := Vector2.ZERO
var direction_on_map := Vector2.UP
var village := Vector2.ZERO
var span := 155.0
var dragging := false

func setup(model: Discovery, game_world, is_mini: bool) -> void:
	discovery = model
	world = game_world
	village = world.terrain.VILLAGE
	local_map = is_mini
	span = 56.0 if local_map else 155.0
	clip_contents = true
	focus_mode = Control.FOCUS_NONE if local_map else Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE if local_map else Control.MOUSE_FILTER_STOP

func update_player(position_3d: Vector3, facing: Vector3) -> void:
	position_on_map = Vector2(position_3d.x, position_3d.z)
	direction_on_map = Vector2(facing.x, facing.z).normalized()
	if local_map:
		focus = position_on_map
	queue_redraw()

func recenter() -> void:
	focus = position_on_map
	queue_redraw()

func zoom_by(factor: float) -> void:
	span = clampf(span * factor, 28.0, 240.0) if local_map else clampf(span * factor, 45.0, 1024.0)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(.81 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.23)
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		focus -= event.relative * metres_per_screen_pixel()
		focus = focus.clamp(Vector2.ZERO, Vector2.ONE * float(discovery.terrain.SIZE))
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		focus -= event.relative * metres_per_screen_pixel()
		focus = focus.clamp(Vector2.ZERO, Vector2.ONE * float(discovery.terrain.SIZE))
		queue_redraw()
		accept_event()

func metres_per_screen_pixel() -> float:
	return span / maxf(1.0, minf(size.x, size.y))

func _draw() -> void:
	if discovery == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var font := get_theme_default_font()
	var ground_side := float(discovery.terrain.SIZE)
	var metre := metres_per_screen_pixel()
	var coverage := Rect2(focus - size * metre * .5, size * metre)
	var source := coverage.intersection(Rect2(Vector2.ZERO, Vector2.ONE * ground_side))
	if local_map:
		draw_minimap(ground_side, metre, coverage)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Discovery.UNKNOWN.darkened(.18))
	if source.has_area():
		var screen := Rect2((source.position - coverage.position) / metre, source.size / metre)
		var tile := ground_side / Discovery.CELLS
		draw_texture_rect_region(discovery.texture, screen, Rect2(source.position / tile, source.size / tile))
	# Grid lines provide orientation even before the player has charted the land.
	var grid_step := 20.0 if span <= 130.0 else (50.0 if span <= 280.0 else 100.0)
	var grid_color := Color(.89, .87, .71, .13)
	for x in range(floori(coverage.position.x / grid_step) + 1, ceili(coverage.end.x / grid_step)):
		var px := (x * grid_step - coverage.position.x) / metre
		draw_line(Vector2(px, 0), Vector2(px, size.y), grid_color)
	for y in range(floori(coverage.position.y / grid_step) + 1, ceili(coverage.end.y / grid_step)):
		var py := (y * grid_step - coverage.position.y) / metre
		draw_line(Vector2(0, py), Vector2(size.x, py), grid_color)
	if span < 340.0:
		draw_lots(world.society.houses, coverage, metre)
		for region in world.continent.visuals.active.values():
			draw_lots(region.houses, coverage, metre)
	# Fase 11: lugares descobertos (losango) + perigo por regiao ja
	# conhecida. Lugar nao descoberto nao aparece — e descoberta.
	draw_poi_markers(coverage, metre, font, true)
	for region_id in Regions.REGIONS:
		var region: Dictionary = Regions.REGIONS[region_id]
		var center: Vector2 = region["center"]
		if not discovery.contains(center):
			continue
		var mark := (center - coverage.position) / metre
		if not Rect2(Vector2(10, 14), size - Vector2(20, 28)).has_point(mark):
			continue
		var danger := int(region.get("danger", 0))
		var tint := Color("#a6c47b") if danger == 0 else (Color("#e6ca8b") if danger == 1 else (Color("#e09a5a") if danger == 2 else Color("#d96a5a")))
		draw_circle(mark, 3.0, tint, true, -1, true)
		if span <= 560.0:
			draw_string(font, mark + Vector2(6, -6), "%s · perigo %d" % [String(region["name"]), danger], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
	var you := (position_on_map - coverage.position) / metre
	var village_mark := (village - coverage.position) / metre
	if discovery.contains(village) and Rect2(Vector2(8, 12), size - Vector2(16, 24)).has_point(village_mark):
		draw_circle(village_mark, 4.2, Color("#39362c"), true, -1, true)
		draw_circle(village_mark, 2.6, GOLD, true, -1, true)
		if not local_map and village.distance_to(position_on_map) / metre > 15.0:
			var title := "Vila inicial"
			var title_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var x := clampf(village_mark.x+8, 8, size.x-title_width-8)
			var y := village_mark.y-5
			if Rect2(x-12, y-23, title_width+24, 31).has_point(you):
				y -= 18
			draw_string(font, Vector2(x, maxf(y, 17)), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	if Rect2(Vector2(6, 6), size - Vector2(12, 12)).has_point(you):
		draw_circle(you, 10.0, Color("#253238"), true, -1, true)
		draw_circle(you, 8.0, PAPER, false, 1.0, true)
		draw_player_arrow(you, 15.0)
	var north := Vector2(size.x - 23.0, 22.0)
	draw_circle(north, 13.0, Color("#2e3935"), true, -1, true)
	draw_string(font, north + Vector2(-4.6, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	if not local_map:
		var width := grid_step / metre
		var base := Vector2(16, size.y - 17)
		draw_rect(Rect2(base - Vector2(8, 25), Vector2(width + 16, 31)), Color(.10, .16, .17, .82))
		draw_line(base, base + Vector2(width, 0), PAPER, 1.5)
		for x in [0.0, width]:
			draw_line(base + Vector2(x, -4), base + Vector2(x, 3), PAPER, 1.5)
		draw_string(font, base - Vector2(0, 7), "%d m" % roundi(grid_step), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)

func draw_minimap(ground_side: float, metre: float, coverage: Rect2) -> void:
	var center := size * .5
	var radius := minf(center.x, center.y) - 3
	var inner_radius := radius - 4.0
	var rim := Color("#d8b782")
	draw_circle(center + Vector2(0, 2), radius + 1, Color(.08,.053,.027,.8), true, -1, true)
	draw_circle(center, radius, Color("#2b2115"), true, -1, true)
	draw_circle(center, inner_radius, Discovery.UNKNOWN, true, -1, true)
	var boundary := PackedVector2Array()
	for i in 72:
		boundary.append(center + Vector2.from_angle(i * TAU / 72) * inner_radius)
	var bounds := Rect2(Vector2.ZERO, Vector2.ONE * ground_side)
	var visible: Array[PackedVector2Array] = [boundary]
	if not bounds.encloses(coverage):
		var lo := -coverage.position / metre
		var hi := (bounds.end - coverage.position) / metre
		var edge := PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)])
		visible = Geometry2D.intersect_polygons(boundary, edge)
	for polygon in visible:
		var texcoords := PackedVector2Array()
		for point in polygon:
			texcoords.append((coverage.position + point * metre) / ground_side)
		draw_polygon(polygon, PackedColorArray([Color.WHITE]), texcoords, discovery.texture)
	if span < 340.0:
		draw_lots(world.society.houses, coverage, metre)
		for region in world.continent.visuals.active.values():
			draw_lots(region.houses, coverage, metre)
	var village_mark := (village - coverage.position) / metre
	if discovery.contains(village) and village_mark.distance_to(center) < inner_radius - 6 and village_mark.distance_to(center) > 13:
		draw_circle(village_mark, 4.4, Color("#34281e"), true, -1, true)
		draw_circle(village_mark, 2.6, rim, true, -1, true)
	draw_poi_markers(coverage, metre, get_theme_default_font(), false)
	var diameter := Vector2.ONE * (radius+1.0) * 2.0
	draw_texture_rect(MAP_RIM, Rect2(center-diameter*.5, diameter), false)
	draw_player_arrow(center, 25.0)
	var north := center - Vector2(0, radius - 3)
	draw_circle(north, 10, Color("#231c13"), true, -1, true)
	draw_string(get_theme_default_font(), north + Vector2(-12, 4.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 13, rim)

func draw_player_arrow(center: Vector2, diameter: float) -> void:
	var heading := direction_on_map if direction_on_map.length_squared() > .01 else Vector2.UP
	var extent := Vector2.ONE * diameter
	draw_set_transform(center, Vector2.UP.angle_to(heading))
	draw_texture_rect(MAP_ARROW, Rect2(-extent*.5, extent), false, GOLD)
	draw_set_transform(Vector2.ZERO)

## Fase 11: marcadores dos lugares descobertos (world.poi_markers).
func draw_poi_markers(coverage: Rect2, metre: float, font: Font, with_labels: bool) -> void:
	if world == null or not world.has_method("poi_markers"):
		return
	for marker in world.poi_markers():
		if not bool(marker.get("discovered", false)):
			continue
		var at: Vector2 = (Vector2(marker["point"]) - coverage.position) / metre
		if local_map:
			if at.distance_to(size * .5) > minf(size.x, size.y) * .5 - 8:
				continue
		elif not Rect2(Vector2(8, 12), size - Vector2(16, 24)).has_point(at):
			continue
		var diamond := PackedVector2Array([at + Vector2(0, -6), at + Vector2(5, 0), at + Vector2(0, 6), at + Vector2(-5, 0)])
		# Fase 14: gruta explorada (fundo alcançado) ganha cor e
		# selo próprios — descoberto é a boca, explorado é o fundo.
		var explored := bool(marker.get("explored", false))
		draw_colored_polygon(diamond, Color("#ffd98a") if explored else Color("#7fd4c1"))
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color("#1d2b26"), 1.0, true)
		if with_labels and span <= 560.0:
			draw_string(font, at + Vector2(8, 4), String(marker["name"]) + (" · explorada" if explored else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe9b8") if explored else Color("#bfe8dc"))

func draw_lots(houses: Array, coverage: Rect2, metre: float) -> void:
	for house in houses:
		if not house.has_meta("footprint"):
			continue
		var point := Vector2(house.position.x, house.position.z)
		if not coverage.grow(5.0).has_point(point) or not discovery.contains(point):
			continue
		var half: Vector2 = house.get_meta("footprint") * .5
		var footprint := PackedVector2Array()
		for corner in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]:
			var world_corner := point + Vector2(corner).rotated(-float(house.rotation.y))
			if local_map and ((world_corner - coverage.position) / metre).distance_to(size * .5) > minf(size.x, size.y) * .5 - 8:
				break
			if discovery.contains(world_corner):
				footprint.append((world_corner - coverage.position) / metre)
		if footprint.size() == 4:
			draw_colored_polygon(footprint, Color("#c5a476") if not house.get_meta("ruined", false) else Color("#8e8070"))
			footprint.append(footprint[0])
			draw_polyline(footprint, Color("#4c493a"), 1.0, true)
