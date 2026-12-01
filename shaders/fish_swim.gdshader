shader_type canvas_item;
// Poisson : ondulation du corps, parade en S, couleurs données par les gènes,
// rendu net à toute échelle (« sharp bilinear »). Le sprite doit utiliser le filtrage linéaire.

uniform vec2 tex_size = vec2(128.0, 128.0);
uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float fog = 0.0;
uniform float phase = 0.0;
uniform float amplitude = 2.5;      // en pixels du sprite, au bout de la queue
uniform float tail_dir = 1.0;       // 1 : queue à gauche (poisson vers la droite), -1 : queue à droite
uniform float head_x = 0.74;
uniform float wave_len = 0.6;
uniform float sigmoid = 0.0;
uniform float fan = 0.0;

// --- génétique (étape 4) ---
uniform float recolor = 0.0;        // 0 = couleurs du sprite, 1 = couleurs du mâle selon les gènes
uniform float tail_hue = 0.0;
uniform float body_hue = 0.6;
uniform float orange_amt = 0.5;
uniform float snake_body = 0.0;
uniform float snake_tail = 0.0;
uniform float var_spots = 0.0;
uniform float tuxedo = 0.0;
uniform float tail_scale = 1.0;     // longueur de la queue (étirement vertical de la caudale)
uniform float blond = 0.0;
uniform float golden = 0.0;
uniform float albino = 0.0;
uniform float blue_base = 0.0;
uniform float seed = 0.0;           // motifs propres à chaque poisson
uniform float gravid = 0.0;         // femelle gestante : ventre plus rond
uniform int view_mode = 0;          // 0 profil, 1 de dos, 2 de face
// --- virage (étape 6 bis) : passage d'une vue à la voisine par tramage, pixel par pixel ---
uniform sampler2D tex_b : filter_nearest;
uniform float blend = 0.0;          // 0 = seulement la vue principale, 0,5 = moitié-moitié à la frontière

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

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

float hash(vec2 p) {
	return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453);
}

// distance au bord de cellule (réseau de cellules décalées) : 0 sur les lignes du motif Snakeskin
float cells(vec2 p, float size) {
	vec2 q = p / size;
	q.x += floor(q.y) * 0.5;
	vec2 f = fract(q);
	return min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * size;
}

void fragment() {
	vec2 p = UV * tex_size;
	float x = tail_dir > 0.0 ? p.x / tex_size.x : 1.0 - p.x / tex_size.x;
	float w = smoothstep(head_x, 0.1, x);
	float k = 6.2831 / wave_len;
	float mid = tex_size.y * 0.5;
	p.y -= amplitude * w * w * sin(k * x + phase);
	p.y -= sigmoid * (3.5 * sin(6.2831 * x - 0.6) + 0.6 * sin(phase * 3.0)) * smoothstep(0.95, 0.6, x);
	float tail = smoothstep(0.42, 0.12, x);
	float fan_k = (1.0 + 0.08 * fan * sin(phase * 0.5)) * mix(1.0, tail_scale, recolor);
	p.y = mix(p.y, mid + (p.y - mid) / fan_k, tail);
	// ventre de la femelle gestante : on gonfle le bas du corps
	float belly = smoothstep(0.35, 0.55, x) * smoothstep(0.85, 0.6, x) * step(mid, p.y);
	p.y = mix(p.y, mid + (p.y - mid) / (1.0 + 0.18 * gravid), belly);

	vec2 seam = floor(p + 0.5);
	vec2 d = max(fwidth(p), vec2(1e-4));
	p = seam + clamp((p - seam) / d, -0.5, 0.5);
	vec2 uv = p / tex_size;
	vec2 px = floor(p);
	vec4 c = bayer4(px) < blend ? texture(tex_b, uv) : texture(TEXTURE, uv);

	// --- couleurs du mâle selon les gènes ---
	if (recolor > 0.0) {
		vec3 hsv = rgb2hsv(c.rgb);
		float vivid = smoothstep(0.15, 0.35, hsv.y);       // on ne recolore que les pixels colorés
		float body_tail = view_mode == 1 ? 1.0 : (view_mode == 2 ? 0.0 : smoothstep(0.46, 0.38, x));
		float spot = step(1.0 - orange_amt * 0.55, hash(floor(px / 4.0))) * (1.0 - body_tail) * step(0.45, x) * step(x, 0.78) * float(view_mode == 0);
		float hue = mix(body_hue, tail_hue, body_tail);
		hue = mix(hue, 0.07, spot);
		vec3 nc = hsv2rgb(vec3(hue, clamp(hsv.y * 1.1, 0.0, 1.0), hsv.z));
		// motifs
		float line_b = 1.0 - smoothstep(0.4, 1.2, cells(px, 6.0));
		nc *= 1.0 - 0.55 * snake_body * line_b * (1.0 - body_tail) * step(0.4, x) * step(x, 0.8);
		float line_t = 1.0 - smoothstep(0.4, 1.2, cells(px, 4.0));
		nc *= 1.0 - 0.6 * snake_tail * line_t * body_tail;
		float blot = step(0.72, hash(floor(px / 3.0) + 7.0));
		nc *= 1.0 - 0.85 * var_spots * blot * body_tail;
		nc *= 1.0 - 0.75 * tuxedo * smoothstep(0.62, 0.55, x) * step(0.4, x);
		c.rgb = mix(c.rgb, nc, vivid * recolor);
	}
	// --- couleur de fond (les deux sexes) ---
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float skin = smoothstep(0.08, 0.2, lum);                                       // le contour reste sombre
	c.rgb = mix(c.rgb, c.rgb * 0.55 + vec3(0.42, 0.37, 0.26), blond * 0.6 * skin);  // mélanophores réduits
	c.rgb = mix(c.rgb, vec3(lum) * vec3(1.15, 0.95, 0.5) + 0.12, golden * 0.5 * skin);
	c.rgb = mix(c.rgb, vec3(c.r * 0.55, c.g * 0.85, c.b * 1.05), blue_base);        // pas de rouge ni de jaune
	c.rgb = mix(c.rgb, vec3(lum * 0.5 + 0.5) * vec3(1.0, 0.86, 0.84), albino * 0.85 * skin);

	c.rgb = mix(c.rgb, fog_color.rgb, fog);
	COLOR = c * COLOR;
	if (uv.y < 0.0 || uv.y > 1.0 || uv.x < 0.0 || uv.x > 1.0) COLOR.a = 0.0;
}
