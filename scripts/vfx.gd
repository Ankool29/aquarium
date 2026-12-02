class_name Vfx
extends Sprite2D
## Effet animé PixelLab (étape 10) : planche d'images jouée une fois (puis effacée) ou en boucle.
## Données des planches : [largeur, hauteur, images, colonnes, i/s, ancre x, ancre y, boucle].

const DATA := {
	"onde": [96, 96, 8, 3, 16, 48, 48, false],
	"nourriture": [71, 116, 12, 4, 12, 14, 50, false],
	"co2": [40, 120, 24, 5, 12, 20, 60, true],
	"bulle_eclate": [48, 48, 10, 4, 30, 24, 24, false],
	"sable": [64, 48, 9, 3, 15, 32, 24, false],
	"mue": [40, 40, 10, 4, 16, 20, 20, false],
	"eclosion": [44, 40, 10, 4, 16, 22, 20, false],
}
static var cache := {}

var info: Array
var t := 0.0


func setup(n: String, fog: float) -> void:
	info = DATA[n]
	if not cache.has(n):
		cache[n] = load("res://art/vfx/%s.png" % n)
	texture = cache[n]
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	region_enabled = true
	offset = Vector2(info[0] * 0.5 - info[5], info[1] * 0.5 - info[6])   # l'ancre de l'effet sur la position
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pixel_sharp.gdshader")
	m.set_shader_parameter("tex_size", Vector2(texture.get_width(), texture.get_height()))
	m.set_shader_parameter("fog", fog)
	material = m
	_show()


func _process(delta: float) -> void:
	t += delta
	if not info[7] and t * info[4] >= info[2]:
		queue_free()
		return
	_show()


func _show() -> void:
	var i := int(t * info[4]) % int(info[2])
	region_rect = Rect2((i % info[3]) * info[0], (i / info[3]) * info[1], info[0], info[1])
