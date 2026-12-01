extends Node2D
## Étape 3 : le bac vivant. Plusieurs guppys, eau simulée (WaterSim), nourriture, jour et nuit.

const SAND_H := 72
const STEP_SECONDS := 600.0              # pas de la chimie : 10 min de jeu
const SPEEDS := [["x1", 1.0], ["x60", 60.0], ["x600", 600.0]]
const LIGHT_ON := 9.0                    # heures d'éclairage
const LIGHT_OFF := 21.0
const FLAKES_PER_MEAL := 15
const FLAKE_SINK := 9.0                  # px / s
const FLAKE_ROT := 60.0                  # s sur le sable avant de pourrir

var view := DepthView.new()
var water := WaterSim.new()
var fishes: Array[Guppy] = []
var flakes: Array = []                   # [position 3D, temps passé au fond]
var bubbles: Array = []
var bubble_t := 0.0
var bubble_src := Vector3.ZERO
var clock := 10.0 * 3600.0               # secondes de jeu depuis le jour 0, 0 h
var acc := 0.0
var speed_i := 0
var night := false
var selected: Guppy
var shadow_tex: Texture2D

var light: CanvasModulate
var hud_time: Label
var hud_info: Label
var hud_test: Label
var speed_btn: Button


func _ready() -> void:
	view.size = get_viewport_rect().size
	view.sand_h = SAND_H
	var w := view.size.x
	_build_decor(w)
	shadow_tex = _shadow_texture()

	# eau déjà cyclée (bactéries d'un filtre mûr), quelques jours pour se stabiliser
	water.reset()
	water.seed_mature_media()
	for i in 3 * 144:
		water.step(1.0 / 144.0)

	var male_tex := _frames("res://art/guppy/rot_%d.png")
	var female_tex := _frames("res://art/guppy_f/rot_%d.png")
	for i in 6:
		var g := Guppy.new()
		g.view = view
		g.tank = self
		g.bounds_max = Vector3(w - 70.0, 560.0, 370.0)
		g.init(i < 3)
		g.pos = Vector3(randf_range(200, w - 200), randf_range(200, 450), randf_range(60, 340))
		g.yaw = randf() * TAU
		add_child(g)
		g.setup(male_tex if g.male else female_tex, shadow_tex)
		fishes.append(g)

	light = CanvasModulate.new()
	add_child(light)
	_build_hud()


func _frames(pattern: String) -> Array[Texture2D]:
	var t: Array[Texture2D] = []
	for i in 8:
		t.append(load(pattern % i))
	return t


# --- Décor ---------------------------------------------------------------------

func _build_decor(w: float) -> void:
	var bg := ColorRect.new()
	bg.size = view.size
	bg.z_index = -10
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("screen", view.size)
	bg.material = wm
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE   # sinon le fond avale les touchers
	add_child(bg)

	var sand := TextureRect.new()
	sand.texture = load("res://art/sand.png")
	sand.stretch_mode = TextureRect.STRETCH_TILE
	sand.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sand.position = Vector2(0, view.size.y - SAND_H)
	sand.size = Vector2(w, SAND_H)
	sand.z_index = -9
	sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sand)

	var plant: Texture2D = load("res://art/plant.png")
	_decor(plant, w * 0.10, 380.0, 6.0)
	_decor(plant, w * 0.58, 370.0, 6.0)
	_decor(plant, w * 0.86, 360.0, 6.0)
	_decor(plant, w * 0.26, 190.0, 8.0)
	_decor(load("res://art/rock.png"), w * 0.70, 80.0, 14.0)
	bubble_src = Vector3(w * 0.93, 0.0, 330.0)


func _decor(tex: Texture2D, x: float, d: float, sink: float) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pixel_sharp.gdshader")
	m.set_shader_parameter("tex_size", Vector2(tex.get_width(), tex.get_height()))
	m.set_shader_parameter("fog", view.fog(d))
	s.material = m
	var k := view.scale(d)
	s.scale = Vector2(k, k)
	s.position = view.project(Vector3(x, 0, d)) + Vector2(0, (sink - tex.get_height() / 2.0) * k)
	s.z_index = view.order(d)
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


# --- Interface -----------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var bar := HBoxContainer.new()
	bar.position = Vector2(12, 10)
	bar.add_theme_constant_override("separation", 8)
	layer.add_child(bar)
	hud_time = Label.new()
	hud_time.custom_minimum_size = Vector2(150, 0)
	bar.add_child(hud_time)
	speed_btn = _btn(bar, "", _next_speed)
	_btn(bar, "Nourrir", feed)
	_btn(bar, "Changer 25 % d'eau", func(): water.change_water(0.25))
	_btn(bar, "Tests d'eau", _toggle_tests)
	_btn(bar, "Banc d'essai", func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))

	hud_test = Label.new()
	hud_test.position = Vector2(view.size.x - 300, 70)
	hud_test.visible = false
	hud_test.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	layer.add_child(hud_test)

	hud_info = Label.new()
	hud_info.position = Vector2(14, view.size.y - 110)
	hud_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	layer.add_child(hud_info)


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _next_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()


