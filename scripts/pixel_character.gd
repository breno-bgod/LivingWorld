extends RefCounted
# Original procedural pixel drawings, not a low-poly model with a pixel filter.
# The same 40x52 canvas, outline and light direction serve every resident.
const Bones=preload("res://scripts/animation/pixel_bones.gd")
const W := 40
const H := 52
const INK := Color("#292b31")
const HAIR := [Color("#382923"),Color("#29282d"),Color("#79442d"),Color("#b0824d")]
const SKIN := [Color("#a56548"),Color("#e5ac7d"),Color("#774839"),Color("#c0885e"),Color("#efc4a0"),Color("#915936")]
const BOOT := Color("#50382c")
const TROUSER := Color("#3d4b53")
const FRAME := Basis(Vector3.UP,PI*.25)*Basis(Vector3.RIGHT,-PI*.25)
static var frames: Dictionary={}

static func rect(im: Image,x: int,y: int,w: int,h: int,c: Color) -> void:
	var r:=Rect2i(x,y,w,h).intersection(Rect2i(0,0,W,H))
	if r.has_area(): im.fill_rect(r,c)

static func line(im: Image,a: Vector2i,b: Vector2i,width: int,c: Color) -> void:
	var steps:=maxi(absi(b.x-a.x),absi(b.y-a.y))
	for i in range(steps+1):
		var t:=float(i)/maxf(1.0,float(steps))
		var p:=Vector2(a).lerp(Vector2(b),t)
		rect(im,roundi(p.x)-width/2,roundi(p.y)-width/2,width,width,c)

static func limb(im: Image,a: Vector2i,b: Vector2i,width: int,c: Color) -> void:
	line(im,a,b,width+2,INK)
	line(im,a,b,width,c)
	line(im,a+Vector2i(-1,0),b+Vector2i(-1,0),1,c.lightened(.15))

static func articulated_limb(im: Image,a: Vector2i,b: Vector2i,width: int,c: Color,bend: float,extra: float=1.0) -> void:
	var joints := Bones.chain(a,b,bend,extra)
	limb(im,joints[0],joints[1],width,c)
	limb(im,joints[1],joints[2],width,c)

static func direction(facing: Vector3) -> int:
	# 0 toward viewer, then clockwise in projected screen coordinates.
	var screen:=Vector2(facing.dot(FRAME.x),-facing.dot(FRAME.y))
	return posmod(roundi(atan2(screen.x,screen.y)/(PI*.25)),8)

