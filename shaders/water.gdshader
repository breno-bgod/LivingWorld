// World-space ocean shading inspired by the supplied ray-marched sea/sky demo.
// Native 3D water mesh, analytical wave gradients and an inexpensive sky model.
// Optional local ray refinement is shading-only, not a full-screen ray marcher.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://shaders/water_surface.gdshaderinc"
