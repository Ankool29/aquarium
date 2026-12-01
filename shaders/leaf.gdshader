shader_type canvas_item;
// Feuilles de Rotala : rendu net à toute échelle et couleur selon l'état de la feuille.
// L'état arrive dans la couleur du sommet : r = rougeur, g = jaunissement (feuille abîmée),
// b = pâleur (carence en fer). Le nœud doit utiliser le filtrage linéaire.

uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float fog = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 tsz = vec2(textureSize(TEXTURE, 0));
	vec2 p = UV * tsz;
	vec2 seam = floor(p + 0.5);
	vec2 d = max(fwidth(p), vec2(1e-4));
	p = seam + clamp((p - seam) / d, -0.5, 0.5);
	vec4 c = texture(TEXTURE, p / tsz);
	float red = COLOR.r;
	float yel = COLOR.g;
	float pale = COLOR.b;
	vec3 hsv = rgb2hsv(c.rgb);
	// rouge : la teinte glisse du vert vers le rose-rouge
	float hue = mix(hsv.x, 0.96, red * 0.85);
	// jaunissement puis brunissement
	hue = mix(hue, 0.13, smoothstep(0.0, 0.6, yel));
	float sat = hsv.y * mix(1.0, 0.75, yel);
	float val = hsv.z * mix(1.0, 0.7, smoothstep(0.6, 1.0, yel));
	vec3 rgb = hsv2rgb(vec3(fract(hue), sat, val));
	rgb = mix(rgb, vec3(0.88, 0.92, 0.62), pale * 0.6);
	rgb = mix(rgb, fog_color.rgb, fog);
	COLOR = vec4(rgb, c.a);
}
