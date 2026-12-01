shader_type canvas_item;
// Fond d'eau : dégradé et rayons de lumière lents, pixelisés par blocs de 2 px.

uniform vec4 top_color : source_color = vec4(0.36, 0.62, 0.66, 1.0);
uniform vec4 deep_color : source_color = vec4(0.05, 0.16, 0.26, 1.0);
uniform vec2 screen = vec2(1280.0, 720.0);

void fragment() {
	vec2 p = floor(UV * screen / 2.0) * 2.0 / screen;
	vec3 c = mix(top_color.rgb, deep_color.rgb, pow(p.y, 0.8));
	float t = TIME * 0.05;
	float x = p.x + p.y * 0.35;
	float rays = sin(x * 23.0 + t * 3.0) * 0.5 + 0.5;
	rays *= sin(x * 9.0 - t * 2.0) * 0.5 + 0.5;
	rays = pow(rays, 3.0) * (1.0 - p.y) * 0.22;
	c += vec3(rays * 0.8, rays, rays * 0.9);
	COLOR = vec4(floor(c * 48.0) / 48.0, 1.0);   // paliers de couleur, comme du pixel art
}
