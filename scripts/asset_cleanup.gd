extends RefCounted
# Clean matte contamination once per source image. Original PNGs remain intact.
const VERSION := "pixel_v1"
const PixelStyle=preload("res://scripts/pixel_style.gd")
const CACHE := "user://illustrated_cache_"+VERSION+"/"

static func clean(source: Image) -> Image:
	if source==null or source.is_empty(): return source
	var image := source.duplicate() as Image
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if image.has_mipmaps(): image.clear_mipmaps()
	var original: PackedByteArray=image.get_data()
	var data: PackedByteArray=original.duplicate()
	var w := image.get_width()
	var h := image.get_height()
	for y in range(h):
		for x in range(w):
			var k := (y*w+x)*4
			var a: int=original[k+3]
			if a<16:
				data[k+3]=0
				continue
			var lo := mini(original[k],mini(original[k+1],original[k+2]))
			var hi := maxi(original[k],maxi(original[k+1],original[k+2]))
			if lo<165 or hi-lo>65: continue
			var edge := false
			for dy in range(-2,3):
				for dx in range(-2,3):
					if dx*dx+dy*dy>4: continue
					var xx := x+dx
					var yy := y+dy
					if xx<0 or yy<0 or xx>=w or yy>=h:
						edge=true
					elif original[(yy*w+xx)*4+3]<90: edge=true
			if not edge: continue
			var nearest := -1
			var distance := 100
			for dy in range(-4,5):
				for dx in range(-4,5):
					var d := dx*dx+dy*dy
					if d==0 or d>16 or d>=distance: continue
					var xx := x+dx
					var yy := y+dy
					if xx<0 or yy<0 or xx>=w or yy>=h: continue
					var j := (yy*w+xx)*4
					if original[j+3]<220: continue
					var m := mini(original[j],mini(original[j+1],original[j+2]))
					var high := maxi(original[j],maxi(original[j+1],original[j+2]))
					if m>170 and high-m<50: continue
					nearest=j
					distance=d
			if nearest>=0:
				for c in range(3):
					data[k+c]=roundi(lerpf(float(original[k+c]),float(original[nearest+c]),.82))
				if a<230: data[k+3]=roundi(float(a)*.78)
			elif a<180 and lo>220 and hi-lo<32:
				data[k+3]=0
	var result := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,data)
	result.fix_alpha_edges()
	return result

static func load_clean(path: String) -> Texture2D:
	var source: Image
	# Source PNGs are tracked in Git; exported PCKs may only contain the
	# imported texture, so use its decoded image as a fallback.
	if FileAccess.file_exists(path):
		source=Image.load_from_file(path)
	elif ResourceLoader.exists(path):
		var imported := load(path) as Texture2D
		if imported!=null: source=imported.get_image()
	if source==null or source.is_empty(): return null
	var cache_path := CACHE+path.get_file().get_basename()+"_"+source.get_data().hex_encode().sha256_text().substr(0,16)+".png"
	var cached: Image
	if FileAccess.file_exists(cache_path): cached=Image.load_from_file(cache_path)
	if cached==null or cached.is_empty():
		cached=PixelStyle.sprite(clean(source),path.get_file().get_basename())
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE))
		cached.save_png(cache_path)
	cached.generate_mipmaps()
	return ImageTexture.create_from_image(cached)
