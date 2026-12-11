extends Control

const LABELS := ["N", "NE", "L", "SE", "S", "SO", "O", "NO"]
const GOLD := Color("#f0c985")
const PAPER := Color("#f4e7cc")
var heading := 0.0
var target_heading := 0.0
var initialized := false

func update_heading(facing: Vector3, delta: float = 0.0) -> void:
	if Vector2(facing.x, facing.z).length_squared() < .01:
		return
	target_heading = atan2(facing.x, -facing.z)
	var next := target_heading if not initialized or delta <= 0 else lerp_angle(heading, target_heading, 1.0-exp(-14.0*delta))
	initialized = true
	if absf(angle_difference(heading, next)) > .0001:
		heading = next
		queue_redraw()

func cardinal() -> String:
	return LABELS[posmod(roundi(target_heading / (PI*.25)), 8)]

func _draw() -> void:
	var font := get_theme_default_font()
	var center := size.x*.5
	var degrees := rad_to_deg(heading)
	var pixels_per_degree := size.x/186.0
	for step in range(ceili((degrees-93.0)/15.0), floori((degrees+93.0)/15.0)+1):
		var x := center+(float(step)*15.0-degrees)*pixels_per_degree
		var major := step%3==0
		var fade := smoothstep(2.0,23.0,minf(x,size.x-x))*smoothstep(28.0,44.0,absf(x-center))
		var color := Color(PAPER, (.86 if major else .58)*fade)
		draw_line(Vector2(x,25 if major else 28), Vector2(x,33), color, 1.0, true)
		if major:
			draw_string(font,Vector2(x-16,18),LABELS[posmod(floori(step/3.0),8)],HORIZONTAL_ALIGNMENT_CENTER,32,13,color)
	draw_rect(Rect2(center-29,4,58,22),Color("#2d2215"))
	draw_string(font,Vector2(center-28,19),"%s %03d°" % [cardinal(),posmod(roundi(rad_to_deg(target_heading)),360)],HORIZONTAL_ALIGNMENT_CENTER,56,12,GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(center,27), Vector2(center+4,33), Vector2(center-4,33)]),GOLD)
