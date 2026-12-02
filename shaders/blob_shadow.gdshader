shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Ombre ronde et douce d'un poisson sur le sable.
uniform float strength = 0.3;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = strength * (1.0 - smoothstep(0.3, 1.0, d));
}
