extends Node2D
## Le bac vivant : eau simulée (WaterSim), guppys (comportement, génétique, reproduction),
## nourriture, jour et nuit, pondoir, interface.

const SAND_H := 72
const STEP_SECONDS := 600.0              # pas de la chimie : 10 min de jeu
const SPEEDS := [["x1", 1.0], ["x60", 60.0], ["x600", 600.0], ["x3600", 3600.0]]
const LIGHT_ON := 10.0                   # éclairage de 10 h à 19 h : 9 h (RECHERCHE_EAU : 7 à 9 h avec CO2)
const LIGHT_OFF := 19.0
const LAMPS := [["faible", 60.0], ["moyen", 120.0], ["fort", 220.0]]   # PAR à la surface, µmol/m²/s
const FLAKE_SINK := 9.0                  # px / s
const FLAKE_ROT := 60.0                  # s sur le sable avant de pourrir
const MAX_FISH := 80
const CANNIBAL := 0.0012                 # par adulte libre et par heure (choix de jeu)
const PLANT_COVER := 0.4                 # part des attaques évitées grâce aux plantes (choix de jeu)
const MAX_SHRIMP := 120
const MAX_SNAIL := 80
const SHRIMP_PREY := 0.0008              # bébé crevette mangé, par guppy adulte et par heure (choix de jeu)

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
var male_tex: Array[Texture2D] = []
var female_tex: Array[Texture2D] = []
var plant_x: Array[float] = []
var plants: Array[StemPlant] = []
var cuttings: Array = []                 # boutures flottantes : [nœuds, x, profondeur]
var prune_mode := false
var lamp_i := 1
var prune_btn: Button
var co2_btn: Button
var lamp_btn: Button
var next_id := 1
var box_min := Vector3.ZERO              # pondoir (dans l'eau, contre la vitre avant)
var box_max := Vector3.ZERO
var free_min := Vector3(70, 40, 30)
var free_max := Vector3(1210, 560, 370)
var eaten_fry := 0
var show_genes := false
var msg_t := 0.0

var critters: Array[Critter] = []
var clutches: Array = []                 # pontes de planorbe : [position, œufs, jours restants]
var algae := Algae.new()
var shrimp_tex: Array[Texture2D] = []
var snail_tex: Array[Texture2D] = []
var shrimp_walk: Array = []
var sel_critter: Critter
var eaten_shrimp := 0
var glass_mat: ShaderMaterial
var hair_node: Node2D
var rock_x := 0.0

var light: CanvasModulate
var hud_time: Label
var hud_pop: Label
var hud_info: Label
var hud_test: Label
var hud_msg: Label
var speed_btn: Button
var card_bar: HBoxContainer
var box_btn: Button
var genes_btn: Button


func _ready() -> void:
	view.size = get_viewport_rect().size
	view.sand_h = SAND_H
	var w := view.size.x
	free_max = Vector3(w - 70.0, 560.0, 370.0)
	box_min = Vector3(w - 330.0, 390.0, 15.0)
	box_max = Vector3(w - 110.0, 545.0, 70.0)
	_build_decor(w)
	shadow_tex = _shadow_texture()
	male_tex = _frames("res://art/guppy/rot_%d.png")
	female_tex = _frames("res://art/guppy_f/rot_%d.png")

	water.reset()
	water.seed_mature_media()
	for i in 3 * 144:
		water.step(1.0 / 144.0)

	# Fondateurs : trois mâles de souches différentes, trois femelles porteuses de gènes cachés
	var founders := [
		Genome.founder(true, ["Grt"], ["Ssb", "Sst"], []),             # Snakeskin vert
		Genome.founder(true, [], ["Rdt", "Bcp"], ["b"]),                # Tuxedo queue rouge, blond caché
		Genome.founder(true, [], ["Var"], ["g"]),                       # bleu tacheté, doré caché
		Genome.founder(false, ["Rdt"], [], ["b"]),                      # porte queue rouge, blond caché
		Genome.founder(false, ["Var", "Grt"], [], ["g", "a"]),          # porte taches et vert, doré et albinos cachés
		Genome.founder(false, ["Bcp"], [], ["r", "b"]),                 # porte Tuxedo, bleu et blond cachés
	]
	for g in founders:
		var f := _spawn(g, randf_range(180.0, 240.0), Vector3(randf_range(200, w - 200), randf_range(200, 450), randf_range(60, 340)))
		f.health = 1.0

	# Équipe de nettoyage : 10 crevettes Neocaridina et 2 planorbes (souvent arrivés avec les plantes)
	shrimp_tex = _frames("res://art/shrimp/rot_%d.png")
	snail_tex = _frames("res://art/snail/rot_%d.png")
	for d in 8:
		shrimp_walk.append(_frames("res://art/shrimp/walk_" + str(d) + "_%d.png"))
	for i in 10:
		_spawn_critter(Critter.Kind.SHRIMP, randf_range(90.0, 200.0), i < 4, Vector3(randf_range(100, w - 100), 0, randf_range(40, 360)))
	for i in 2:
		_spawn_critter(Critter.Kind.SNAIL, 60.0, false, Vector3(randf_range(100, w - 100), 0, randf_range(40, 360)))

	light = CanvasModulate.new()
	add_child(light)
	_build_hud()


