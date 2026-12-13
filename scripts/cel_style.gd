extends RefCounted
# The original shaders stay unchanged. Create a cached variant only on demand;
# copy current material parameters when switching and restore the original on exit.
const LIGHT_CODE = """
// Independent Godot 4 cel-light adaptation inspired by Eldskald's
// Complete Toon Shader (2021). No extra maps or screen sampling.
uniform int lw_cel_mode : hint_range(1,2) = 1;
uniform float lw_cel_spec : hint_range(0.0,1.0) = .25;
uniform float lw_cel_rim : hint_range(0.0,1.0) = .12;

void light() {
	vec3 n=normalize(NORMAL);
	vec3 l=normalize(LIGHT);
	vec3 v=normalize(VIEW);
	float ndl=clamp(dot(n,l),0.0,1.0);
	float width=lw_cel_mode==2?.035:.105;
	// Diffuse ramp with analytic bands rather than a sampled curve.
	float shade=0.0;
	if (lw_cel_mode==2) {
		shade=.20*smoothstep(.015,.13,ndl)+.80*smoothstep(.46-width,.46+width,ndl);
	} else {
		shade=.35*smoothstep(.06,.25,ndl)+.33*smoothstep(.43-width,.43+width,ndl)
			+.32*smoothstep(.76-width,.76+width,ndl);
		shade=mix(ndl,shade,.78);
	}
	vec3 energy=LIGHT_COLOR*ATTENUATION/PI;
	DIFFUSE_LIGHT+=energy*shade;
	// Broad dry highlights and narrower wet highlights. Roughness
	// already comes from the existing character/terrain fragment shader.
	if (lw_cel_spec>.001) {
		vec3 h=l+v;
		float nh=max(dot(n,h/max(length(h),.0001)),0.0);
		float threshold=mix(.96,.80,clamp(ROUGHNESS,0.0,1.0));
		float glint=smoothstep(threshold-width*.35,threshold+width*.35,nh);
		float strength=lw_cel_spec*mix(1.0,.24,ROUGHNESS)*SPECULAR_AMOUNT;
		SPECULAR_LIGHT+=energy*glint*strength*ndl;
	}
	if (lw_cel_rim>.001) {
		float facing=1.0-clamp(dot(n,v),0.0,1.0);
		float rim=smoothstep(.72-width,.72+width,facing);
		SPECULAR_LIGHT+=energy*rim*lw_cel_rim*smoothstep(.05,.40,ndl);
	}
}

"""
static var mode: int=0
static var variants: Dictionary={}

static func apply_standard(mat: StandardMaterial3D) -> void:
	if not is_instance_valid(mat): return
	if mode==0:
		if mat.has_meta("lw_cel_original_standard"):
			var old: Dictionary=mat.get_meta("lw_cel_original_standard")
			mat.diffuse_mode=old.diffuse
			mat.specular_mode=old.specular
			mat.roughness=old.roughness
			mat.remove_meta("lw_cel_original_standard")
		return
	if not mat.has_meta("lw_cel_original_standard"):
		mat.set_meta("lw_cel_original_standard",{"diffuse":mat.diffuse_mode,"specular":mat.specular_mode,"roughness":mat.roughness})
	mat.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode=BaseMaterial3D.SPECULAR_TOON
	mat.roughness=.52 if mode==1 else .30

static func apply_shader(mat: ShaderMaterial,spec: float,rim: float) -> bool:
	if not is_instance_valid(mat) or not is_instance_valid(mat.shader): return true
	var original: Shader=mat.get_meta("lw_cel_original_shader",mat.shader)
	if mode==0 and mat.shader==original: return true
	var target: Shader=original
	if mode>0:
		if original.code.contains("void light("):
			# Anime shaders (A5+) already carry their own toon light();
			# appending LIGHT_CODE would duplicate it. They are already cel.
			return true
		if not variants.has(original):
			# Existing shaders are spatial, opaque and have no custom light().
			# Keep all vertex/fragment logic and absolute shader include paths.
			var shader=Shader.new()
			shader.code=original.code+"\n"+LIGHT_CODE
			# A failed parser should not replace a working material.
			var recognized=false
			for uniform in shader.get_shader_uniform_list():
				if uniform.get("name","")=="lw_cel_mode": recognized=true
			if not recognized:
				push_warning("Cel lighting variant unavailable: "+original.resource_path)
				return false
			variants[original]=shader
		target=variants[original]
	if mat.shader!=target:
		var saved: Dictionary={}
		for uniform in original.get_shader_uniform_list():
			var name: StringName=uniform.get("name","")
			if name==&"": continue
			var value=mat.get_shader_parameter(name)
			if value!=null: saved[name]=value
		mat.shader=target
		for name in saved: mat.set_shader_parameter(name,saved[name])
	if mode==0:
		if mat.has_meta("lw_cel_original_shader"): mat.remove_meta("lw_cel_original_shader")
	else:
		mat.set_meta("lw_cel_original_shader",original)
		mat.set_shader_parameter("lw_cel_mode",mode)
		mat.set_shader_parameter("lw_cel_spec",spec)
		mat.set_shader_parameter("lw_cel_rim",rim)
	return true
