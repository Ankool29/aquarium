extends Node2D
## Étape 2 : un coin de bac en 2.5D et un guppy qui nage.

const SAND_H := 72

var view := DepthView.new()
var fish: Fish
var bubbles: Array = []           # [position 3D, vitesse, rayon, phase]
var bubble_t := 0.0
var bubble_src := Vector3.ZERO


func _ready() -> void:
	view.size = get_viewport_rect().size
	view.sand_h = SAND_H
	var w := view.size.x

	var water := ColorRect.new()
	water.size = view.size
	water.z_index = -10
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("screen", view.size)
	water.material = wm
	add_child(water)

	var sand := TextureRect.new()
	sand.texture = load("res://art/sand.png")
	sand.stretch_mode = TextureRect.STRETCH_TILE
	sand.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sand.position = Vector2(0, view.size.y - SAND_H)
	sand.size = Vector2(w, SAND_H)
	sand.z_index = -9
	add_child(sand)

	# Décor posé sur le sable, chacun à sa profondeur
	var plant: Texture2D = load("res://art/plant.png")
	_decor(plant, w * 0.10, 380.0, 6.0)
	_decor(plant, w * 0.58, 370.0, 6.0)
	_decor(plant, w * 0.86, 360.0, 6.0)
	_decor(plant, w * 0.26, 190.0, 8.0)
	_decor(load("res://art/rock.png"), w * 0.70, 80.0, 14.0)
	bubble_src = Vector3(w * 0.93, 0.0, 330.0)

	var tex: Array[Texture2D] = []
	for i in 8:
		tex.append(load("res://art/guppy/rot_%d.png" % i))
	fish = Fish.new()
	fish.view = view
	fish.bounds_max = Vector3(w - 70.0, 560.0, 370.0)
	add_child(fish)
	fish.setup(tex, _shadow_texture())

	var b := Button.new()
	b.text = "Banc d'essai de l'eau"
	b.position = Vector2(16, 16)
	b.z_index = 200
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	add_child(b)


## Élément de décor posé sur le sable à la profondeur d, enfoncé de `sink` px.
func _decor(tex: Texture2D, x: float, d: float, sink: float) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pixel_sharp.gdshader")
	m.set_shader_parameter("tex_size", Vector2(tex.get_width(), tex.get_height()))
	s.material = m
	var k := view.scale(d)
	s.scale = Vector2(k, k)
	s.position = view.project(Vector3(x, 0, d)) + Vector2(0, (sink - tex.get_height() / 2.0) * k)
	s.z_index = view.order(d)
	m.set_shader_parameter("fog", view.fog(d))
	add_child(s)


func _shadow_texture() -> Texture2D:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 64:
			var dx := (x - 31.5) / 32.0
			var dy := (y - 15.5) / 16.0
			var a := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		fish.go_to(event.position)


func _process(delta: float) -> void:
	bubble_t -= delta
	if bubble_t <= 0.0:
		bubble_t = randf_range(0.15, 0.6)
		bubbles.append([bubble_src + Vector3(randf_range(-3, 3), 0, 0), randf_range(45, 75), randi_range(2, 4), randf() * TAU])
	for bb in bubbles:
		bb[0].y += bb[1] * delta
		bb[3] += delta * 4.0
	bubbles = bubbles.filter(func(bb): return view.project(bb[0]).y > 20.0)
	queue_redraw()


func _draw() -> void:
	for bb in bubbles:
		var p: Vector2 = (view.project(bb[0]) + Vector2(sin(bb[3]) * 2.0, 0)).round()
		var r: float = bb[2] * view.scale(bb[0].z)
		draw_arc(p, r, 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.6), 1.0, false)
		draw_rect(Rect2(p + Vector2(-r * 0.5, -r * 0.6).round(), Vector2(1, 1)), Color(1, 1, 1, 0.8))
