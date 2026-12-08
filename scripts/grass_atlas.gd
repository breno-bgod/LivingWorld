extends RefCounted
# Generated 4x4 atlas: no imported images or textures.
const TILE = 48
const COLS = 4
const ROWS = 4

static func make_texture() -> ImageTexture:
	var image = Image.create(TILE*COLS,TILE*ROWS,false,Image.FORMAT_RGBA8)
	image.fill(Color(0,0,0,0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 81327
	for tile in range(COLS*ROWS):
		var ox = (tile % COLS)*TILE
		var oy = floori(float(tile)/COLS)*TILE
		var family = floori(float(tile)/COLS)
		var blades = [5,7,9,6][family]
		for blade in range(blades):
			var root = rng.randf_range(14.0,34.0)
			var tip = clampf(root+rng.randf_range(-20.0,20.0),4.0,43.0)
			var height = rng.randf_range(23.0,42.0)
			var width = rng.randf_range(1.2,3.2)
			if family==1:
				height*=.73
				width*=1.18
			elif family==2:
				width*=.65
			elif family==3:
				height*=.88
				width*=1.35
			var shade = rng.randf_range(.78,1.10)
			for y in range(3,TILE-2):
				var h = (float(TILE-3-y))/height
				if h<0.0 or h>1.0: continue
				var center = lerpf(root,tip,h*h)
				var half_width = maxf(.38,width*pow(1.0-h,.76))
				var left = maxi(2,ceili(center-half_width))
				var right = mini(TILE-3,floori(center+half_width))
				for x in range(left,right+1):
					var side = 1.0-absf(float(x)-center)/maxf(half_width,.38)*.20
					var light = lerpf(.56,1.0,pow(h,.65))*shade*side
					var color = Color(.70*light,.88*light,.54*light,1.0)
					if family==3:
						color = Color(.88*light,.88*light,.56*light,1.0)
					image.set_pixel(ox+x,oy+y,color)
	# Nearest sampling and an empty border per cell prevent atlas bleeding.
	return ImageTexture.create_from_image(image)
