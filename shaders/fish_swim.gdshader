shader_type canvas_item;
// Ondulation du corps : la tête bouge peu, la queue beaucoup.
// Le décalage est arrondi au pixel du sprite : le poisson se plie par colonnes, sans flou.

uniform float phase = 0.0;          // avancé par le script selon la vitesse de nage
uniform float amplitude = 2.5;      // en pixels du sprite, au bout de la queue
uniform float head_x = 0.78;        // où commence la tête (0 = queue, 1 = museau)
uniform float wave_len = 0.55;      // longueur d'onde, en largeur de sprite
uniform vec2 tex_size = vec2(128.0, 64.0);

void fragment() {
	vec2 px = floor(UV * tex_size) + 0.5;           // centre du pixel du sprite
	float x = px.x / tex_size.x;
	float w = smoothstep(head_x, 0.12, x);          // 0 à la tête, 1 vers la queue
	float k = 6.2831 / wave_len;
	float off = round(amplitude * w * w * sin(k * x + phase));
	vec2 src = (px - vec2(0.0, off)) / tex_size;
	COLOR = texture(TEXTURE, src) * COLOR;
	if (src.y < 0.0 || src.y > 1.0) COLOR.a = 0.0;
}
