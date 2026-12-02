shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Essai 3D : sprite PixelLab posé dans la scène 3D (le plan est tourné vers la caméra fixe par le script).
// Queue qui ondule pour les poissons, balancement pour les feuilles (données d'instance), teinte d'eau.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float amplitude = 0.0;     // ondulation de la queue, en pixels du sprite
uniform float phase = 0.0;
uniform float tail_dir = 1.0;      // 1 : queue à gauche
uniform float tex_w = 128.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.0;          // feuilles : balancement (cm) multiplié par INSTANCE_CUSTOM.x

void vertex() {
	if (sway > 0.0) {
		VERTEX.x += sin(TIME * 0.8 + INSTANCE_CUSTOM.y) * sway * INSTANCE_CUSTOM.x;
	}
}

void fragment() {
	vec2 uv = UV;
	float t = tail_dir > 0.0 ? 1.0 - uv.x : uv.x;      // 0 à la tête, 1 au bout de la queue
	t = clamp((t - 0.35) / 0.65, 0.0, 1.0);
	uv.y += sin(phase + t * 5.0) * amplitude / tex_w * t * t;
	vec4 c = texture(tex, uv);
	ALBEDO = c.rgb * tint.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
