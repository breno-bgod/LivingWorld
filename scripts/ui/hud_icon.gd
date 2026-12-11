extends Control

const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")

const CREAM := Color("#ecdfbc")
const SHADOW := Color("#29382e")

var symbol := ""
var tint := CREAM

func setup(icon: String, size_px: int, color: Color = CREAM) -> void:
	symbol = icon
	tint = color
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = MOUSE_FILTER_IGNORE

func line(coords: Array, width: float = 2.4) -> void:
	draw_polyline(points(coords), tint, width, true)

func fill(coords: Array, color: Color) -> void:
	draw_colored_polygon(points(coords), color)

func points(coords: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		result.append(Vector2(coords[i], coords[i+1]))
	return result

func _draw() -> void:
	var pixel := minf(size.x, size.y) / 32.0
	draw_set_transform((size - Vector2.ONE * pixel * 32.0) * .5, 0.0, Vector2.ONE * pixel)
	match symbol:
		"wear_head":
			fill([4,18,7,10,13,5,20,5,26,10,28,19,25,26,19,26,19,17,10,17,10,22,4,22], tint)
		"wear_armor", "wear_torso":
			fill([11,5,14,9,18,9,21,5,28,10,25,17,22,15,22,28,10,28,10,15,7,17,4,10], tint)
			if symbol == "wear_armor":
				line([12,15,16,19,20,15], 1.7)
				draw_line(Vector2(12,22), Vector2(20,22), SHADOW, 1.4, true)
		"wear_legs":
			fill([8,5,24,5,25,27,18,27,16,14,14,27,7,27], tint)
		"wear_gloves":
			fill([8,26,7,17,4,13,6,10,11,14,11,5,15,5,16,12,18,4,21,5,21,13,24,9,27,11,23,22,22,27], tint)
		"wear_boots":
			fill([10,4,21,4,21,17,26,20,28,20,28,27,6,27,6,21,10,17], tint)
			draw_line(Vector2(7,24), Vector2(26,24), SHADOW, 1.5, true)
		"axe":
			line([8,26,21,8], 3.4)
			fill([13,8,19,4,26,9,26,14,20,15,18,11], tint)
		"hand":
			line([10,23,6,16,8,14,13,18,13,7,16,5,17,13,20,6,22,8,21,15,25,11,27,14,24,22,21,26,13,26])
		"fish":
			fill([4,16,9,10,17,9,23,13,28,9,28,23,23,19,17,23,9,22], tint)
			draw_circle(Vector2(10,15), 1.5, SHADOW)
			draw_line(Vector2(16,10), Vector2(19,7), tint, 2.0, true)
		"jump":
			line([6,25,25,25])
			line([15.5,20,15.5,7], 3)
			line([9,13,15.5,6,22,13], 3)
		"dive":
			line([5,8,10,10,16,7,22,10,27,8])
			line([16,13,16,26], 2.7)
			line([10,20,16,26,22,20], 2.7)
		"fight":
			fill([6,15,9,10,10,6,14,5,16,8,19,6,22,8,25,8,27,11,25,21,19,26,11,26,9,22], tint)
			draw_line(Vector2(12,14), Vector2(22,13), SHADOW, 1.6, true)
		"run":
			line([14,6,17,12,20,16,23,19,28,20,28,25,10,25,7,22,11,18,10,10,14,6], 2.3)
			line([4,13,9,13], 1.9)
			line([2,19,7,19], 1.9)
		"pack":
			line([12,8,12,5,15,3,18,3,21,5,21,8], 2.0)
			line([9,9,23,9,26,13,26,26,23,29,9,29,6,26,6,13,9,9])
			line([7,17,16,20,26,17], 2.0)
			draw_circle(Vector2(16,21), 2.0, tint)
		"village":
			line([4,14,16,5,28,14], 2.7)
			line([7,13,7,26,25,26,25,13])
			line([13,26,13,19,19,19,19,26], 2.0)
		"map":
			draw_arc(Vector2(16,16), 12.2, 0, TAU, 36, tint, 2.2, true)
			fill([21,10,17,18,10,22,14,14], tint)
			draw_line(Vector2(13,19), Vector2(18,13), SHADOW, 1.0, true)
		"menu":
			line([7,9,25,9])
			line([7,16,25,16])
			line([7,23,25,23])
		"wood":
			fill([5,14,20,6,26,9,27,18,12,26,5,24], tint.darkened(.2))
			draw_circle(Vector2(10,20), 6.0, tint)
			draw_circle(Vector2(10,20), 3.2, tint.darkened(.24), false, 1.1, true)
			draw_line(Vector2(15,13), Vector2(23,9), tint.lightened(.18), 1.6, true)
		"board":
			fill([4,15,22,5,28,11,28,17,10,27,4,21], tint.darkened(.25))
			fill([4,15,22,5,28,11,10,21], tint)
			draw_line(Vector2(8,15), Vector2(23,7), tint.darkened(.25), 1.4, true)
		"stone":
			fill([4,20,9,10,18,6,27,11,29,21,23,26,10,27], tint.darkened(.26))
			fill([4,20,9,10,18,6,27,11,22,16,12,19], tint)
		"berry":
			draw_circle(Vector2(11,19), 6.5, tint)
			draw_circle(Vector2(21,18), 6.1, tint.darkened(.18))
			draw_circle(Vector2(16,24), 5.1, tint.darkened(.07))
			fill([16,15,15,8,20,4,24,6,23,10], Color("#a9bd87"))
		"water":
			fill([16,4,23,14,27,21,25,26,20,29,12,29,7,25,5,21,9,14], tint)
			draw_arc(Vector2(13,20), 4.2, 1.5, 3.3, 12, tint.lightened(.36), 2.0, true)
		"people":
			draw_circle(Vector2(16,10), 4.2, tint)
			draw_circle(Vector2(6.5,14), 2.4, tint.darkened(.17))
			draw_circle(Vector2(25.5,14), 2.4, tint.darkened(.17))
			line([8,26,8,22,12,18,20,18,24,22,24,26])
		"food":
			line([7,22,16,18,23,8,25,4], 2)
			fill([9,21,12,13,17,10,19,14,16,18], tint)
			fill([19,11,20,6,25,4,27,7,24,11], tint)
			line([7,27,15,27,22,24,27,19], 2.1)
		"coin":
			draw_circle(Vector2(16,16), 11, tint.darkened(.12))
			draw_circle(Vector2(16,16), 7.5, tint.lightened(.16), false, 1.2, true)
			draw_line(Vector2(16,12), Vector2(16,20), SHADOW, 2, true)
		"heart":
			fill([16,27,6,18,4,12,6,7,11,5,16,9,21,5,26,7,28,12,26,18], tint)
			draw_line(Vector2(7,11), Vector2(10,8), tint.lightened(.40), 2.1, true)
		"bolt":
			fill([17,3,7,18,14,18,11,30,25,12,17,12,21,3], tint)
			draw_line(Vector2(16,6), Vector2(11,14), tint.lightened(.40), 1.5, true)
		"journal":
			fill([4,7,11,7,16,10,21,7,28,7,28,25,21,25,16,28,11,25,4,25], tint)
			for y in [13,17,21]:
				draw_line(Vector2(7,y), Vector2(13,y+1), tint.darkened(.46), 1.2, true)
				draw_line(Vector2(19,y+1), Vector2(25,y), tint.darkened(.46), 1.2, true)
			draw_line(Vector2(16,10), Vector2(16,26), tint.darkened(.44), 1.5, true)
		"gear":
			var edge := PackedVector2Array()
			for i in 32:
				var radius := 12.5 if i % 4 in [1, 2] else 9.6
				edge.append(Vector2(16,16) + Vector2.from_angle(i * TAU / 32.0) * radius)
			draw_colored_polygon(edge, tint)
			draw_circle(Vector2(16,16), 4.4, Color("#312619"), true, -1, true)
		"calendar":
			fill([5,7,27,7,27,27,5,27], tint)
			for x in [10, 22]:
				draw_line(Vector2(x,4), Vector2(x,10), tint, 2.8, true)
			draw_line(Vector2(5,14), Vector2(27,14), tint.darkened(.5), 1.7, true)
			for x in [10, 16, 22]:
				draw_circle(Vector2(x,20), 1.4, tint.darkened(.56))
		"sun":
			draw_circle(Vector2(16,16), 6.8, tint, true, -1, true)
			for i in 8:
				var ray := Vector2.from_angle(i * TAU / 8.0)
				draw_line(Vector2(16,16) + ray * 9.4, Vector2(16,16) + ray * 13.4, tint, 1.9, true)
		"moon":
			fill([23,23,18,27,11,26,5,21,4,15,7,9,13,6,11,12,13,18,18,22], tint)
			fill([23,6,24,10,28,11,24,12,23,16,22,12,18,11,22,10], tint.lightened(.25))
		"leaf":
			fill([5,22,6,15,12,8,26,5,25,17,19,24,12,26], tint)
			draw_line(Vector2(5,28), Vector2(22,10), tint.darkened(.39), 1.5, true)
		"torch":
			draw_line(Vector2(12,28), Vector2(19,15), Color("#aa7747"), 4, true)
			fill([15,20,12,15,16,8,18,11,22,3,26,10,26,15,23,20], tint)
			fill([18,18,17,15,21,10,22,14,21,19], tint.lightened(.47))
		"temperature":
			line([13,19,13,7,15,4,18,4,20,7,20,19], 2.0)
			draw_circle(Vector2(16.5,22), 5.4, tint)
			draw_line(Vector2(16.5,11), Vector2(16.5,22), tint, 2.0, true)
		"cloud":
			fill([4,19,6,14,11,13,13,7,20,6,25,11,25,14,28,16,28,21,5,21], tint)
			for x in [10, 16, 22]:
				draw_line(Vector2(x,24), Vector2(x-2,28), tint, 1.8, true)
		"check", "square":
			var texture: Texture2D = KenneyTheme.CHECKED if symbol == "check" else KenneyTheme.UNCHECKED
			draw_texture_rect(texture, Rect2(1, 1, 30, 30), false)
		_:
			line([5,11,16,6,27,11,27,22,16,27,5,22,5,11,16,16,27,11])
			line([16,16,16,27], 1.8)
