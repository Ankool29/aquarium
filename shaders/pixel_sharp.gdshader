shader_type canvas_item;
// Pixel art net à n'importe quelle échelle (« sharp bilinear ») :
// chaque pixel du sprite reste un carré plein, seuls ses bords sont lissés sur un pixel d'écran.
// Le sprite doit utiliser le filtrage linéaire.

uniform vec2 tex_size = vec2(128.0, 128.0);
uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float fog = 0.0;          // 0 = net (près de la vitre), ~0.5 = voilé (au fond)

void fragment() {
	vec2 p = UV * tex_size;
	vec2 seam = floor(p + 0.5);
	vec2 d = max(fwidth(p), vec2(1e-4));
	p = seam + clamp((p - seam) / d, -0.5, 0.5);
	vec4 c = texture(TEXTURE, p / tex_size);
	c.rgb = mix(c.rgb, fog_color.rgb, fog);
	COLOR = c * COLOR;
}
