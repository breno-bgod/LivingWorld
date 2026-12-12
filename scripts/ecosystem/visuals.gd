extends Node3D
const WorldArt = preload("res://scripts/pixel_style.gd")
const Pixel = preload("res://scripts/pixel_character.gd")
const Motion = preload("res://scripts/animation/sprite_motion.gd")
const Art = preload("res://scripts/ecosystem/animal_art.gd")
const Species = preload("res://scripts/ecosystem/species.gd")
const GroundSprite = preload("res://scripts/animation/ground_sprite.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const MAX_VISIBLE := 24
const TARGET_INTERVAL := .35
const SIZE := {"rabbit": .68, "deer": 1.75, "wolf": 1.35, "goat": 1.18, "hen": .62, "tiger": 2.05}
const RESPONSE := {
	"rabbit": Vector3(7.5, 6.0, 4.3), "deer": Vector3(12.0, 9.0, 5.2),
	"wolf": Vector3(10.0, 3.4, 3.5), "goat": Vector3(7.0, 4.6, 3.5), "hen": Vector3(5.2, 3.4, 2.75),
	# Fase 9: o tigre não foge do jogador — ele é a ameaça. Os portões
	# aqui só valem para a presa que ele persegue (não usados p/ fugir).
	"tiger": Vector3(14.0, 3.0, 6.0),
}
const STRIDE := {"rabbit": .94, "deer": 1.48, "wolf": 1.31, "goat": 1.02, "hen": .57, "tiger": 1.85}

class AnimalSprite extends GroundSprite:
	var kind: String
	var size: float
	var direction := 2
	var cycle := 0.0
	var frame_key := ""
	var clock := 0.0
	var response := "wander"
	var calm_after := 0.0
	var alert_heading := Vector2.ZERO

var terrain
var nodes: Dictionary = {}
var elapsed := TARGET_INTERVAL

func clear() -> void:
	for sprite in nodes.values():
		if is_instance_valid(sprite):
			sprite.free()
	nodes.clear()
	elapsed = TARGET_INTERVAL

func tick(habitats: Dictionary, observer: Vector3, dt: float, overview: bool, hour: float, light: float) -> void:
	if overview:
		if not nodes.is_empty():
			clear()
		return
	elapsed += dt
	if elapsed >= TARGET_INTERVAL:
		elapsed = 0.0
		refresh_targets(habitats, observer, hour)
	var tint := WorldArt.sprite_light(light)
	for sprite: AnimalSprite in nodes.values():
		if sprite.visible:
			animate_animal(sprite, dt, tint)

func refresh_targets(habitats: Dictionary, observer: Vector3, hour: float) -> void:
	var candidates: Array = []
	var center := Vector2(observer.x, observer.z)
	for habitat in habitats.values():
		if center.distance_squared_to(habitat.center) > 170.0 * 170.0:
			continue
		for animal in habitat.animals:
			var seed := float(animal.id)
			# Keep short wander bouts between rest/foraging windows, staggered per animal.
			var local_time := hour * 4.5 + seed * .37
			var wander := floorf(local_time)
			var angle := seed * 2.399 + wander * 1.25
			var progress := fposmod(local_time, 1.0)
			var excursion := pow(maxf(0.0, sin(clampf((progress - .26) / .74, 0.0, 1.0) * PI)), 1.5)
			var point: Vector2 = animal.position + Vector2.from_angle(angle) * excursion * 3.2
			# Fase 12: animal domado nao passeia por conta propria —
			# o ponto dele e onde o mundo o colocou (segue/montado).
			if bool(animal.get("tamed", false)):
				point = animal.position
			if terrain.depth(point.x, point.y) > .12:
				point = animal.position
			var existing: AnimalSprite = nodes.get(animal.id)
			var visible_at := existing.point if is_instance_valid(existing) and existing.tracking else point
			var distance := visible_at.distance_squared_to(center)
			if distance <= 65.0 * 65.0 and terrain.depth(point.x, point.y) <= .12:
				candidates.append({"animal": animal, "point": point, "distance": distance})
	candidates.sort_custom(func(a, b): return a.distance < b.distance)
	var seen: Dictionary = {}
	for entry in candidates.slice(0, MAX_VISIBLE):
		var animal: Dictionary = entry.animal
		var id: int = animal.id
		var starting := not nodes.has(id)
		if starting:
			var sprite := AnimalSprite.new()
			sprite.kind = animal.kind
			sprite.direction = 2 if id % 2 else 6
			sprite.clock = float(id % 157) * .137
			Pixel.configure(sprite)
			add_child(sprite)
			nodes[id] = sprite
		var sprite: AnimalSprite = nodes[id]
		sprite.size = SIZE[animal.kind]
		if animal.age < Species.DATA[animal.kind].adult:
			sprite.size *= .65
		seen[id] = true
		set_animal_target(sprite, animal, entry.point, observer)
	for id in nodes.keys():
		if not seen.has(id):
			nodes[id].hide()
			nodes[id].queue_free()
			nodes.erase(id)

func set_animal_target(sprite: AnimalSprite, animal: Dictionary, wander: Vector2, observer: Vector3) -> void:
	var radius := clampf(sprite.size*.30, .15, .53)
	var height := sprite.size*.60
	if not sprite.tracking:
		sprite.track(Motion.resolve(sprite, terrain, wander, radius, height), TARGET_INTERVAL)
		if not sprite.tracking:
			return

	var point := sprite.point
	var away := point-Vector2(observer.x,observer.z)
	var distance := away.length()
	var gates: Vector3 = RESPONSE[sprite.kind]
	var factor := .62 if animal.domestic else 1.0
	var nearby_level: bool = absf(observer.y-terrain.height(point.x,point.y)) < 4.0
	var speed := 1.05
	var desired := wander
	# Fase 12: domado acompanha o ponto real sem fugir do jogador
	# e com rastreio rapido, para nao ficar para tras no trote.
	if bool(animal.get("tamed", false)):
		sprite.response = "mounted" if bool(animal.get("mounted", false)) else "follow"
		sprite.track(Motion.resolve(sprite, terrain, Vector2(animal.position), radius, height), TARGET_INTERVAL)
		return
	# Fase 9: o tigre é predador — não foge do jogador. A fuga visual
	# só vale para presa (e para o lobo, comportamento anterior).
	if nearby_level and distance < gates.y*factor and sprite.kind != "tiger":
		sprite.response = "flee"
		sprite.calm_after = sprite.clock+2.5
	if sprite.response=="flee" and sprite.clock<sprite.calm_after:
		speed = gates.z
		var heading := away.normalized() if distance > .1 else Vector2.from_angle(float(animal.id)*2.39996)
		desired = point+heading*(speed*TARGET_INTERVAL)
		desired = Vector2(animal.position)+(desired-Vector2(animal.position)).limit_length(32.0)
	elif nearby_level and distance < gates.x*factor:
		sprite.response = "alert"
		sprite.alert_heading = -away
		desired = point
	else:
		sprite.response = "wander"

	var limited := point.move_toward(desired, speed*TARGET_INTERVAL)
	var safe := Motion.resolve(sprite, terrain, limited, radius, height)
	if sprite.response=="flee" and safe.is_finite() and safe.distance_squared_to(point)<.045:
		for spin in [.90, -.90, 1.45, -1.45]:
			var alternate := point+away.normalized().rotated(spin)*speed*TARGET_INTERVAL
			var route := Motion.resolve(sprite, terrain, alternate, radius, height)
			if route.is_finite() and route.distance_squared_to(point)>.12 and route.distance_to(Vector2(observer.x,observer.z))>=distance-.12:
				safe = route
				break
	sprite.track(safe, TARGET_INTERVAL)

func animate_animal(sprite: AnimalSprite, dt: float, tint: Color) -> void:
	var move := sprite.advance(dt)
	var distance := move.length()
	var walking := distance > maxf(.00001, dt * .035)
	sprite.clock += dt
	if walking:
		sprite.direction = Pixel.direction(Vector3(move.x, 0, move.y))
		sprite.cycle = fposmod(sprite.cycle + distance / float(STRIDE[sprite.kind]), 1.0)
	elif sprite.response == "alert" and sprite.alert_heading.length_squared()>.01:
		sprite.direction = Pixel.direction(Vector3(sprite.alert_heading.x,0,sprite.alert_heading.y))
	var grazing := sprite.response == "wander" and sprite.kind != "wolf" and sprite.kind != "tiger" and fposmod(sprite.clock, 6.0) < 1.65
	var gait := "walk" if walking else ("forage" if grazing else "idle")
	var phase := sprite.cycle if walking else (fposmod(sprite.clock, 6.0) / 1.65 if grazing else fposmod(sprite.clock / 2.6, 1.0))
	var frame := mini(Art.STEPS - 1, floori(phase * Art.STEPS))
	var key := "%s/%d/%d" % [gait, frame, sprite.direction]
	if sprite.frame_key != key:
		sprite.texture = Art.texture(sprite.kind, frame, sprite.direction, gait)
		sprite.frame_key = key
	var p := sprite.point
	sprite.pixel_size = sprite.size / (Art.WIDTH * 2.0)
	var origin := (Art.GROUND - Art.HEIGHT * .5) / Art.WIDTH * sprite.size
	sprite.basis = Pixel.upright_basis()
	sprite.position = Vector3(p.x, terrain.height(p.x, p.y) + origin * sqrt(2.0), p.y)
	var size := Vector2(Art.WIDTH, Art.HEIGHT) * (sprite.pixel_size * 2.0)
	sprite.position.y += SurfaceSupport.sprite_lift(terrain, sprite.texture, sprite.global_transform, size)
	sprite.modulate = tint
