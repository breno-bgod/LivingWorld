extends Control

const Character = preload("res://scripts/pixel_character.gd")
var portrait: Texture2D

func setup(player) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var idle := Character.get_frame(player.shirt, player.skin, player.pixel_hair, player.pixel_style_id, player.pixel_sex, player.pixel_age, 1, "idle", 0, "")
	var bust := idle.get_image().get_region(Rect2i(20, 8, 56, 56))
	var center := Vector2(27.5, 27.5)
	for y in bust.get_height():
		for x in bust.get_width():
			var fade := clampf(27.0 - Vector2(x, y).distance_to(center), 0.0, 1.0)
			var color := bust.get_pixel(x, y)
			if color.a > 0 and fade < 1.0:
				bust.set_pixel(x, y, Color(color, color.a * fade))
	portrait = ImageTexture.create_from_image(bust)
	queue_redraw()

func _draw() -> void:
	var center := size * .5
	var radius := minf(size.x, size.y) * .5 - 1.0
	draw_circle(center + Vector2(0, 2), radius, Color(.05,.035,.02,.75), true, -1, true)
	draw_circle(center, radius, Color("#201a12"), true, -1, true)
	draw_circle(center, radius - 4, Color("#433323"), true, -1, true)
	draw_circle(center - Vector2(4, 8), radius - 13, Color("#534438"), true, -1, true)
	if portrait:
		var half := Vector2.ONE * (radius - 5)
		draw_texture_rect(portrait, Rect2(center - half, half * 2), false)
	draw_arc(center, radius - 1, 0, TAU, 64, Color("#d7b482"), 2, true)
	draw_arc(center, radius - 4, .2, 3.65, 40, Color("#866544"), 1, true)
