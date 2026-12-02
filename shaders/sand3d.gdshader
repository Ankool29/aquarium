shader_type spatial;
// Essai 3D : sable en gros grains de pixel art, avec les reflets de lumière de la surface qui bougent.
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = floor(wpos.xz / 0.32);
	float n = hash(g);
	vec3 c = mix(vec3(0.74, 0.60, 0.40), vec3(0.92, 0.80, 0.58), n);
	if (hash(g * 1.7 + 3.1) > 0.93) c *= 0.62;
	if (hash(g * 0.37 + 9.2) > 0.97) c = vec3(0.45, 0.42, 0.38);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec2 p = wpos.xz * 0.35;
	float k = sin(p.x * 3.1 + TIME * 0.9 + sin(p.y * 2.3 + TIME * 0.7)) + sin(p.y * 2.7 - TIME * 0.8 + sin(p.x * 1.9 + TIME * 0.6));
	k = pow(clamp(1.0 - abs(k) * 0.6, 0.0, 1.0), 6.0);
	EMISSION = vec3(0.55, 0.8, 0.85) * k * 0.3;
}
