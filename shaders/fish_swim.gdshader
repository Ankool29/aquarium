shader_type canvas_item;
// Ondulation du corps (tête peu, queue beaucoup) + rendu net à toute échelle (« sharp bilinear »).
// Le sprite doit utiliser le filtrage linéaire.

uniform vec2 tex_size = vec2(128.0, 128.0);
uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float fog = 0.0;          // 0 = net (près de la vitre), ~0.5 = voilé (au fond)
uniform float phase = 0.0;          // avancé par le script selon l'effort de nage
uniform float amplitude = 2.5;      // en pixels du sprite, au bout de la queue
uniform float tail_dir = 1.0;       // 1 : queue à gauche (poisson vers la droite), -1 : queue à droite
uniform float head_x = 0.74;        // début de la tête, de 0 (queue) à 1 (museau)
uniform float wave_len = 0.6;       // longueur d'onde, en largeur de sprite
uniform float sigmoid = 0.0;      // parade : corps courbé en S qui tremble
uniform float fan = 0.0;            // battement de la nageoire caudale (ouverture), 0 à 1

void fragment() {
	vec2 p = UV * tex_size;
	float x = tail_dir > 0.0 ? p.x / tex_size.x : 1.0 - p.x / tex_size.x;
	float w = smoothstep(head_x, 0.1, x);
	float k = 6.2831 / wave_len;
	p.y -= amplitude * w * w * sin(k * x + phase);
	p.y -= sigmoid * (3.5 * sin(6.2831 * x - 0.6) + 0.6 * sin(phase * 3.0)) * smoothstep(0.95, 0.6, x);
	// la caudale s'ouvre et se referme légèrement (étirement vertical autour du milieu)
	float tail = smoothstep(0.42, 0.12, x);
	p.y = mix(p.y, tex_size.y * 0.5 + (p.y - tex_size.y * 0.5) / (1.0 + 0.08 * fan * sin(phase * 0.5)), tail);
	vec2 seam = floor(p + 0.5);
	vec2 d = max(fwidth(p), vec2(1e-4));
	p = seam + clamp((p - seam) / d, -0.5, 0.5);
	vec2 uv = p / tex_size;
	vec4 c = texture(TEXTURE, uv);
	c.rgb = mix(c.rgb, fog_color.rgb, fog);
	COLOR = c * COLOR;
	if (uv.y < 0.0 || uv.y > 1.0 || uv.x < 0.0 || uv.x > 1.0) COLOR.a = 0.0;
}
