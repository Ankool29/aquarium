shader_type canvas_item;
// Sable en perspective (mêmes réglages que DepthView) : chaque rangée de l'écran correspond à une
// profondeur ; la texture est posée à plat dans le bac, donc ses grains se resserrent vers le fond.
// En bas, la tranche du sable vue à travers la vitre avant.

uniform sampler2D sand_tex : filter_nearest, repeat_enable;
uniform vec2 rect_size = vec2(1280.0, 190.0);
uniform vec2 tex_size = vec2(688.0, 72.0);
uniform float front_pad = 26.0;
uniform float far_scale = 0.5;
uniform float far_x = 0.78;
uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float far_fog = 0.6;

vec3 tex_at(float xw, float d) {
	// les rangées 10 à 70 de la texture, en aller-retour pour couvrir toute la profondeur
	float v = d * 0.32;
	v = 10.0 + abs(mod(v, 120.0) - 60.0);
	return texture(sand_tex, vec2(floor(xw) / tex_size.x, floor(v) / tex_size.y)).rgb;
}

void fragment() {
	vec2 px = floor(UV * rect_size);
	float cx = rect_size.x * 0.5;
	float front = rect_size.y - front_pad;               // bord avant du sable, en px de la bande
	float back = 0.0;
	float h = (back - front * far_scale) / (1.0 - far_scale);
	vec3 c;
	if (px.y < front) {
		float s = clamp((px.y - h) / (front - h), far_scale, 1.0);
		float kl = (1.0 / s - 1.0) / (1.0 / far_scale - 1.0);   // 0 devant, 1 au fond
		float kp = (1.0 - s) / (1.0 - far_scale);
		float xw = cx + (px.x - cx) / mix(1.0, far_x, kp);
		c = tex_at(xw, kl * 400.0);
		c *= mix(1.0, 0.82, kl);
		c = mix(c, fog_color.rgb, kl * far_fog);
		c *= mix(1.0, 0.7, pow(kl, 10.0));                // ombre au pied de la vitre du fond
	} else {
		// tranche : couches de sable de plus en plus sombres, petit reflet sur l'arête de la vitre
		float t = (px.y - front) / front_pad;
		c = tex_at(px.x * 1.3 + 211.0, 30.0 + t * 90.0) * mix(0.78, 0.5, t);
		if (px.y < front + 1.0) c = c * 1.25 + 0.06;
	}
	COLOR = vec4(c, 1.0);
}
