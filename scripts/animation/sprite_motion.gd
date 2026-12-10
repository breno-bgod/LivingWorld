extends RefCounted
# Sprite-only actors have no CharacterBody. Sweep a small physical proxy
# against layer 1 (structures), and keep the last safe ground position.
static func resolve(sprite: Sprite3D, terrain, target: Vector2, radius: float, height: float) -> Vector2:
	if not sprite.is_inside_tree(): return target
	var space := sprite.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius=radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1
	query.collide_with_areas=false
	var start: Vector2=sprite.get_meta("safe_ground",target)
	var y: float=terrain.height(start.x,start.y)+maxf(radius+.12,height*.5)
	query.transform=Transform3D(Basis.IDENTITY,Vector3(start.x,y,start.y))
	if not space.intersect_shape(query,1).is_empty():
		# Only recover initial/streamed-in overlap by finding a nearby clear spot.
		var found:=false
		for i in range(8):
			var q:=start+Vector2.from_angle(float(i)*TAU/8.0)*maxf(.6,radius*3.0)
			var h: float=terrain.height(q.x,q.y)+maxf(radius+.12,height*.5)
			query.transform=Transform3D(Basis.IDENTITY,Vector3(q.x,h,q.y))
			if space.intersect_shape(query,1).is_empty():
				start=q
				found=true
				break
		if not found: return Vector2(INF,INF)
	var dest_y: float=terrain.height(target.x,target.y)+maxf(radius+.12,height*.5)
	var from_y: float=terrain.height(start.x,start.y)+maxf(radius+.12,height*.5)
	query.transform=Transform3D(Basis.IDENTITY,Vector3(start.x,from_y,start.y))
	query.motion=Vector3(target.x-start.x,dest_y-from_y,target.y-start.y)
	var result:=space.cast_motion(query)
	var fraction:=float(result[0]) if result.size()>0 else 0.0
	var safe:=start.lerp(target,clampf(fraction,0.0,1.0))
	sprite.set_meta("safe_ground",safe)
	return safe