static func get_frame(shirt: Color,skin: Color,hair: Color,style: int,sex: int,age: int,dir: int,action: String,frame: int,cargo: String) -> Texture2D:
	var key: String=shirt.to_html()+skin.to_html()+hair.to_html()+":"+str(style%4)+":"+str(sex)+":"+str(age)+":"+str(dir)+":"+action+":"+str(frame)+":"+cargo
	if frames.has(key): return frames[key] as Texture2D
	var im:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	im.fill(Color.TRANSPARENT)
	var back:=dir in [3,4,5]
	var side:=dir in [2,6]
	var flip:=dir in [5,6,7]
	var s: int=-1 if flip else 1
	var lean: int=s if side else 0
	var stride: int=0
	if action in ["walk","run"]: stride=[-3,0,3,0][frame%4]*(2 if action=="run" else 1)
	var bob: int=1 if action in ["walk","run"] and frame%2==1 else 0
	var pose := Bones.humanoid(action,frame,side,s)
	var crouch: int=(4 if action=="gather" else 0)+int(pose.lower)
	var hy:=8+bob+crouch
	var body_y:=25+bob+crouch
	var feet:=47
	if action=="swim": feet=40; body_y+=3; hy+=5
	# Far leg and arm first; a clear silhouette at actual gameplay scale.
	var far_foot:=Vector2i(17-stride/2,feet-1)
	var near_foot:=Vector2i(24+stride/2,feet)
	if side:
		far_foot.x=20-stride
		near_foot.x=20+stride
		far_foot.y-=2
	far_foot+=Vector2i(pose.foot_far)
	near_foot+=Vector2i(pose.foot_near)
	articulated_limb(im,Vector2i(17,37+crouch),far_foot,4,TROUSER.darkened(.16),-.65,float(pose.knee))
	articulated_limb(im,Vector2i(23,37+crouch),near_foot,4,TROUSER,.65,float(pose.knee))
	rect(im,far_foot.x-3,far_foot.y-1,7,4,INK)
	rect(im,far_foot.x-2,far_foot.y-1,5,2,BOOT.darkened(.12))
	rect(im,near_foot.x-3,near_foot.y-1,7,4,INK)
	rect(im,near_foot.x-2,near_foot.y-1,5,2,BOOT)
	var hand_far:=Vector2i(10,body_y+11-stride/2)
	var hand_near:=Vector2i(29,body_y+12+stride/2)
	if action in ["chop","build"]:
		hand_near=Vector2i(30,body_y-5 if frame%4<2 else body_y+9)
	elif action=="fish": hand_near=Vector2i(31,body_y+3)
	elif action=="gather": hand_near=Vector2i(29,43)
	elif action=="swim": hand_near=Vector2i(32,body_y+3); hand_far=Vector2i(8,body_y+3)
	hand_far+=Vector2i(pose.hand_far)
	hand_near+=Vector2i(pose.hand_near)
	if cargo!="":
		hand_far=Vector2i(11,body_y+7)
		hand_near=Vector2i(29,body_y+7)
	articulated_limb(im,Vector2i(13,body_y+2),hand_far,4,skin.darkened(.12),.8)
	rect(im,11,body_y,5,8,shirt.darkened(.21))
	# Tunic, leather belt and cuffs, using material shades rather than gradients.
	rect(im,13+lean,body_y-2,14,17,INK)
	rect(im,14+lean,body_y-1,12,15,shirt.darkened(.14))
	rect(im,14+lean,body_y,10,7,shirt.lightened(.10))
	rect(im,15+lean,body_y+7,9,5,shirt)
	rect(im,14+lean,body_y+10,12,3,Color("#644832"))
	rect(im,19+lean,body_y+10,3,2,Color("#d3aa62"))
	rect(im,15+lean,body_y+13,10,2,shirt.darkened(.30))
	if sex==1 and style%3!=0:
		rect(im,12,body_y+13,16,4,INK)
		rect(im,13,body_y+13,14,3,shirt.darkened(.16))
	# Hair and face, stepped silhouette, warm highlight and cool shadow.
	rect(im,14+lean,hy,13,3,INK)
	rect(im,11+lean,hy+3,19,12,INK)
	rect(im,13+lean,hy+15,15,5,INK)
	rect(im,13+lean,hy+2,15,9,hair)
	rect(im,15+lean,hy+2,10,2,hair.lightened(.22))
	rect(im,12+lean,hy+5,3,7,hair.darkened(.15))
	if back:
		rect(im,12+lean,hy+7,17,10,hair)
		rect(im,14+lean,hy+8,5,6,hair.lightened(.13))
		rect(im,16+lean,hy+17,8,2,skin.darkened(.22))
	else:
		rect(im,14+lean,hy+9,14,8,skin.darkened(.22))
		rect(im,15+lean,hy+8,11,8,skin)
		rect(im,16+lean,hy+9,6,3,skin.lightened(.16))
		rect(im,15+lean,hy+16,10,2,skin)
		rect(im,16+lean,hy+12,2,2,INK)
		if not side: rect(im,23+lean,hy+12,2,2,INK)
		rect(im,21+lean,hy+15,3,1,skin.darkened(.30))
		if style%4==1: rect(im,12,hy+8,3,9,hair)
		if style%4==3:
			rect(im,11,hy+3,19,4,shirt.darkened(.25))
			rect(im,14,hy+1,13,3,shirt)
		if age==3:
			rect(im,14,hy+16,11,2,hair)
	# Near hand and actual held objects share the same pixel vocabulary.
	articulated_limb(im,Vector2i(27,body_y+2),hand_near,4,skin,-.8)
	rect(im,25,body_y,5,7,shirt.darkened(.10))
	if action in ["chop","build"]:
		var tip:=hand_near+Vector2i(5 if frame%4<2 else 6,-8 if frame%4<2 else -1)
		line(im,hand_near,tip,2,Color("#9a683e"))
		rect(im,tip.x-3,tip.y-2,7,4,INK)
		rect(im,tip.x-2,tip.y-1,5,2,Color("#a0a8ab"))
	elif action=="fish":
		line(im,hand_near,Vector2i(38,hy-4),1,Color("#c1975b"))
		line(im,Vector2i(38,hy-4),Vector2i(38,hy+10),1,Color("#b7afa0"))
	if cargo!="":
		rect(im,9,body_y+5,23,8,INK)
		rect(im,10,body_y+6,21,6,Color("#95643d"))
		rect(im,11,body_y+6,17,2,Color("#c18c52"))
		rect(im,28,body_y+7,2,3,Color("#d0a66f"))
	# Mirror sideways views without changing the bottom anchor.
	if flip: im.flip_x()
	var tex:=ImageTexture.create_from_image(im)
	frames[key]=tex
	# The cache is bounded for long-running simulations with changing clothing.
	if frames.size()>2048: frames.erase(frames.keys()[0])
	return tex

static func configure(sprite: Sprite3D) -> void:
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded=false
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.set_layer_mask_value(2,true)
	sprite.centered=true
	sprite.basis=FRAME