func _frames(pattern: String) -> Array[Texture2D]:
	var t: Array[Texture2D] = []
	for i in 8:
		t.append(load(pattern % i))
	return t


func _spawn(g: Genome, age_days: float, at: Vector3) -> Guppy:
	var f := Guppy.new()
	f.id = next_id
	next_id += 1
	f.view = view
	f.tank = self
	f.bounds_min = free_min
	f.bounds_max = free_max
	f.init_genome(g, age_days)
	f.pos = at.clamp(free_min, free_max)
	f.yaw = randf() * TAU
	add_child(f)
	f.setup_look(shadow_tex)
	fishes.append(f)
	return f


func _spawn_critter(k: Critter.Kind, age_days: float, is_male: bool, at: Vector3) -> Critter:
	var c := Critter.new()
	c.id = next_id
	next_id += 1
	c.view = view
	c.tank = self
	c.init(k, age_days, is_male)
	c.pos = at
	add_child(c)
	if k == Critter.Kind.SHRIMP:
		c.setup(shrimp_tex, shrimp_walk)
	else:
		c.setup(snail_tex)
	critters.append(c)
	return c


func _count(k: Critter.Kind) -> int:
	var n := 0
	for c in critters:
		if c.kind == k and not c.dead:
			n += 1
	return n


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

	var sand := ColorRect.new()                    # sable en perspective (shaders/sand.gdshader)
	var sand_tex: Texture2D = load("res://art/sand.png")
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sand.gdshader")
	sm.set_shader_parameter("sand_tex", sand_tex)
	sm.set_shader_parameter("rect_size", Vector2(w, SAND_H))
	sm.set_shader_parameter("tex_size", Vector2(sand_tex.get_width(), sand_tex.get_height()))
	sm.set_shader_parameter("far_x", 0.82)
	sm.set_shader_parameter("far_fog", 0.5)
	sand.material = sm
	sand.position = Vector2(0, view.size.y - SAND_H)
	sand.size = Vector2(w, SAND_H)
	sand.z_index = -9
	sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sand)

	var leaves: Array[Texture2D] = [load("res://art/rotala/leaf_0.png"), load("res://art/rotala/leaf_3.png"), load("res://art/rotala/leaf_10.png")]
	for p in [[0.10, 340.0, 7], [0.58, 330.0, 8], [0.86, 320.0, 7], [0.26, 170.0, 6]]:
		_add_plant(leaves, w * p[0], p[1], p[2], randf_range(8.0, 14.0))
	_decor(load("res://art/rock.png"), w * 0.70, 80.0, 14.0)
	rock_x = w * 0.70
	hair_node = Node2D.new()                     # algues filamenteuses sur la roche et le sable
	hair_node.z_index = view.order(60.0) + 2
	hair_node.draw.connect(_draw_hair)
	add_child(hair_node)
	var glass := ColorRect.new()                 # film d'algues sur la vitre avant
	glass.size = view.size
	glass.z_index = 200
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass_mat = ShaderMaterial.new()
	glass_mat.shader = load("res://shaders/algae_glass.gdshader")
	glass.material = glass_mat
	add_child(glass)
	bubble_src = Vector3(w * 0.93, 0.0, 330.0)


