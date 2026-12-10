extends RefCounted
# Preserve source artwork; cache derived sprites with bounded detail.
const VIRTUAL_HEIGHT := 360
const STONE := Color("#82745f")
const MORTAR := Color("#514c43")
const WOOD := Color("#79543c")
static func texture_limit(name: String) -> int:
	if name.begins_with("building_"): return 160
	if name.begins_with("crown_"): return 128
	if name.begins_with("bush_") or name.begins_with("herb_"): return 64
	if name.begins_with("mod_"): return 96 if name.contains("stall") or name.contains("roof") or name.contains("wall") else 64
	return 96

static func sprite(source: Image, name: String) -> Image:
	var image := source.duplicate() as Image
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if image.has_mipmaps(): image.clear_mipmaps()
	var limit := texture_limit(name)
	var longer := maxi(image.get_width(),image.get_height())
	if longer>limit:
		var factor := float(limit)/float(longer)
		image.resize(maxi(1,roundi(image.get_width()*factor)),maxi(1,roundi(image.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	var data := image.get_data()
	for k in range(0,data.size(),4):
		if data[k+3]<128:
			data[k+3]=0
			continue
		var color := Vector3(float(data[k]),float(data[k+1]),float(data[k+2]))/255.0
		var grey := color.dot(Vector3(.299,.587,.114))
		color=color.lerp(Vector3.ONE*grey,.10)
		color=Vector3(roundf(color.x*31.0),roundf(color.y*31.0),roundf(color.z*31.0))/31.0
		data[k]=roundi(clampf(color.x,0.0,1.0)*255.0)
		data[k+1]=roundi(clampf(color.y,0.0,1.0)*255.0)
		data[k+2]=roundi(clampf(color.z,0.0,1.0)*255.0)
		data[k+3]=255
	var result := Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,data)
	result.fix_alpha_edges()
	return result