func _toggle_tests() -> void:
	hud_test.visible = not hud_test.visible


func feed() -> void:
	for i in FLAKES_PER_MEAL:
		flakes.append([Vector3(randf_range(view.size.x * 0.25, view.size.x * 0.75), 560.0, randf_range(60, 300)), 0.0])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		selected = null
		var best := 90.0
		for g in fishes:
			var d := g.position.distance_to(event.position)
			if d < best:
				best = d
				selected = g


# --- Services pour le cerveau des guppys -----------------------------------------

func nearest_flake(p: Vector3):
	var best = null
	var bd := 900.0                      # la nourriture qui tombe se voit de loin
	for f in flakes:
		var d: float = p.distance_to(f[0])
		if d < bd:
			bd = d
			best = f[0]
	return best


func try_eat(g: Guppy) -> bool:
	for i in flakes.size():
		if g.pos.distance_to(flakes[i][0]) < 24.0:
			flakes.remove_at(i)
			water.eat(Guppy.FLAKE_MG)
			return true
	return false


func nearest_female(m: Guppy) -> Guppy:
	var best: Guppy = null
	var bd := 400.0
	for g in fishes:
		if not g.male and not g.dead:
			var d := m.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


func school_center(me: Guppy) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for g in fishes:
		if g != me and not g.dead:
			c += g.pos
			n += 1
	return c / n if n > 0 else me.pos


# --- Temps ---------------------------------------------------------------------

func _process(delta: float) -> void:
	acc += delta * SPEEDS[speed_i][1]
	while acc >= STEP_SECONDS:
		acc -= STEP_SECONDS
		clock += STEP_SECONDS
		var mass := 0.0
		for g in fishes:
			if not g.dead:
				mass += g.mass
		water.biomass = mass
		water.step(STEP_SECONDS / 86400.0)
		for g in fishes:
			g.live(STEP_SECONDS / 3600.0, water)
	var hour := fmod(clock / 3600.0, 24.0)
	night = hour < LIGHT_ON or hour >= LIGHT_OFF
	var dawn := clampf(minf(hour - (LIGHT_ON - 0.5), LIGHT_OFF - hour) / 0.5, 0.0, 1.0)
	light.color = Color(0.22, 0.27, 0.42).lerp(Color.WHITE, dawn)

	_update_flakes(delta)
	_update_bubbles(delta)
	_update_hud(hour)
	queue_redraw()


func _update_flakes(delta: float) -> void:
	var keep: Array = []
	for f in flakes:
		if f[0].y > 6.0:
			f[0].y -= FLAKE_SINK * delta
			f[0].x += sin(f[0].y * 0.05) * 6.0 * delta
		else:
			f[1] += delta
		if f[1] < FLAKE_ROT:
			keep.append(f)
		else:
			water.add_waste(Guppy.FLAKE_MG)  # nourriture perdue : elle pourrit
	flakes = keep


func _update_bubbles(delta: float) -> void:
	bubble_t -= delta
	if bubble_t <= 0.0:
		bubble_t = randf_range(0.15, 0.6)
		bubbles.append([bubble_src + Vector3(randf_range(-3, 3), 0, 0), randf_range(45, 75), randi_range(2, 4), randf() * TAU])
	for bb in bubbles:
		bb[0].y += bb[1] * delta
		bb[3] += delta * 4.0
	bubbles = bubbles.filter(func(bb): return view.project(bb[0]).y > 20.0)


func _update_hud(hour: float) -> void:
	var day := int(clock / 86400.0)
	hud_time.text = "Jour %d  %02d:%02d" % [day, int(hour), int(fmod(hour, 1.0) * 60.0)]
	speed_btn.text = "Vitesse " + str(SPEEDS[speed_i][0])
	hud_info.text = selected.describe() if selected else "Touche un poisson pour le voir de près."
	if hud_test.visible:
		hud_test.text = "Température %.1f °C\npH %.2f\nKH %.1f °d\nNH3 %.3f mg/L\nNO2 %.2f mg/L\nNO3 %.0f mg/L\nO2 %.1f mg/L" % [
			water.temp, water.ph(), water.kh, water.nh3_free(), water.no2_mg(), water.no3_mg(), water.o2]


func _draw() -> void:
	for f in flakes:
		var p: Vector2 = view.project(f[0]).round()
		draw_rect(Rect2(p, Vector2(3, 2)), Color(0.85, 0.45, 0.2))
	for bb in bubbles:
		var p: Vector2 = (view.project(bb[0]) + Vector2(sin(bb[3]) * 2.0, 0)).round()
		var r: float = bb[2] * view.scale(bb[0].z)
		draw_arc(p, r, 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.6), 1.0, false)
		draw_rect(Rect2(p + Vector2(-r * 0.5, -r * 0.6).round(), Vector2(1, 1)), Color(1, 1, 1, 0.8))
	if selected:
		draw_arc(selected.position, 46.0 * selected.scale.x, 0, TAU, 32, Color(1, 1, 1, 0.5), 1.5, true)
