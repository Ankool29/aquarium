shader_type canvas_item;
// Film d'algues sur la vitre avant (étape 6) : taches en gros pixels, plus denses en bas.
uniform float cover = 0.0;   // 0 = vitre propre, 1 = vitre couverte
uniform float brown = 0.5;   // 1 = diatomées brunes, 0 = algues vertes

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	float n = noise(p * 0.03) * 0.55 + noise(p * 0.12) * 0.3 + hash(p) * 0.1;
	float lvl = n * 0.8 + UV.y * 0.3;
	float a = step(1.05 - cover * 1.1, lvl) * (0.12 + 0.28 * cover);
	vec3 c = mix(vec3(0.30, 0.46, 0.16), vec3(0.47, 0.35, 0.16), brown);
	COLOR = vec4(c, a);
}
