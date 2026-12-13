extends RefCounted
# A5: vegetation presentation moved to the Kit Exterior 3D assets; the 50
# retired vegetation PNGs and their card/wood loaders were removed. This
# loader now serves only the building/modular preview art (Kit Casa stage),
# whose PNGs remain until their 3D substitutes land.
const DIR := "res://assets/vegetation_local/"
const Cleanup = preload("res://scripts/asset_cleanup.gd")
static var textures: Dictionary = {}

static func art(name: String) -> Texture2D:
	if textures.has(name):
		return textures[name] as Texture2D
	var path := DIR + name + ".png"
	var tex: Texture2D=Cleanup.load_clean(path)
	textures[name] = tex
	return tex
