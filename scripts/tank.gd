extends Node2D
## Étape 2 : un coin de bac et un guppy qui nage.

const SAND_H := 72
const BACK_TINT := Color(0.42, 0.6, 0.72)
const FISH_BACK_TINT := Color(0.78, 0.88, 0.95)

var size := Vector2(1280, 720)
var fish: Fish
var mid_plant: Sprite2D
var bubbles: Array = []           # [position, vitesse, rayon, phase]
var bubble_t := 0.0
var bubble_src := Vector2.ZERO


func _ready() -> void:
	size = get_viewport_rect().size
	var sand_top := size.y - SAND_H

	var water := ColorRect.new()
	water.size = size
	water.z_index = -10
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("screen", size)
	water.material = wm
	add_child(water)

	var plant_tex: Texture2D = load("res://art/plant.png")
	_sprite(plant_tex, Vector2(size.x * 0.58, sand_top + 6), -5, BACK_TINT)
	_sprite(plant_tex, Vector2(size.x * 0.86, sand_top + 6), -5, BACK_TINT)
	mid_plant = _sprite(plant_tex, Vector2(size.x * 0.24, sand_top + 8), 0, Color.WHITE)

	var sand := TextureRect.new()
	sand.texture = load("res://art/sand.png")
	sand.stretch_mode = TextureRect.STRETCH_TILE
	sand.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sand.position = Vector2(0, sand_top)
	sand.size = Vector2(size.x, SAND_H)
	sand.z_index = 4
	add_child(sand)

	_sprite(load("res://art/rock.png"), Vector2(size.x * 0.72, sand_top + 14), 5, Color.WHITE)
	bubble_src = Vector2(size.x * 0.93, sand_top - 2)

	fish = Fish.new()
	fish.bounds = Rect2(70, 90, size.x - 140, sand_top - 90 - 50)
	fish.pos = Vector2(size.x * 0.5, size.y * 0.4)
	fish.on_new_target = _choose_depth
	add_child(fish)
	fish.setup(load("res://art/guppy.png"))
	_apply_depth()

	var b := Button.new()
	b.text = "Banc d'essai de l'eau"
	b.position = Vector2(16, 16)
	b.z_index = 20
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	add_child(b)


## Sprite posé par le bas (sur le sable), aligné au pixel.
func _sprite(tex: Texture2D, bottom_center: Vector2, z: int, tint: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.position = (bottom_center - Vector2(tex.get_width() / 2.0, tex.get_height())).round()
	s.z_index = z
	s.modulate = tint
	add_child(s)
	return s


## Le poisson change de plan seulement loin de la plante, pour ne pas « sauter » devant elle.
func _choose_depth(f: Fish) -> void:
	var px := mid_plant.position.x + mid_plant.texture.get_width() / 2.0
	if absf(f.pos.x - px) > 160.0 and absf(f.target.x - px) > 160.0:
		f.depth = 0 if randf() < 0.35 else 1
	_apply_depth()


func _apply_depth() -> void:
	if fish == null:
		return
	fish.z_index = -2 if fish.depth == 0 else 2
	fish.modulate = FISH_BACK_TINT if fish.depth == 0 else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		fish.go_to(event.position)


func _process(delta: float) -> void:
	bubble_t -= delta
	if bubble_t <= 0.0:
		bubble_t = randf_range(0.15, 0.6)
		bubbles.append([bubble_src + Vector2(randf_range(-3, 3), 0), randf_range(45, 75), randi_range(2, 4), randf() * TAU])
	for bb in bubbles:
		bb[0].y -= bb[1] * delta
		bb[3] += delta * 4.0
	bubbles = bubbles.filter(func(bb): return bb[0].y > 20.0)
	queue_redraw()


func _draw() -> void:
	for bb in bubbles:
		var p: Vector2 = (bb[0] + Vector2(sin(bb[3]) * 2.0, 0)).round()
		var r: int = bb[2]
		draw_arc(p, r, 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.7), 1.0, false)
		draw_rect(Rect2(p + Vector2(-r * 0.5, -r * 0.6).round(), Vector2(1, 1)), Color(1, 1, 1, 0.9))
