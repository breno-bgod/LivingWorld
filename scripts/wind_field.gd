extends RefCounted

# Shared weather signal. Individual plants decide how quickly they respond.
var velocity := Vector2(0.55, 0.19)

func update(time: float, storm: float) -> void:
	var bearing := 0.34 + sin(time * 0.009) * 0.29
	var gust := 0.54 + 0.16 * sin(time * 0.41) + 0.09 * sin(time * 0.98 + 1.3)
	velocity = Vector2.from_angle(bearing) * gust * (1.0 + storm * 1.55)