func _add_plant(leaves: Array[Texture2D], x: float, d: float, n_stems: int, height: float) -> StemPlant:
	var pl := StemPlant.new()
	pl.view = view
	pl.tank = self
	pl.base_x = x
	pl.depth = d
	add_child(pl)
	pl.setup(leaves, n_stems, height)
	plants.append(pl)
	plant_x.append(x)
	return pl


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
	_btn(bar, "Changer 25 % d'eau", _change_water)
	_btn(bar, "Tests d'eau", _toggle_tests)
	_btn(bar, "Banc d'essai", func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	var bar2 := HBoxContainer.new()
	bar2.position = Vector2(170, 64)
	bar2.add_theme_constant_override("separation", 8)
	layer.add_child(bar2)
	prune_btn = _btn(bar2, "", _toggle_prune)
	_btn(bar2, "Engrais", _fertilize)
	co2_btn = _btn(bar2, "", _toggle_co2)
	lamp_btn = _btn(bar2, "", _next_lamp)
	_btn(bar2, "Jeter les boutures", func(): cuttings.clear())
	var bar3 := HBoxContainer.new()
	bar3.position = Vector2(170, 118)
	bar3.add_theme_constant_override("separation", 8)
	layer.add_child(bar3)
	_btn(bar3, "+ 5 crevettes", _add_shrimp)
	_btn(bar3, "+ 2 planorbes", _add_snails)
	_btn(bar3, "Nettoyer la vitre", _clean_glass)
	_btn(bar3, "Retirer les filamenteuses", _remove_hair)

	hud_pop = _label(layer, Vector2(14, 174))
	hud_msg = _label(layer, Vector2(14, 224))
	hud_test = _label(layer, Vector2(view.size.x - 300, 70))
	hud_test.visible = false
	hud_info = _label(layer, Vector2(14, view.size.y - 245))

	card_bar = HBoxContainer.new()
	card_bar.position = Vector2(14, view.size.y - 62)
	card_bar.add_theme_constant_override("separation", 8)
	layer.add_child(card_bar)
	genes_btn = _btn(card_bar, "", _toggle_genes)
	box_btn = _btn(card_bar, "", _toggle_box)
	_btn(card_bar, "Retirer du bac", _remove_selected)


func _label(layer: CanvasLayer, at: Vector2) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(l)
	return l


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _next_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()


func _toggle_prune() -> void:
	prune_mode = not prune_mode
	if prune_mode:
		message("Taille : touche une tige à l'endroit où couper. Touche le sable pour replanter une bouture.")


func _fertilize() -> void:
	water.fertilize()
	message("Engrais ajouté : nitrates, phosphates, potassium, fer.")


func _toggle_co2() -> void:
	water.co2_on = not water.co2_on


func _next_lamp() -> void:
	lamp_i = (lamp_i + 1) % LAMPS.size()


func _change_water() -> void:
	water.change_water(0.25)
	algae.change_water(0.25)


func _add_shrimp() -> void:
	for i in 5:
		if _count(Critter.Kind.SHRIMP) < MAX_SHRIMP:
			_spawn_critter(Critter.Kind.SHRIMP, randf_range(80.0, 150.0), randf() < 0.4, Vector3(randf_range(200, view.size.x - 200), 0, randf_range(40, 200)))
	message("5 crevettes ajoutées. Elles craignent l'ammoniaque et les nitrites bien plus que les guppys.")


func _add_snails() -> void:
	for i in 2:
		if _count(Critter.Kind.SNAIL) < MAX_SNAIL:
			_spawn_critter(Critter.Kind.SNAIL, 60.0, false, Vector3(randf_range(200, view.size.x - 200), 0, randf_range(40, 200)))
	message("2 planorbes ajoutés. Trop de nourriture et ils pulluleront.")


func _clean_glass() -> void:
	algae.clean_glass()
	message("Vitre grattée : le film d'algues est parti, mais il reviendra si la lumière ou les nutriments sont en excès.")


func _remove_hair() -> void:
	algae.remove_hair()
	message("Filamenteuses retirées à la main. Elles repousseront si les plantes manquent de CO2 sous forte lumière.")


func _toggle_tests() -> void:
	hud_test.visible = not hud_test.visible


func _toggle_genes() -> void:
	show_genes = not show_genes


func message(t: String) -> void:
	hud_msg.text = t
	msg_t = 6.0


## Mettre la femelle sélectionnée au pondoir, ou en sortir tout ce qui s'y trouve.
func _toggle_box() -> void:
	if selected == null:
		return
	if selected.in_box:
		for f in fishes:
			if f.in_box:
				_set_box(f, false)
		message("Pondoir vidé : tout le monde retourne dans le bac.")
	elif not selected.male:
		_set_box(selected, true)
		message("Femelle n°%d au pondoir : ses petits y seront à l'abri." % selected.id)


func _set_box(f: Guppy, inside: bool) -> void:
	f.in_box = inside
	f.bounds_min = box_min if inside else free_min
	f.bounds_max = box_max if inside else free_max
	f.pos = f.pos.clamp(f.bounds_min, f.bounds_max) if not inside else (box_min + box_max) * 0.5
	f.decide()


func _remove_selected() -> void:
	if selected == null:
		return
	fishes.erase(selected)
	selected.queue_free()
	message("Poisson n°%d retiré du bac." % selected.id)
	selected = null


## Nourriture proportionnelle à la population (≈ 3 % du poids par jour).
func feed() -> void:
	var mass := 0.0
	var boxed := false
	for g in fishes:
		if not g.dead:
			mass += g.mass
			boxed = boxed or g.in_box
	var n := clampi(int(ceil(mass * 1000.0 * 0.03 / Guppy.FLAKE_MG)), 4, 60)
	for i in n:
		flakes.append([Vector3(randf_range(view.size.x * 0.2, view.size.x * 0.7), 560.0, randf_range(80, 300)), 0.0])
	if boxed:
		for i in 3:
			flakes.append([Vector3(randf_range(box_min.x, box_max.x), box_max.y, (box_min.z + box_max.z) * 0.5), 0.0])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _touch_plants(event.position):
			return
		selected = null
		sel_critter = null
		var best := 90.0
		for g in fishes:
			var d := g.position.distance_to(event.position)
			if d < best:
				best = d
				selected = g
		for c in critters:
			var d := c.position.distance_to(event.position)
			if d < best * 0.8:
				best = d
				sel_critter = c
				selected = null


## Taille d'une tige, ou replantation d'une bouture sur le sable. Renvoie vrai si le toucher est pris.
func _touch_plants(at: Vector2) -> bool:
	var sand_top := view.size.y - SAND_H
	if at.y >= sand_top and not cuttings.is_empty():
		var d := clampf((view.size.y - 10.0 - at.y) / (SAND_H - 16.0), 0.0, 1.0) * DepthView.DEPTH
		var wp := view.unproject(at, d)
		var c: Array = cuttings.pop_front()
		var best: StemPlant = null
		for pl in plants:
			if absf(pl.base_x - wp.x) < 70.0 and absf(pl.depth - d) < 80.0:
				best = pl
		if best == null:
			best = _add_plant(plants[0].leaf_tex, wp.x, d, 0, 0.0)
		best.plant_cutting(c[0], wp.x - best.base_x, d - best.depth)
		message("Bouture replantée : elle s'enracine en une semaine environ.")
		return true
	if not prune_mode:
		return false
	var hit = null
	var bd := 26.0
	for pl in plants:
		for h in pl.hit_points:
			var dd: float = at.distance_to(h[0])
			if dd < bd:
				bd = dd
				hit = [pl, h[1], h[2]]
	if hit == null:
		return false
	var top: Array = hit[0].cut(hit[1], hit[2])
	if not top.is_empty():
		cuttings.append([top, at.x, hit[0].depth])
		message("Tige coupée : deux pousses vont partir sous la coupe. La bouture flotte en surface.")
	return true


# --- Services pour le cerveau des guppys -----------------------------------------

func _in_box(p: Vector3) -> bool:
	return p.x >= box_min.x - 2 and p.x <= box_max.x + 2 and p.z <= box_max.z + 2 and p.y >= box_min.y - 2


func nearest_flake(p: Vector3, boxed: bool):
	var best = null
	var bd := 900.0                      # la nourriture qui tombe se voit de loin
	for f in flakes:
		if _in_box(f[0]) != boxed:
			continue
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
		if not g.male and not g.dead and g.in_box == m.in_box and not g.is_fry():
			var d := m.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


func school_center(me: Guppy) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for g in fishes:
		if g != me and not g.dead and not g.in_box and not g.is_fry():
			c += g.pos
			n += 1
	return c / n if n > 0 else me.pos


## La femelle accepte-t-elle ? Elle préfère un mâle orange à grande queue, un mâle nouveau,
## et elle est bien plus réceptive vierge (Houde ; Rowe ; Evans & Magurran). Coefficients : choix de jeu.
func try_mate(m: Guppy, f: Guppy, display: bool) -> void:
	if not m.mature or not f.mature or f.dead or m.dead or m.in_box != f.in_box:
		return
	var day := clock / 86400.0
	var amount := 1.0 - 0.15 * m.genome.inbreeding()      # moins de sperme chez le consanguin
	if not display:
		if randf() < 0.3:
			f.receive(m, amount * 0.3, day)
		return
	var p := 0.35 * m.genome.attractiveness()
	if f.sperm.is_empty():
		p *= 2.5
	if day - f.last_mate < 3.0:
		p *= 0.3
	var novel := true
	for s in f.sperm:
		if s[2] == m.id:
			novel = false
	if novel:
		p *= 1.5
	if randf() < p:
		f.receive(m, amount, day)


func give_birth(f: Guppy) -> void:
	var alive := 0
	for g in fishes:
		if not g.dead:
			alive += 1
	var n := f.brood_size()
	var room := maxi(MAX_FISH - alive, 0)
	var born := mini(n, room)
	for i in born:
		var s: Array = f.pick_father()
		var g := Genome.cross(f.genome, s[0])
		var at := f.pos + Vector3(randf_range(-20, 20), randf_range(-10, 10), randf_range(-15, 15))
		var baby := _spawn(g, 0.0, at)
		baby.hunger = 0.0
		baby.mother_id = f.id
		baby.father_id = s[2]
		baby.generation = f.generation + 1
		if f.in_box:
			_set_box(baby, true)
			baby.pos = at.clamp(box_min, box_max)
	var t := "Naissance : %d alevins de la femelle n°%d" % [born, f.id]
	if born < n:
		t += " (%d de plus ne trouvent pas de place)" % (n - born)
	message(t)


# --- Services pour les crevettes et planorbes ----------------------------------

## Point de broutage : sable, roche, plante, vitre du fond (escargot seulement).
func critter_spot(k: Critter.Kind) -> Array:
	var w := view.size.x
	var r := randf()
	if k == Critter.Kind.SNAIL and r < 0.35:
		return [Vector3(randf_range(80, w - 80), randf_range(20, 480), DepthView.DEPTH - 4.0), true]
	if r < 0.65 or plants.is_empty():
		return [Vector3(randf_range(60, w - 60), 0.0, randf_range(20, 380)), false]
	if r < 0.75:
		return [Vector3(rock_x + randf_range(-50, 50), randf_range(10, 40), 80.0 + randf_range(-10, 10)), false]
	var pl: StemPlant = plants[randi() % plants.size()]
	return [Vector3(pl.base_x + randf_range(-25, 25), randf_range(10, 180), pl.depth + randf_range(-10, 10)), false]


## Broutage : les restes de nourriture d'abord, puis les algues. Renvoie les mg mangés.
func graze(need: float, grams: float, days: float, snail: bool) -> float:
	var got := 0.0
	for i in range(flakes.size() - 1, -1, -1):    # paillettes tombées sur le sable
		if got >= need:
			break
		if flakes[i][1] > 0.0:
			flakes.remove_at(i)
			got += Guppy.FLAKE_MG
	var w := minf(water.waste * 0.5, maxf(need - got, 0.0))
	water.waste -= w
	got += w
	if got < need:
		got += algae.graze(need - got, grams, days, snail)
	return got


func has_male_shrimp() -> bool:
	for c in critters:
		if c.kind == Critter.Kind.SHRIMP and c.male and c.mature and not c.dead:
			return true
	return false


func shrimp_hatch(mom: Critter, eggs: int) -> void:
	var born := mini(eggs, maxi(MAX_SHRIMP - _count(Critter.Kind.SHRIMP), 0))
	for i in born:
		var b := _spawn_critter(Critter.Kind.SHRIMP, 0.0, randf() < 0.5, mom.pos + Vector3(randf_range(-15, 15), 0, randf_range(-10, 10)))
		b.hunger = 0.0
	message("La crevette n°%d a libéré %d petites crevettes." % [mom.id, born])


func add_clutch(at: Vector3, eggs: int, days: float) -> void:
	clutches.append([at, eggs, days])


func on_death(f: Guppy) -> void:
	message("Le poisson n°%d est mort (%s)." % [f.id, f.cause])


## Une heure de jeu : les adultes libres mangent des alevins, les corps disparaissent.
func _hourly() -> void:
	var hunters := 0
	for g in fishes:
		if not g.dead and not g.in_box and g.length >= 2.5:
			hunters += 1
	var p := hunters * CANNIBAL * (1.0 - PLANT_COVER)
	var keep: Array[Guppy] = []
	for g in fishes:
		var gone := false
		if not g.dead and not g.in_box and g.is_fry() and randf() < p:
			eaten_fry += 1
			gone = true
		if g.dead and g.pos.y <= 7.0 and randf() < 1.0 / 24.0:
			gone = true                       # le corps finit par disparaître
		if gone:
			if g == selected:
				selected = null
			g.queue_free()
		else:
			keep.append(g)
	fishes = keep
	# bébés crevettes mangés par les guppys adultes ; les plantes denses les cachent
	var stems := 0
	for pl in plants:
		stems += pl.live_stems()
	var cover := clampf(stems / 80.0, 0.0, 0.85)
	var ps := hunters * SHRIMP_PREY * (1.0 - cover)
	var kc: Array[Critter] = []
	for c in critters:
		var gone := false
		if c.kind == Critter.Kind.SHRIMP and not c.dead and c.is_baby() and randf() < ps:
			eaten_shrimp += 1
			gone = true
		if c.dead and c.dead_t > 20.0:
			gone = true
		if gone:
			if c == sel_critter:
				sel_critter = null
			c.queue_free()
		else:
			kc.append(c)
	critters = kc
	# éclosion des pontes de planorbe
	var kept: Array = []
	for cl in clutches:
		cl[2] -= 1.0 / 24.0
		if cl[2] > 0.0:
			kept.append(cl)
			continue
		for i in mini(cl[1], maxi(MAX_SNAIL - _count(Critter.Kind.SNAIL), 0)):
			var b := _spawn_critter(Critter.Kind.SNAIL, 0.0, false, cl[0] + Vector3(randf_range(-10, 10), 0, 0))
			b.hunger = 0.0
	clutches = kept


# --- Temps ---------------------------------------------------------------------

func _process(delta: float) -> void:
	acc += delta * SPEEDS[speed_i][1]
	var steps := 0
	while acc >= STEP_SECONDS and steps < 40:
		acc -= STEP_SECONDS
		steps += 1
		clock += STEP_SECONDS
		var mass := 0.0
		for g in fishes:
			if not g.dead:
				mass += g.mass
		for c in critters:
			if not c.dead:
				mass += c.mass
		water.biomass = mass
		var hour_now := fmod(clock / 3600.0, 24.0)
		water.lights = hour_now >= LIGHT_ON and hour_now < LIGHT_OFF
		for pl in plants:
			pl.grow(STEP_SECONDS / 86400.0, water, LAMPS[lamp_i][1])
		var vigor := 0.0
		for pl in plants:
			vigor = maxf(vigor, clampf(pl.rate_avg / 0.6, 0.0, 1.0))
		algae.grow(STEP_SECONDS / 86400.0, water, LAMPS[lamp_i][1] if water.lights else 0.0, vigor)
		water.step(STEP_SECONDS / 86400.0)
		for g in fishes.duplicate():
			g.live(STEP_SECONDS / 3600.0, water)
		for c in critters.duplicate():
			c.live(STEP_SECONDS / 3600.0, water)
		if int(clock) % 3600 == 0:
			_hourly()
	if steps >= 40:
		acc = 0.0
	var hour := fmod(clock / 3600.0, 24.0)
	night = hour < LIGHT_ON or hour >= LIGHT_OFF
	var dawn := clampf(minf(hour - (LIGHT_ON - 0.5), LIGHT_OFF - hour) / 0.5, 0.0, 1.0)
	light.color = Color(0.22, 0.27, 0.42).lerp(Color.WHITE, dawn)

	_separate(delta)
	_update_flakes(delta)
	_update_bubbles(delta)
	_update_hud(hour, delta)
	var gd := algae.diatoms + algae.green
	glass_mat.set_shader_parameter("cover", algae.glass_cover())
	glass_mat.set_shader_parameter("brown", algae.diatoms / gd if gd > 0.0 else 0.5)
	hair_node.queue_redraw()
	queue_redraw()


## Les poissons s'écartent un peu les uns des autres, et les poissons libres contournent le pondoir.
func _separate(delta: float) -> void:
	var live: Array[Guppy] = []
	for g in fishes:
		if not g.dead:
			live.append(g)
	for i in live.size():
		var a := live[i]
		for j in range(i + 1, live.size()):
			var b := live[j]
			if a.in_box != b.in_box:
				continue
			var d := a.pos - b.pos
			var r := 18.0 * (a.body_scale + b.body_scale)
			var dist := d.length()
			if dist < r and dist > 0.01:
				var push := d / dist * minf(r - dist, 40.0 * delta)
				a.pos += push * 0.5
				b.pos -= push * 0.5
	for g in live:
		if not g.in_box:
			g.pos = g.pos.move_toward(keep_out(g.pos), 120.0 * delta)


## Point équivalent hors du pondoir (pour les poissons libres).
func keep_out(p: Vector3) -> Vector3:
	var m := 14.0
	var lo := box_min - Vector3(m, m, m)
	var hi := box_max + Vector3(m, m, m)
	if p.x < lo.x or p.x > hi.x or p.y < lo.y or p.z > hi.z:
		return p
	var options := [Vector3(p.x, p.y, hi.z + 2.0), Vector3(p.x, lo.y - 2.0, p.z), Vector3(lo.x - 2.0, p.y, p.z)]
	var best: Vector3 = options[0]
	for o in options:
		if p.distance_to(o) < p.distance_to(best):
			best = o
	return best


func _update_flakes(delta: float) -> void:
	var keep: Array = []
	for f in flakes:
		var floor_y := box_min.y if _in_box(f[0]) else 6.0
		if f[0].y > floor_y:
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


func _update_hud(hour: float, delta: float) -> void:
	var day := int(clock / 86400.0)
	hud_time.text = "Jour %d  %02d:%02d" % [day, int(hour), int(fmod(hour, 1.0) * 60.0)]
	speed_btn.text = "Vitesse " + str(SPEEDS[speed_i][0])
	var m := 0
	var fe := 0
	var young := 0
	var fry := 0
	for g in fishes:
		if g.dead:
			continue
		if g.is_fry():
			fry += 1
		elif g.male and g.age >= Guppy.MALE_LOOK:
			m += 1
		elif not g.male and g.mature:
			fe += 1
		else:
			young += 1
	var sh := [0, 0, 0, 0]
	var sn := 0
	for c in critters:
		if c.dead:
			continue
		if c.kind == Critter.Kind.SNAIL:
			sn += 1
		elif not c.mature:
			sh[2] += 1
		else:
			sh[0 if c.male else 1] += 1
			if c.berried:
				sh[3] += 1
	hud_pop.text = "Guppys : %d mâles, %d femelles, %d jeunes, %d alevins   (alevins mangés : %d)\nCrevettes : %d mâles, %d femelles (%d grainées), %d jeunes   (mangées : %d)   Planorbes : %d (%d pontes)" % [
		m, fe, young, fry, eaten_fry, sh[0], sh[1], sh[3], sh[2], eaten_shrimp, sn, clutches.size()]
	msg_t -= delta
	if msg_t <= 0.0:
		hud_msg.text = ""
	card_bar.visible = selected != null
	if selected:
		var t := selected.describe()
		if show_genes:
			t += "\nGènes : " + selected.genome.genotype_text()
		hud_info.text = t
		genes_btn.text = "Cacher les gènes" if show_genes else "Voir les gènes"
		box_btn.text = "Sortir du pondoir" if selected.in_box else "Mettre au pondoir"
		box_btn.visible = selected.in_box or (not selected.male and selected.mature)
	elif sel_critter:
		hud_info.text = sel_critter.describe()
	else:
		hud_info.text = "Touche un poisson, une crevette ou un escargot pour voir sa fiche."
	prune_btn.text = "Taille : oui" if prune_mode else "Taille : non"
	co2_btn.text = "CO2 : oui" if water.co2_on else "CO2 : non"
	lamp_btn.text = "Lumière : " + str(LAMPS[lamp_i][0])
	if hud_test.visible:
		var stems := 0
		var rate := 0.0
		var lim := ""
		for pl in plants:
			stems += pl.live_stems()
			rate = maxf(rate, pl.rate_avg)
			if pl.limit != "":
				lim = pl.limit
		hud_test.text = "Température %.1f °C\npH %.2f\nKH %.1f °d\nNH3 %.3f mg/L\nNO2 %.2f mg/L\nNO3 %.0f mg/L\nPO4 %.2f mg/L\nK %.1f mg/L\nFe %.2f mg/L\nO2 %.1f mg/L\nCO2 %.0f mg/L\nGH %.1f °d\n\nPlantes : %d tiges\npousse %.1f cm/jour\nfreinées par : %s\n\nAlgues (mg) : diatomées %d\nvertes %d, filamenteuses %d\nsilicates %.1f mg/L" % [
			water.temp, water.ph(), water.kh, water.nh3_free(), water.no2_mg(), water.no3_mg(), water.po4, water.k, water.fe,
			water.o2, water.co2, water.gh, stems, rate, lim if lim != "" else "rien",
			int(algae.diatoms), int(algae.green), int(algae.hair), algae.silica]


## Bouture flottante : une tige couchée sous la surface, qui dérive doucement.
func _draw_cutting(c: Array) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var x: float = c[1] + sin(t * 0.3 + c[1]) * 20.0
	var p := view.project(Vector3(x, StemPlant.SURFACE_H - 6.0, 40.0))
	var tex: Texture2D = plants[0].leaf_tex[0]
	var n: int = c[0].size()
	var len := 0.0
	for nd in c[0]:
		len += nd.len * StemPlant.PX_PER_CM
	draw_line(p, p + Vector2(len, 0), Color(0.32, 0.45, 0.2), 2.0)
	for i in n:
		var q := p + Vector2(len * (i + 1) / float(n), 0)
		draw_texture_rect(tex, Rect2(q - Vector2(10, 8), Vector2(20, 10)), false, Color(1, 1, 1, 0.9))


func _draw() -> void:
	for f in flakes:
		var p: Vector2 = view.project(f[0]).round()
		draw_rect(Rect2(p, Vector2(3, 2)), Color(0.85, 0.45, 0.2))
	for bb in bubbles:
		var p: Vector2 = (view.project(bb[0]) + Vector2(sin(bb[3]) * 2.0, 0)).round()
		var r: float = bb[2] * view.scale(bb[0].z)
		draw_arc(p, r, 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.6), 1.0, false)
		draw_rect(Rect2(p + Vector2(-r * 0.5, -r * 0.6).round(), Vector2(1, 1)), Color(1, 1, 1, 0.8))
	for c in cuttings:
		_draw_cutting(c)
	if selected:
		draw_arc(selected.position, 46.0 * selected.scale.x, 0, TAU, 32, Color(1, 1, 1, 0.5), 1.5, true)
	if sel_critter:
		draw_arc(sel_critter.position, 40.0 * sel_critter.scale.x, 0, TAU, 24, Color(1, 1, 1, 0.5), 1.5, true)
	for cl in clutches:                  # pontes : petites masses gélatineuses
		var p := view.project(cl[0])
		draw_circle(p, 3.0 * view.scale(cl[0].z), Color(0.95, 0.85, 0.7, 0.55))
	# pondoir : boîte transparente suspendue contre la vitre avant
	var a := view.project(Vector3(box_min.x - 12, box_max.y + 14, box_max.z))
	var b := view.project(Vector3(box_max.x + 12, box_min.y - 14, box_max.z))
	draw_rect(Rect2(a, b - a), Color(0.85, 0.95, 1.0, 0.07))
	draw_rect(Rect2(a, b - a), Color(0.85, 0.95, 1.0, 0.45), false, 2.0)


## Algues filamenteuses : touffes ondulantes sur la roche et çà et là sur le sable.
func _draw_hair() -> void:
	var n := int(algae.hair_cover() * 120.0)
	if n == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var t := Time.get_ticks_msec() / 1000.0
	for i in n:
		var on_rock := i % 3 != 2
		var base := Vector3(rock_x + rng.randf_range(-70, 70), rng.randf_range(20, 70), 80.0 + rng.randf_range(-10, 10)) if on_rock \
			else Vector3(rng.randf_range(60, view.size.x - 60), 0.0, rng.randf_range(30, 380))
		var h := rng.randf_range(25, 70) * (0.4 + 0.6 * algae.hair_cover())
		var pts := PackedVector2Array()
		for j in 6:
			var y := h * j / 5.0
			var sway := sin(t * 0.8 + i + y * 0.05) * y * 0.15
			pts.append(view.project(base + Vector3(sway, y, 0)))
		hair_node.draw_polyline(pts, Color(0.36, 0.58, 0.16, 0.9), 2.0)
