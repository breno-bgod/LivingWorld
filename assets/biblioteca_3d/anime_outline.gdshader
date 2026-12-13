// Olime Road A4.1 — Contorno anime (inverted hull) p/ teste em hero/rochas.
// Expande vertices ao longo da normal e desenha so faces traseiras em cor
// quente escura. Custo: +1 draw call por superficie contornada e +tris iguais
// aos da malha contornada (documentado no relatorio A4.1).
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform float outline_width : hint_range(0.0, 0.2) = 0.035;
uniform vec4 outline_color : source_color = vec4(0.16, 0.11, 0.08, 1.0);

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
