extends RefCounted

# Draw the forms at a shared design scale and rasterize with smooth edges.
var drawing := PackedStringArray()

func path(outline: String, color: Color) -> void:
	drawing.append('<path d="%s" fill="#%s"/>' % [outline, color.to_html(false)])

func oval(center: Vector2, radii: Vector2, color: Color) -> void:
	drawing.append('<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="#%s"/>' % [center.x, center.y, radii.x, radii.y, color.to_html(false)])

func polygon(points: Array[Vector2], color: Color) -> void:
	var pairs := PackedStringArray()
	for point in points:
		pairs.append('%.2f,%.2f' % [point.x, point.y])
	drawing.append('<polygon points="%s" fill="#%s"/>' % [' '.join(pairs), color.to_html(false)])

func stroke(points: Array[Vector2], width: float, color: Color) -> void:
	var pairs := PackedStringArray()
	for point in points:
		pairs.append('%.2f,%.2f' % [point.x, point.y])
	drawing.append('<polyline points="%s" fill="none" stroke="#%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round"/>' % [' '.join(pairs), color.to_html(false), width])

func transform(origin: Vector2, angle: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	drawing.append('<g transform="translate(%.2f %.2f) rotate(%.2f) scale(%.3f %.3f)">' % [origin.x, origin.y, angle, scale.x, scale.y])

func end_transform() -> void:
	drawing.append('</g>')

func bake(width: int, height: int, scale: float) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [width, height, width, height, ''.join(drawing)]
	var result := Image.new()
	if result.load_svg_from_string(svg, scale) != OK:
		return null
	return ImageTexture.create_from_image(result)
