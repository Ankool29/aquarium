shader_type canvas_item;
// Sable en perspective : le haut de la bande est le fond du bac (texture resserrée et voilée),
// le bas est contre la vitre avant. Mêmes réglages que DepthView (FAR_SCALE, voile).

uniform sampler2D sand_tex : filter_nearest, repeat_enable;
uniform vec2 rect_size = vec2(1280.0, 72.0);
uniform vec2 tex_size = vec2(688.0, 60.0);
uniform float far_x = 0.82;          // resserrement horizontal au fond
uniform vec4 fog_color : source_color = vec4(0.22, 0.40, 0.50, 1.0);
uniform float far_fog = 0.5;

void fragment() {
	vec2 px = UV * rect_size;
	float k = 1.0 - UV.y;                               // 1 au fond, 0 devant
	float cx = rect_size.x * 0.5;
	float sx = mix(1.0, far_x, k);
	float x = cx + (px.x - cx) / sx;
	// la bande du fond est aussi un peu tassée verticalement
	float y = mix(UV.y, pow(UV.y, 1.25), 0.6) * tex_size.y;
	vec4 c = texture(sand_tex, vec2(floor(x) / tex_size.x, floor(y) / tex_size.y));
	c.rgb = mix(c.rgb, fog_color.rgb, k * far_fog);
	c.rgb *= mix(1.0, 0.85, k);
	COLOR = vec4(c.rgb, 1.0);
}
