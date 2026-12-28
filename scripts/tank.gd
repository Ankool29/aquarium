extends Node2D
## Le bac vivant : eau simulée (WaterSim), guppys (comportement, génétique, reproduction),
## nourriture, jour et nuit, pondoir, interface.

const SAND_H := 190                      # bande de sable plus large : on plante et on pose à toutes les profondeurs
const STEP_SECONDS := 600.0              # pas de la chimie : 10 min de jeu
const SPEEDS := [["x1", 1.0], ["x60", 60.0], ["x600", 600.0], ["x3600", 3600.0]]
const LIGHT_ON := 10.0                   # éclairage de 10 h à 19 h : 9 h (RECHERCHE_EAU : 7 à 9 h avec CO2)
const LIGHT_OFF := 19.0
const LAMPS := [["faible", 60.0], ["moyen", 120.0], ["fort", 220.0]]   # PAR à la surface, µmol/m²/s
const FLAKE_SINK := 9.0                  # px / s
const FLAKE_ROT := 60.0                  # s sur le sable avant de pourrir
const MAX_FISH := 80
const CANNIBAL := 0.0009                 # tentatives par adulte libre et par heure, × (1 + faim) (choix de jeu)
const SEE := 160.0                       # distance à laquelle un poisson suit ses voisins (choix de jeu)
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
var hunts := 0                           # chasses jouées à l'écran, et réussies
var hunts_won := 0
var tap_k := 1.0                         # force de la frayeur au toucher (accoutumance)
var tap_last := -1e9
var harass_ratio := [0.0, 0.0]          # pression des mâles : [bac, pondoir]
var feeders: Array[Guppy] = []          # guppys affamés, refaits à chaque image (étape 11)
var grid := {}                           # poissons rangés par cases de GRID px (x, profondeur)
const GRID := 80.0
var egg_dots := {}                       # position des œufs de chaque ponte, calculée une fois
var perf_ms := 0.0
var co2_fx: Vfx                          # filet de bulles du diffuseur de CO2 (étape 10)
const MAX_VFX := 30
const VFX_SIZE := {"nourriture": 2.0, "bulle_eclate": 1.2}   # agrandissement à l'écran (choix de jeu)
var show_genes := false
var msg_t := 0.0

var critters: Array[Critter] = []
var clutches: Array = []                 # pontes de planorbe : [position, œufs, jours restants]
var algae := Algae.new()
var shrimp_tex: Array[Texture2D] = []
var snail_tex: Array[Texture2D] = []
var shrimp_walk: Array = []
var sel_critter = null                   # crevette, escargot ou Corydoras touché
# --- étape 8 : Corydoras, Vallisneria, mousse de Java ---
const MAX_CORY := 40
const MAX_VALLIS := 30
var corys: Array[Cory] = []
var cory_tex: Array[Texture2D] = []
var cory_eggs: Array = []                # œufs sur la vitre : {x, y, n, t, len}
var last_big_change := -99.0             # jour du dernier grand changement d'eau
var eaten_eggs := 0
var vallis: Array[Vallis] = []
var mosses: Array = []                   # {x, y, d, cm, v} ; cm = diamètre du coussin
var moss_nodes: Array[Sprite2D] = []
var moss_tex: Array[Texture2D] = []
var eaten_shrimp := 0
var glass_mat: ShaderMaterial
var hair_node: Node2D
var rock_x := 0.0

# --- étape 7 : argent, stocks, sauvegarde, temps hors ligne ---
const AWAY_MAX := 3.0 * 86400.0          # plafond du temps rattrapé à la réouverture (CONCEPTION.md)
var money := Economy.START_MONEY
var stock: Dictionary = Economy.START_STOCK.duplicate()
var owned: Dictionary = Economy.START_OWNED.duplicate()
var tests: Dictionary = {}               # dernière mesure : nom -> texte
var use_save := true
var save_t := 60.0
var offline := false
var away := {"born": 0, "deaths": {}}
var money_lbl: Label
var tab_rows: Dictionary = {}
var tab := "Soins"
var shop_panel: PanelContainer
var shop_btns: Dictionary = {}
var away_panel: PanelContainer
var away_lbl: Label
var menu_row: HBoxContainer
var new_btn: Button
var sell_btn: Button
var feed_btn: Button
var fert_btn: Button
var strip_btn: Button
var drop_btns: Array[Button] = []
# --- étape 7 bis : interface ---
var ui: Control
var badges: Dictionary = {}              # stock -> pastille
var tab_btns: Dictionary = {}
var info_panel: PanelContainer
var test_panel: PanelContainer
var previews: Array[ShaderMaterial] = []
var cards: Array = []                    # [bouton, prix, id du matériel ou ""]
var preview_t := 0.0
var shop_grid: GridContainer
var shop_cat_btns: Dictionary = {}
var shop_detail: VBoxContainer
var shop_sel: Array = []                 # article ou souche choisi : [titre, prix, achat, matériel, conseil, aperçu]
var shop_buy_btn: Button
var bottom_bar: HBoxContainer
var tools_box: HBoxContainer            # tout ce qui se déploie depuis le bouton Outils
var tools_btn: Button
var pop_panel: PanelContainer
var pop_btn: Button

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

	shrimp_tex = _frames("res://art/shrimp/rot_%d.png")
	snail_tex = _frames("res://art/snail/rot_%d.png")
	for d in 8:
		shrimp_walk.append(_frames("res://art/shrimp/walk_" + str(d) + "_%d.png"))
	cory_tex = _frames("res://art/cory/rot_%d.png")
	moss_tex = [load("res://art/moss/moss_0.png"), load("res://art/moss/moss_1.png")]
	light = CanvasModulate.new()
	add_child(light)
	# les outils de test (--script) et l'option « nosave » partent d'un bac neuf, sans sauvegarde ni boutique
	var ua := OS.get_cmdline_user_args()
	use_save = "save" in ua or not ("--script" in OS.get_cmdline_args() or "nosave" in ua)
	var data := SaveGame.read() if use_save else {}
	if data.is_empty():
		_new_tank(w)
	else:
		_load(data)
	if not use_save:
		money = 1000000.0
		for k in stock:
			stock[k] = 1000000
		for k in owned:
			owned[k] = true
	_build_hud()
	if not data.is_empty():
		_catch_up(data)


func _new_tank(w: float) -> void:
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
	for i in 10:
		_spawn_critter(Critter.Kind.SHRIMP, randf_range(90.0, 200.0), i < 4, Vector3(randf_range(100, w - 100), 0, randf_range(40, 360)))
	for i in 2:
		_spawn_critter(Critter.Kind.SNAIL, 60.0, false, Vector3(randf_range(100, w - 100), 0, randf_range(40, 360)))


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


func _spawn_cory(age_days: float, is_male: bool, at: Vector3) -> Cory:
	var c := Cory.new()
	c.id = next_id
	next_id += 1
	c.view = view
	c.tank = self
	c.bounds_min = Vector3(free_min.x, 8.0, free_min.z)
	c.bounds_max = free_max
	c.init(age_days, is_male)
	c.pos = at.clamp(c.bounds_min, c.bounds_max)
	c.yaw = randf() * TAU
	add_child(c)
	c.setup(cory_tex, shadow_tex)
	corys.append(c)
	return c


func _add_vallis(x: float, d: float, n_leaves: int, len_cm: float) -> Vallis:
	var v := Vallis.new()
	v.view = view
	v.tank = self
	v.base_x = clampf(x, 60.0, view.size.x - 60.0)
	v.depth = clampf(d, 20.0, 380.0)
	add_child(v)
	v.setup(n_leaves, len_cm)
	vallis.append(v)
	return v


## Coussin de mousse : sur la roche si elle est libre, sinon sur le sable.
func _add_moss(size_cm: float) -> void:
	var on_rock := true
	for m in mosses:
		if m.y > 0.0:
			on_rock = false
	var m := {"x": rock_x + randf_range(-25, 25), "y": 38.0, "d": 76.0, "cm": size_cm, "v": randi() % 2} if on_rock \
		else {"x": randf_range(150, view.size.x - 150), "y": 0.0, "d": randf_range(40, 220), "cm": size_cm, "v": randi() % 2}
	mosses.append(m)
	_moss_node(m)


func _moss_node(m: Dictionary) -> void:
	var sp := Sprite2D.new()
	var tex: Texture2D = moss_tex[m.v]
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/pixel_sharp.gdshader")
	mt.set_shader_parameter("tex_size", Vector2(tex.get_width(), tex.get_height()))
	mt.set_shader_parameter("fog", view.fog(m.d))
	sp.material = mt
	sp.modulate = Color(1.15, 1.2, 1.1)              # un peu plus clair que le sprite brut
	sp.z_index = view.order(m.d) + 1
	add_child(sp)
	moss_nodes.append(sp)
	_place_moss(moss_nodes.size() - 1)


func _place_moss(i: int) -> void:
	var m: Dictionary = mosses[i]
	var sp := moss_nodes[i]
	var k: float = m.cm * StemPlant.PX_PER_CM / 64.0 * view.scale(m.d)   # le sprite fait 64 px de large
	sp.scale = Vector2(k, k)
	sp.position = view.project(Vector3(m.x, m.y, m.d)) - Vector2(0, 26.0 * k)


func moss_total() -> float:
	var t := 0.0
	for m in mosses:
		t += m.cm
	return t


## Part des alevins et bébés crevettes qui échappent aux adultes grâce aux cachettes.
func cover() -> float:
	var stems := 0
	for pl in plants:
		stems += pl.live_stems()
	var leaves := 0
	for v in vallis:
		leaves += v.leaves.size()
	return clampf(stems / 80.0 + leaves / 150.0 + moss_total() / 40.0, 0.0, 0.85)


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
	sm.set_shader_parameter("far_x", DepthView.FAR_X)
	sm.set_shader_parameter("far_scale", DepthView.FAR_SCALE)
	sm.set_shader_parameter("front_pad", view.front_pad)
	sm.set_shader_parameter("far_fog", 0.6)
	sand.material = sm
	sand.position = Vector2(0, view.size.y - SAND_H)
	sand.size = Vector2(w, SAND_H)
	sand.z_index = -9
	sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sand)

	var leaves: Array[Texture2D] = [load("res://art/rotala/leaf_0.png"), load("res://art/rotala/leaf_3.png"), load("res://art/rotala/leaf_10.png")]
	for p in [[0.10, 330.0, 7], [0.58, 300.0, 8], [0.86, 230.0, 7], [0.30, 110.0, 6]]:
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
	ui = Control.new()
	ui.size = view.size
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = UiTheme.make()
	layer.add_child(ui)
	var H := view.size.y
	# en haut : heure, vitesse, argent, menu
	var bar := HBoxContainer.new()
	bar.position = Vector2(12, 8)
	bar.add_theme_constant_override("separation", 8)
	ui.add_child(bar)
	var tp := PanelContainer.new()
	bar.add_child(tp)
	hud_time = Label.new()
	hud_time.custom_minimum_size = Vector2(110, 0)
	hud_time.add_theme_font_size_override("font_size", 15)
	hud_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tp.add_child(hud_time)
	speed_btn = _ibtn(bar, "vitesse", "", _next_speed, 86, true)
	var mp := PanelContainer.new()
	bar.add_child(mp)
	var mh := HBoxContainer.new()
	mp.add_child(mh)
	var coin := TextureRect.new()
	coin.texture = _icon("piece")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(32, 32)
	mh.add_child(coin)
	money_lbl = Label.new()
	money_lbl.custom_minimum_size = Vector2(90, 0)
	money_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_lbl.add_theme_font_size_override("font_size", 18)
	mh.add_child(money_lbl)
	_ibtn(bar, "menu", "Menu", _toggle_menu, 100, true)
	menu_row = HBoxContainer.new()
	menu_row.position = Vector2(470, 8)
	menu_row.add_theme_constant_override("separation", 8)
	menu_row.visible = false
	ui.add_child(menu_row)
	new_btn = _btn(menu_row, "Nouveau bac", _new_game)
	_btn(menu_row, "Banc d'essai", _bench)
	for b in menu_row.get_children():
		b.custom_minimum_size = Vector2(0, 44)

	# en bas, une seule barre : les 4 onglets, puis les actions de l'onglet choisi
	var bottom := HBoxContainer.new()
	bottom.position = Vector2(12, H - 112)
	bottom_bar = bottom
	bottom.add_theme_constant_override("separation", 8)
	ui.add_child(bottom)
	tools_btn = _ibtn(bottom, "outils", "Outils", _toggle_tools, 80)
	tools_btn.toggle_mode = true
	tools_box = HBoxContainer.new()
	tools_box.add_theme_constant_override("separation", 8)
	tools_box.visible = false
	bottom.add_child(tools_box)
	pop_btn = _ibtn(tools_box, "aide", "Infos", _toggle_pop, 72)
	pop_btn.toggle_mode = true
	for t in [["Soins", "soins"], ["Plantes", "plantes"], ["Boutique", "boutique"], ["Tests", "tests"]]:
		var tb := _ibtn(tools_box, t[1], t[0], _set_tab.bind(t[0]), 80)
		tb.toggle_mode = true
		tab_btns[t[0]] = tb
	tools_box.add_child(VSeparator.new())
	bottom = tools_box
	var soins := _row(bottom, "Soins")
	feed_btn = _ibtn(soins, "nourrir", "Nourrir", feed)
	_badge(feed_btn, "repas")
	_ibtn(soins, "eau", "Eau 25 %", _change_water)
	_ibtn(soins, "vitre", "Vitre", _clean_glass)
	_ibtn(soins, "filament", "Filaments", _remove_hair)
	var pl := _row(bottom, "Plantes")
	prune_btn = _ibtn(pl, "taille", "Taille", _toggle_prune)
	prune_btn.toggle_mode = true
	fert_btn = _ibtn(pl, "engrais", "Engrais", _fertilize)
	_badge(fert_btn, "engrais")
	co2_btn = _ibtn(pl, "co2", "CO2", _toggle_co2)
	co2_btn.toggle_mode = true
	lamp_btn = _ibtn(pl, "lumiere", "", _next_lamp)
	_ibtn(pl, "jeter", "Boutures", func(): cuttings.clear())
	var te := _row(bottom, "Tests")
	strip_btn = _ibtn(te, "bandelette", "Bandelette", _test_strip, 92)
	_badge(strip_btn, "bandelettes")
	for what in ["NH3", "NO2", "NO3", "pH", "PO4"]:
		drop_btns.append(_ibtn(te, "pipette", what, _test_drop.bind(what), 72))
	_badge(drop_btns[0], "gouttes")
	_row(bottom, "Boutique")
	_build_shop(ui)

	hud_msg = _label(ui, Vector2(14, 64))
	pop_panel = PanelContainer.new()
	pop_panel.position = Vector2(14, 96)
	pop_panel.visible = false
	ui.add_child(pop_panel)
	hud_pop = Label.new()
	pop_panel.add_child(hud_pop)
	test_panel = PanelContainer.new()
	test_panel.position = Vector2(view.size.x - 500, 64)
	test_panel.custom_minimum_size = Vector2(486, 0)
	ui.add_child(test_panel)
	hud_test = Label.new()
	hud_test.autowrap_mode = TextServer.AUTOWRAP_WORD
	test_panel.add_child(hud_test)

	# fiche du poisson ou de la crevette
	info_panel = PanelContainer.new()
	info_panel.position = Vector2(14, 96)
	ui.add_child(info_panel)
	var iv := VBoxContainer.new()
	info_panel.add_child(iv)
	hud_info = Label.new()
	iv.add_child(hud_info)
	card_bar = HBoxContainer.new()
	card_bar.add_theme_constant_override("separation", 8)
	iv.add_child(card_bar)
	genes_btn = _ibtn(card_bar, "adn", "Gènes", _toggle_genes)
	genes_btn.toggle_mode = true
	box_btn = _ibtn(card_bar, "pondoir", "Pondoir", _toggle_box)
	sell_btn = _ibtn(card_bar, "piece", "", _sell_selected, 96)
	_ibtn(card_bar, "epuisette", "Retirer", _remove_selected)

	away_panel = PanelContainer.new()
	away_panel.position = Vector2(view.size.x * 0.5 - 300, 160)
	away_panel.custom_minimum_size = Vector2(600, 0)
	away_panel.visible = false
	ui.add_child(away_panel)
	var av := VBoxContainer.new()
	away_panel.add_child(av)
	away_lbl = Label.new()
	away_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	av.add_child(away_lbl)
	_btn(av, "OK", func(): away_panel.visible = false)
	tab = ""
	shop_panel.visible = false
	_sync_tabs()


func _icon(n: String) -> Texture2D:
	return load("res://art/ui/%s.png" % n)


## Bouton à icône PixelLab (64 px) avec un petit texte dessous.
func _ibtn(parent: Node, icon: String, text: String, cb: Callable, w := 84, side := false) -> Button:
	var b := Button.new()
	b.icon = _icon(icon)
	b.text = text
	if side:                                 # barre du haut : petite, icône réduite à gauche
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.expand_icon = true
		b.custom_minimum_size = Vector2(w, 44)
		b.add_theme_font_size_override("font_size", 15)
		parent.add_child(b)
		b.pressed.connect(cb)
		return b
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.custom_minimum_size = Vector2(w, 96)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Pastille orange du stock restant, en haut à droite du bouton.
func _badge(b: Button, k: String) -> void:
	var l := Label.new()
	l.add_theme_stylebox_override("normal", UiTheme.pill(Color(0.90, 0.47, 0.22)))
	l.add_theme_font_size_override("font_size", 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(b.custom_minimum_size.x - 30, -8)
	b.add_child(l)
	badges[k] = l


## Le bouton Outils déploie (ou replie) les onglets, leurs actions et le bouton d'infos.
func _toggle_tools() -> void:
	tools_box.visible = not tools_box.visible
	tools_btn.set_pressed_no_signal(tools_box.visible)
	if not tools_box.visible:
		pop_panel.visible = false
		pop_btn.set_pressed_no_signal(false)
		_set_tab("Soins")
		shop_panel.visible = false
		tab = ""
	_sync_tabs()


func _toggle_pop() -> void:
	pop_panel.visible = not pop_panel.visible


func _sync_tabs() -> void:
	for k in tab_rows:
		tab_rows[k].visible = k == tab
	for k in tab_btns:
		tab_btns[k].set_pressed_no_signal(k == tab)
	test_panel.visible = tab == "Tests" and tools_box.visible


func _toggle_menu() -> void:
	menu_row.visible = not menu_row.visible
	new_btn.text = "Nouveau bac"


func _bench() -> void:
	save_now()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _row(parent: Node, t: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	tab_rows[t] = r
	return r


func _set_tab(t: String) -> void:
	if t == tab and t == "Boutique" and shop_panel and shop_panel.visible:
		t = "Soins"                      # toucher encore l'onglet referme la boutique
	tab = t
	if shop_panel:
		shop_panel.visible = t == "Boutique"
	if test_panel:
		_sync_tabs()


func _build_shop(parent: Control) -> void:
	shop_panel = PanelContainer.new()
	shop_panel.position = Vector2(view.size.x * 0.5 - 450, 62)
	parent.add_child(shop_panel)
	var v := VBoxContainer.new()
	shop_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var t := Label.new()
	t.text = "Boutique"
	t.add_theme_font_size_override("font_size", 22)
	head.add_child(t)
	for c in Economy.CATEGORIES:                  # catégories
		var cb := _btn(head, c, _shop_show.bind(c))
		cb.toggle_mode = true
		cb.custom_minimum_size = Vector2(0, 44)
		shop_cat_btns[c] = cb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_btn(head, "Fermer", _set_tab.bind("Soins")).custom_minimum_size = Vector2(100, 44)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	shop_grid = GridContainer.new()
	shop_grid.columns = 3
	shop_grid.add_theme_constant_override("h_separation", 8)
	shop_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(shop_grid)
	var dp := PanelContainer.new()                # fiche de l'article choisi
	dp.custom_minimum_size = Vector2(360, 430)
	body.add_child(dp)
	shop_detail = VBoxContainer.new()
	dp.add_child(shop_detail)
	_shop_show("Poissons")


## Affiche les cartes d'une catégorie.
func _shop_show(cat: String) -> void:
	for k in shop_cat_btns:
		shop_cat_btns[k].set_pressed_no_signal(k == cat)
	for c in shop_grid.get_children():
		c.queue_free()
	cards.clear()
	previews.clear()
	var first: Array = []
	if cat == "Poissons":
		for st in Economy.STRAINS:
			var endler: bool = st.size() > 5
			var e := [st[0] if endler else "Guppy " + st[0], st[1], _buy_strain.bind(st), "", st[4] if endler else Economy.GUPPY_DESC + "\n\n" + st[4], _strain_preview.bind(st)]
			_card(shop_grid, e, _strain_preview(st))
			if first.is_empty():
				first = e
	for it in Economy.ITEMS:
		if it[5] != cat:
			continue
		var e := [it[1].replace("\n", " "), it[2], _buy.bind(it), it[0] if it[3] == "gear" else "", it[6], _item_preview.bind(it)]
		_card(shop_grid, e, _item_preview(it))
		if first.is_empty():
			first = e
	_shop_select(first)


func _item_preview(it: Array) -> Control:
	var tex: Texture2D
	match it[0]:
		"crevettes": tex = shrimp_tex[0]
		"corydoras": tex = cory_tex[0]
		"vallisneria": tex = _icon("plantes")
		"mousse": tex = moss_tex[0]
		"planorbes": tex = snail_tex[0]
		"repas": tex = _icon("nourrir")
		"gouttes": tex = _icon("pipette")
		"bandelettes": tex = _icon("bandelette")
		"lampe_forte": tex = _icon("lumiere")
		_: tex = _icon(it[0])
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return r


## Fiche de droite : grand aperçu, nom, conseil d'élevage, prix, bouton Acheter.
func _shop_select(e: Array) -> void:
	shop_sel = e
	for c in shop_detail.get_children():
		c.queue_free()
	if e.is_empty():
		return
	var pv: Control = e[5].call()
	if pv is TextureRect:
		pv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pv.custom_minimum_size = Vector2(340, 128)
		shop_detail.add_child(pv)
	else:                                    # couple de guppys, agrandi
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(340, 150)
		shop_detail.add_child(holder)
		holder.add_child(pv)
		pv.scale = Vector2(1.6, 1.6)
		pv.position = Vector2(50, 10)
	var n := Label.new()
	n.text = e[0]
	n.add_theme_font_size_override("font_size", 19)
	shop_detail.add_child(n)
	var d := Label.new()
	d.text = e[4]
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size = Vector2(340, 0)
	d.add_theme_font_size_override("font_size", 14)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_detail.add_child(d)
	shop_buy_btn = _btn(shop_detail, "Acheter " + Economy.euros(e[1]), func(): e[2].call())
	shop_buy_btn.custom_minimum_size = Vector2(340, 52)


## Carte : aperçu, nom, prix en pastille. Toucher la carte ouvre sa fiche à droite.
func _card(parent: Node, e: Array, preview: Control) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(158, 150)
	b.pressed.connect(_shop_select.bind(e))
	parent.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	preview.custom_minimum_size = Vector2(146, 76)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preview)
	var n := Label.new()
	n.text = e[0]
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD
	n.custom_minimum_size = Vector2(146, 0)
	n.add_theme_font_size_override("font_size", 13)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	v.add_child(c)
	var pr := Label.new()
	pr.text = Economy.euros(e[1])
	pr.add_theme_stylebox_override("normal", UiTheme.pill(Color(0.92, 0.68, 0.26)))
	pr.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04))
	pr.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	pr.add_theme_font_size_override("font_size", 13)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pr)
	cards.append([b, e[1], e[3]])


## Aperçu d'un couple : le mâle et la femelle dessinés avec le shader de couleurs de leurs gènes.
func _strain_preview(st: Array) -> Control:
	var box := Control.new()
	var genomes := _strain_genomes(st)
	var k: float = lerpf(1.0, 0.75, genomes[0].wingei)      # l'Endler est plus petit
	for i in 2:
		var f := Guppy.new()
		f.tank = self
		f.view = view
		f.init_genome(genomes[i], 150.0)
		f.setup_look(shadow_tex)
		var r := TextureRect.new()
		r.texture = f.frames[f.frame_by_sector[0]]
		r.material = f.mat
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(92, 92) * k
		r.position = Vector2(-4, -14) if i == 0 else Vector2(54, 10)
		box.add_child(r)
		f.mat.set_shader_parameter("amplitude", 1.6)
		f.mat.set_shader_parameter("recolor", 1.0 if i == 0 else 0.0)
		previews.append(f.mat)
		f.free()
	return box


func _label(layer: Node, at: Vector2) -> Label:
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
	if not _use("engrais", "Plus d'engrais : achète un flacon à la boutique."):
		return
	water.fertilize()
	message("Engrais ajouté : nitrates, phosphates, potassium, fer.")


func _toggle_co2() -> void:
	if not owned.co2:
		message("Il faut d'abord acheter le kit CO2 à la boutique.")
		return
	water.co2_on = not water.co2_on


func _next_lamp() -> void:
	lamp_i = (lamp_i + 1) % (LAMPS.size() if owned.lampe_forte else LAMPS.size() - 1)


## Prend une unité d'un stock ; message si vide.
func _use(k: String, empty: String) -> bool:
	if stock[k] <= 0:
		if empty != "":
			message(empty)
		return false
	stock[k] -= 1
	return true


func _buy(it: Array) -> void:
	if it[3] == "gear" and owned[it[0]]:
		return
	if money < it[2]:
		message("Pas assez d'argent : il manque %s." % Economy.euros(it[2] - money))
		return
	money -= it[2]
	match it[3]:
		"stock":
			stock[it[0]] += it[4]
			message("Acheté : %s." % it[1].replace("\n", " "))
		"gear":
			owned[it[0]] = true
			message("Acheté : %s." % it[1].replace("\n", " "))
		"animal":
			match it[0]:
				"crevettes": _add_shrimp()
				"corydoras":
					for i in 6:
						_spawn_cory(randf_range(260.0, 400.0), i < 3, Vector3(randf_range(200, view.size.x - 200), 20, randf_range(60, 300)))
					message("6 Corydoras ajoutés : ils fouillent le sable. Un grand changement d'eau peut lancer la ponte.")
				"vallisneria":
					for i in 3:
						_add_vallis(randf_range(150, view.size.x - 150), randf_range(260, 370), 4, 8.0)
					message("3 pieds de Vallisneria plantés au fond : ils s'étendront par stolons.")
				"mousse":
					_add_moss(3.0)
					message("Mousse de Java posée : elle cachera les petits en grossissant.")
				"planorbes": _add_snails()
				"bouture":
					var nodes := []
					for i in 8:
						nodes.append({"len": StemPlant.BASE_INTERNODE, "age": 10.0, "hp": 1.0, "leaf": true, "v": randi() % 3, "red": 0.0, "pale": 0.0})
					cuttings.append([nodes, randf_range(300, view.size.x - 300), 40.0])
					message("Bouture achetée : elle flotte en surface. Touche le sable pour la planter.")


func _buy_strain(st: Array) -> void:
	if money < st[1]:
		message("Pas assez d'argent : il manque %s." % Economy.euros(st[1] - money))
		return
	money -= st[1]
	var w := view.size.x
	var m: Array = st[2]
	var fe: Array = st[3]
	var gs := _strain_genomes(st)
	var a := _spawn(gs[0], randf_range(120.0, 160.0), Vector3(randf_range(200, w - 200), 400, 150))
	var b := _spawn(gs[1], randf_range(120.0, 160.0), Vector3(randf_range(200, w - 200), 400, 150))
	a.health = 1.0
	b.health = 1.0
	message("Couple %s ajouté (n°%d et n°%d)." % [st[0], a.id, b.id])


## Mâle et femelle d'une souche de la boutique (part Endler en 6e case pour les Endler).
func _strain_genomes(st: Array) -> Array:
	var m: Array = st[2]
	var fe: Array = st[3]
	var gs := [Genome.founder(true, m[0], m[1], [], m[2]), Genome.founder(false, fe[0], [], [], fe[1])]
	for g in gs:
		g.wingei = st[5] if st.size() > 5 else 0.0
	return gs


func _test_strip() -> void:
	if not _use("bandelettes", "Plus de bandelettes : achète une boîte à la boutique."):
		return
	tests["Bandelette"] = Economy.strip_text(water) + "  (jour %d)" % int(clock / 86400.0)


func _test_drop(what: String) -> void:
	if not _use("gouttes", "Plus de tests en gouttes : achète un coffret à la boutique."):
		return
	tests[what] = Economy.drop_text(water, what) + "  (jour %d)" % int(clock / 86400.0)


func _sell_selected() -> void:
	if selected:
		var p := Economy.guppy_price(selected, fishes)
		if p <= 0.0:
			return
		money += p
		message("Poisson n°%d vendu %s." % [selected.id, Economy.euros(p)])
		fishes.erase(selected)
		selected.queue_free()
		selected = null
	elif sel_critter:
		var p := Economy.critter_price(sel_critter)
		if p <= 0.0:
			return
		money += p
		message("Vendu %s." % Economy.euros(p))
		_drop_sel()


func _drop_sel() -> void:
	if sel_critter is Cory:
		corys.erase(sel_critter)
	else:
		critters.erase(sel_critter)
	sel_critter.queue_free()
	sel_critter = null


func _new_game() -> void:
	if new_btn.text == "Nouveau bac":
		new_btn.text = "Tout effacer ? Touche encore"
		return
	SaveGame.erase()
	use_save = false                      # pas de sauvegarde de l'ancien bac à la sortie
	get_tree().reload_current_scene()


func _change_water() -> void:
	water.change_water(0.25)
	algae.change_water(0.25)
	last_big_change = clock / 86400.0            # déclenche la ponte des Corydoras (Fishkeeper)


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


func _toggle_genes() -> void:
	show_genes = not show_genes


func message(t: String) -> void:
	hud_msg.text = t
	msg_t = 6.0


## Mettre la femelle sélectionnée au pondoir, ou en sortir tout ce qui s'y trouve.
func _toggle_box() -> void:
	if selected == null or not owned.pondoir:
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
	if sel_critter:
		_drop_sel()
		return
	if selected == null:
		return
	fishes.erase(selected)
	selected.queue_free()
	message("Poisson n°%d retiré du bac." % selected.id)
	selected = null


## Nourriture proportionnelle à la population (≈ 3 % du poids par jour).
func feed() -> void:
	if not _use("repas", "Plus de nourriture : achète une boîte à la boutique."):
		return
	var mass := 0.0
	var boxed := false
	for g in fishes:
		if not g.dead:
			mass += g.mass
			boxed = boxed or g.in_box
	var n := clampi(int(ceil(mass * 1000.0 * 0.03 / Guppy.FLAKE_MG)), 4, 60)
	for i in 3:
		vfx("nourriture", Vector3(view.size.x * (0.25 + 0.2 * i), 560.0, 190.0))
	for i in n:
		flakes.append([Vector3(randf_range(view.size.x * 0.2, view.size.x * 0.7), 560.0, randf_range(80, 300)), 0.0])
	if boxed:
		for i in 3:
			flakes.append([Vector3(randf_range(box_min.x, box_max.x), box_max.y, (box_min.z + box_max.z) * 0.5), 0.0])
	# pastilles qui coulent vite pour les Corydoras (3e case : les guppys les laissent)
	var cm := 0.0
	for c in corys:
		if not c.dead:
			cm += c.mass
	for i in int(ceil(cm * 1000.0 * 0.02 / Guppy.FLAKE_MG)):
		flakes.append([Vector3(randf_range(view.size.x * 0.15, view.size.x * 0.85), 60.0, randf_range(40, 330)), 0.0, true])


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
		for c in corys:
			var d := c.position.distance_to(event.position)
			if d < best:
				best = d
				sel_critter = c
				selected = null
		if selected == null and sel_critter == null and not prune_mode and event.position.y < view.back_y():
			tap_glass(event.position)


## Taille d'une tige, ou replantation d'une bouture sur le sable. Renvoie vrai si le toucher est pris.
func _touch_plants(at: Vector2) -> bool:
	var sand_top := view.back_y()
	if at.y >= sand_top and not cuttings.is_empty():
		var d := view.depth_at(at.y)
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
	for v in vallis:
		if at.distance_to(v.base_screen()) < 30.0:
			vallis.erase(v)
			v.queue_free()
			message("Pied de Vallisneria arraché.")
			return true
	for i in mosses.size():
		var mp := view.project(Vector3(mosses[i].x, mosses[i].y, mosses[i].d))
		if at.distance_to(mp - Vector2(0, 12)) < maxf(mosses[i].cm * 6.0, 26.0) and mosses[i].cm > 3.0:
			mosses[i].cm *= 0.6
			message("Mousse taillée.")
			return true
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


# --- Effets animés (étape 10) ----------------------------------------------------

## Joue un effet PixelLab au point 3D `p`. Au-delà de x60, seuls l'onde et la nourriture restent.
func vfx(n: String, p: Vector3) -> Vfx:
	if offline or get_tree().get_nodes_in_group("vfx").size() >= MAX_VFX:
		return null
	if SPEEDS[speed_i][1] > 60.0 and n != "onde" and n != "nourriture":
		return null
	var e := Vfx.new()
	e.add_to_group("vfx")
	e.setup(n, view.fog(p.z))
	e.position = view.project(p)
	e.scale = Vector2.ONE * view.scale(p.z) * VFX_SIZE.get(n, 1.5)
	e.z_index = view.order(p.z) + 1
	add_child(e)
	return e


func _update_co2_fx() -> void:
	var on := water.co2_on and not night
	if on and co2_fx == null:
		var p := Vector3(view.size.x * 0.05, 60.0, 320.0)      # diffuseur au fond, à gauche
		co2_fx = Vfx.new()
		co2_fx.setup("co2", view.fog(p.z))
		co2_fx.position = view.project(p)
		co2_fx.scale = Vector2.ONE * view.scale(p.z) * 1.5
		co2_fx.z_index = view.order(p.z) + 1
		add_child(co2_fx)
	elif not on and co2_fx != null:
		co2_fx.queue_free()
		co2_fx = null


# --- Services pour le cerveau des guppys -----------------------------------------

func _in_box(p: Vector3) -> bool:
	return p.x >= box_min.x - 2 and p.x <= box_max.x + 2 and p.z <= box_max.z + 2 and p.y >= box_min.y - 2


## Miette la plus proche. Un guppy (`me`) laisse une miette à un plus gros, sauf s'il en est
## nettement plus près (compétition selon la taille : Bassar et al.). Choix de jeu : 20 %.
func nearest_flake(p: Vector3, boxed: bool, me: Guppy = null):
	var best := [null, null, null]       # les 3 miettes les plus proches, triées à la main (sort_custom est lent)
	var bd := [900.0, 900.0, 900.0]      # la nourriture qui tombe se voit de loin
	for f in flakes:
		if f.size() > 2:
			continue
		var fp: Vector3 = f[0]
		var d := p.distance_to(fp)
		if d >= bd[2] or (owned.pondoir and _in_box(fp) != boxed) or (boxed and not owned.pondoir):
			continue
		var i := 2
		while i > 0 and d < bd[i - 1]:
			bd[i] = bd[i - 1]
			best[i] = best[i - 1]
			i -= 1
		bd[i] = d
		best[i] = fp
	for i in 3:                          # le plus gros d'abord, sur ces 3 miettes seulement
		if best[i] != null and (me == null or not _bigger_closer(me, best[i], bd[i])):
			return best[i]
	return null


func _bigger_closer(me: Guppy, at: Vector3, d: float) -> bool:
	for g in (feeders if not feeders.is_empty() else fishes):
		if not feeders.is_empty() and g.length <= me.length * 1.1:
			break                        # liste triée : les suivants sont plus petits
		if g != me and not g.dead and g.in_box == me.in_box and g.hunger > 0.25 and g.length > me.length * 1.1:
			if g.pos.distance_to(at) < d / 0.8:
				return true
	return false


## Deux poissons à portée de la même miette : le plus gros la prend.
func try_eat(g: Guppy) -> bool:
	for i in flakes.size():
		if flakes[i].size() < 3 and g.pos.distance_to(flakes[i][0]) < 24.0:
			for o in (feeders if not feeders.is_empty() else fishes):
				if o != g and not o.dead and o.hunger > 0.25 and o.length > g.length and o.pos.distance_to(flakes[i][0]) < 24.0:
					return false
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


## Les 6 congénères les plus proches à moins de SEE (Couzin ; Herbert-Read). Un Endler compte comme un guppy.
func neighbours(me: Guppy) -> Array:
	var near: Array = []
	for g in (_near(me.pos, 2) if not grid.is_empty() else fishes):
		if g is Guppy and g != me and not g.dead and g.in_box == me.in_box and not g.is_fry():
			var d := me.pos.distance_to(g.pos)
			if d < SEE:
				near.append([d, g])
	var out: Array = []                  # les 6 plus proches, choisis à la main (sort_custom est lent)
	for k in mini(near.size(), 6):
		var bi := k
		for i in range(k + 1, near.size()):
			if near[i][0] < near[bi][0]:
				bi = i
		var tmp = near[k]
		near[k] = near[bi]
		near[bi] = tmp
		out.append(near[k][1])
	return out


func nearest_mate(me: Guppy) -> Guppy:
	var best: Guppy = null
	var bd := 1e9
	for g in fishes:
		if g != me and not g.dead and g.in_box == me.in_box and not g.is_fry():
			var d := me.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


func nearest_male(f: Guppy) -> Guppy:
	var best: Guppy = null
	var bd := 1e9
	for g in fishes:
		if g.male and g.mature and not g.dead and g.in_box == f.in_box:
			var d := f.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


func male_near(f: Guppy, r: float) -> bool:
	var m := nearest_male(f)
	return m != null and f.pos.distance_to(m.pos) < r


## Centre des voisins proches d'un poisson d'une autre espèce (Corydoras), ou position du plus proche s'il est isolé.
func flock_center(me: Fish, group: Array) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	var best := me.pos
	var bd := 1e9
	for o in group:
		if o == me or o.dead:
			continue
		var d: float = me.pos.distance_to(o.pos)
		if d < SEE:
			c += o.pos
			n += 1
		if d < bd:
			bd = d
			best = o.pos
	return c / n if n > 0 else best


## Pression des mâles sur les femelles : nulle à égalité, forte à 3 mâles pour 1 femelle (choix de jeu).
func harass_pressure(boxed: bool) -> float:
	return harass_ratio[1 if boxed else 0]


func _update_harass() -> void:
	for b in 2:
		var m := 0
		var f := 0
		for g in fishes:
			if g.mature and not g.dead and g.in_box == (b == 1):
				if g.male:
					m += 1
				else:
					f += 1
		harass_ratio[b] = clampf((float(m) / maxf(f, 1.0) - 1.0) / 2.0, 0.0, 1.0)


## Cachette la plus proche pour un alevin : [point, rayon]. Plantes en tiges, Vallisneria, mousse.
func refuge(p: Vector3) -> Array:
	var best := [Vector3(p.x, 8.0, p.z), 0.0]
	var bd := 1e9
	for pl in plants:
		if pl.live_stems() > 0:
			var q := Vector3(pl.base_x, clampf(p.y, 10.0, 140.0), pl.depth)
			if p.distance_to(q) < bd:
				bd = p.distance_to(q)
				best = [q, minf(25.0 + 3.0 * pl.live_stems(), 60.0)]   # touffe dense : cachette plus large
	for v in vallis:
		var q := Vector3(v.base_x, clampf(p.y, 10.0, 200.0), v.depth)
		if p.distance_to(q) < bd:
			bd = p.distance_to(q)
			best = [q, 22.0]
	for m in mosses:
		var q := Vector3(m.x, m.y + 8.0, m.d)
		if p.distance_to(q) < bd:
			bd = p.distance_to(q)
			best = [q, maxf(m.cm * 4.0, 15.0)]
	return best


## Coin où traîne un alevin : une touffe, un pied de Vallisneria ou un coussin de mousse (haut de la cachette en y).
func fry_spot() -> Vector3:
	var spots: Array[Vector3] = []
	for pl in plants:
		if pl.live_stems() > 0:
			spots.append(Vector3(pl.base_x, 140.0, pl.depth))
	for v in vallis:
		spots.append(Vector3(v.base_x, 200.0, v.depth))
	for m in mosses:
		spots.append(Vector3(m.x, m.y + 20.0, m.d))
	return spots.pick_random() if not spots.is_empty() else Vector3.ZERO


func hidden(f: Guppy) -> bool:
	var r := refuge(f.pos)
	return r[1] > 0.0 and f.pos.distance_to(r[0]) < r[1]


func fry_caught(_hunter: Guppy, f: Guppy) -> void:
	hunts_won += 1
	eaten_fry += 1
	fishes.erase(f)
	if f == selected:
		selected = null
	f.queue_free()


## Toucher l'eau : fuite éclair des animaux proches ; l'effet s'use si on recommence (accoutumance,
## retour complet après 5 min : docs/RECHERCHE_COMPORTEMENT.md).
func tap_glass(at: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	tap_k = tap_k * 0.5 if now - tap_last < 300.0 else 1.0
	tap_last = now
	var from := view.unproject(at, 60.0)
	vfx("onde", view.unproject(at, 10.0))
	var all: Array = []
	all.append_array(fishes)
	all.append_array(corys)
	for a in all:
		if not a.dead and a.position.distance_to(at) < 250.0:
			a.startle(Vector3(from.x, from.y, a.pos.z - 80.0), tap_k)
	for c in critters:
		if c.position.distance_to(at) < 250.0:
			c.startle(Vector3(from.x, 0.0, c.pos.z - 80.0), tap_k)


## La femelle accepte-t-elle ? Elle préfère un mâle orange à grande queue, un mâle nouveau,
## et elle est bien plus réceptive vierge (Houde ; Rowe ; Evans & Magurran). Coefficients : choix de jeu.
func try_mate(m: Guppy, f: Guppy, display: bool) -> void:
	if not m.mature or not f.mature or f.dead or m.dead or m.in_box != f.in_box:
		return
	var day := clock / 86400.0
	var amount := 1.0 - 0.15 * m.genome.inbreeding()      # moins de sperme chez le consanguin
	if not display:
		f.harass = minf(f.harass + 0.3, 1.0)     # la tentative en douce gêne plus (Yang et al.)
		if randf() < 0.3:
			f.receive(m, amount * 0.3, day)
		return
	f.harass = minf(f.harass + 0.15, 1.0)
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
	away.born += born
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


## Fouilleurs (Corydoras) : paillettes tombées et restes, pas les algues.
func scavenge(need: float) -> float:
	var got := 0.0
	for i in range(flakes.size() - 1, -1, -1):
		if got >= need:
			break
		if flakes[i][0].y <= 8.0:
			flakes.remove_at(i)
			got += Guppy.FLAKE_MG
			water.eat(Guppy.FLAKE_MG)
	var w := minf(water.waste * 0.5, maxf(need - got, 0.0))
	water.waste -= w
	return got + w


func cory_count() -> int:
	var n := 0
	for c in corys:
		if not c.dead and not c.is_fry():
			n += 1
	return n




## Ponte possible : grand changement d'eau depuis moins de 2 jours, un mâle adulte, un groupe.
func cory_spawn_ready(f: Cory) -> bool:
	if clock / 86400.0 - last_big_change > 2.0 or cory_count() < 3:
		return false
	for c in corys:
		if c.male and c.mature and not c.dead:
			return true
	return false


## Position en T, puis œufs collés en petits paquets sur la vitre avant.
func cory_spawn(f: Cory, n: int) -> void:
	var packs := randi_range(4, 7)
	var hatch := lerpf(7.0, 3.0, clampf((water.temp - 20.0) / 8.0, 0.0, 1.0))   # Wikipedia, FishBase
	for i in packs:
		cory_eggs.append({"x": clampf(f.pos.x + randf_range(-220, 220), 60.0, view.size.x - 60.0),
			"y": randf_range(15.0, 160.0), "n": maxi(n / packs, 1), "t": hatch, "len": hatch})
	message("Les Corydoras ont pondu : environ %d œufs collés sur la vitre." % n)


func on_cory_death(c: Cory) -> void:
	away.deaths[c.cause] = away.deaths.get(c.cause, 0) + 1
	message("Le Corydoras n°%d est mort (%s)." % [c.id, c.cause])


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
	away.deaths[f.cause] = away.deaths.get(f.cause, 0) + 1
	message("Le poisson n°%d est mort (%s)." % [f.id, f.cause])


## Une heure de jeu : les adultes libres mangent des alevins, les corps disparaissent.
func _hourly() -> void:
	var hr := int(clock / 3600.0) % 24
	if owned.distributeur and hr == 12:
		_auto_feed()
	if offline:
		_offline_mating()
	if hr == 9 and water.kh < 3.0 and (not vallis.is_empty() or not critters.is_empty()):
		message("Eau qui s'adoucit (KH %.1f) : la Vallisneria ralentit et le pH devient instable. Un changement d'eau le remonte." % water.kh)
	var hunters: Array[Guppy] = []
	var hun := 0.0
	for g in fishes:
		if not g.dead and not g.in_box and g.length >= 2.5:
			hunters.append(g)
			hun += g.hunger
	# tentatives : plus nombreuses chez des adultes affamés (Barki et al.)
	var p := hunters.size() * CANNIBAL * (1.0 + (hun / hunters.size() if hunters.size() > 0 else 0.0))
	var live_hunt: bool = not offline and SPEEDS[speed_i][1] <= 60.0
	var c_fry := cover()
	var keep: Array[Guppy] = []
	for g in fishes:
		var gone := false
		if not g.dead and not g.in_box and g.is_fry() and g.chaser == null and randf() < p:
			if live_hunt:
				var h := _hunter_for(g, hunters)
				if h:
					hunts += 1
					h.hunt(g)                 # chasse jouée : l'alevin peut se cacher
			elif randf() > c_fry:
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
	var ps := hunters.size() * SHRIMP_PREY * (1.0 - cover())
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
	# œufs de Corydoras : les adultes en mangent une partie (PlanetCatfish), éclosion selon la température
	var adults := cory_count()
	var ek: Array = []
	for e in cory_eggs:
		var lost := 0
		for j in e.n:
			if randf() < 0.0015 * adults:
				lost += 1
		e.n -= lost
		eaten_eggs += lost
		e.t -= 1.0 / 24.0
		if e.n <= 0:
			continue
		if e.t > 0.0:
			ek.append(e)
			continue
		vfx("eclosion", Vector3(e.x, e.y, 4.0))
		for j in mini(e.n, maxi(MAX_CORY - corys.size(), 0)):
			_spawn_cory(0.0, randf() < 0.5, Vector3(e.x + randf_range(-20, 20), 10, randf_range(20, 80)))
	cory_eggs = ek
	if cory_eggs.is_empty():
		egg_dots.clear()
	var kco: Array[Cory] = []
	for c in corys:
		var gone := false
		if not c.dead and c.is_fry() and randf() < p * 0.5 * (1.0 - c_fry):
			gone = true                           # les petits Corydoras restent au fond, moins exposés
			eaten_fry += 1
		if c.dead and c.pos.y <= 7.0 and randf() < 1.0 / 24.0:
			gone = true
		if gone:
			if c == sel_critter:
				sel_critter = null
			c.queue_free()
		else:
			kco.append(c)
	corys = kco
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

func _hunter_for(f: Guppy, hunters: Array[Guppy]) -> Guppy:
	var best: Guppy = null
	var bd := 1e9
	for h in hunters:
		if h.prey == null and not h.dead and h.court_t <= 0.0:
			var d := h.pos.distance_to(f.pos)
			if d < bd:
				bd = d
				best = h
	return best


## Jeu fermé, les poissons ne nagent pas : on tire au sort des rencontres mâle-femelle,
## puis le choix de la femelle (`try_mate`) décide comme en jeu.
func _offline_mating() -> void:
	var males: Array[Guppy] = []
	for g in fishes:
		if g.male and g.mature and not g.dead:
			males.append(g)
	if males.is_empty():
		return
	for f in fishes:
		if not f.male and f.mature and not f.dead and randf() < 0.3:
			try_mate(males[randi() % males.size()], f, randf() < 0.6)


## Distributeur : un repas par jour à midi. Hors ligne, les poissons mangent directement.
func _auto_feed() -> void:
	if not offline:
		feed()
		return
	if not _use("repas", ""):
		return
	var eaten := 0.0
	for g in fishes:
		if not g.dead and g.hunger > 0.2:
			eaten += minf(g.mass * 1000.0 * 0.03, Guppy.FLAKE_MG * 3.0)
			g.hunger = 0.0
	for c in corys:
		if not c.dead and c.hunger > 0.2:
			eaten += c.mass * 1000.0 * 0.02
			c.hunger = 0.0
	water.eat(eaten)


func _process(delta: float) -> void:
	acc += delta * SPEEDS[speed_i][1]
	var steps := 0
	while acc >= STEP_SECONDS and steps < 40:
		acc -= STEP_SECONDS
		steps += 1
		_sim_step()
	if steps >= 40:
		acc = 0.0
	if use_save:
		save_t -= delta
		if save_t <= 0.0:
			save_t = 60.0
			save_now()
	_frame(delta)


## Un pas de 10 minutes de jeu : lumière, plantes, algues, chimie, animaux.
func _sim_step() -> void:
	clock += STEP_SECONDS
	var mass := 0.0
	for g in fishes:
		if not g.dead:
			mass += g.mass
	for c in critters:
		if not c.dead:
			mass += c.mass
	for c in corys:
		if not c.dead:
			mass += c.mass
	water.biomass = mass
	_update_harass()
	var hour_now := fmod(clock / 3600.0, 24.0)
	water.lights = hour_now >= LIGHT_ON and hour_now < LIGHT_OFF
	for pl in plants:
		pl.grow(STEP_SECONDS / 86400.0, water, LAMPS[lamp_i][1])
	var dt := STEP_SECONDS / 86400.0
	for v in vallis.duplicate():
		if v.grow(dt, water, LAMPS[lamp_i][1]) and vallis.size() < MAX_VALLIS:
			var a := randf() * TAU                   # stolon : un nouveau pied à quelques centimètres
			_add_vallis(v.base_x + cos(a) * randf_range(60, 130), v.depth + sin(a) * randf_range(30, 70), 1, 2.0)
	if water.lights:
		var par: float = LAMPS[lamp_i][1]
		for i in mosses.size():                      # mousse : 1 à 4 cm par mois selon la lumière (Superior Shrimp)
			mosses[i].cm = minf(mosses[i].cm + 0.15 * par / (par + 80.0) * dt * 24.0 / (LIGHT_OFF - LIGHT_ON), 10.0)
	var mt := moss_total()
	algae.biofilm = minf(algae.biofilm + mt * 0.6 * dt, Algae.BIOFILM_CAP + mt * 4.0)   # la mousse retient le biofilm
	var vigor := 0.0
	for pl in plants:
		vigor = maxf(vigor, clampf(pl.rate_avg / 0.6, 0.0, 1.0))
	for v in vallis:
		vigor = maxf(vigor, clampf(v.rate_avg / 1.5, 0.0, 1.0))
	algae.grow(STEP_SECONDS / 86400.0, water, LAMPS[lamp_i][1] if water.lights else 0.0, vigor)
	water.step(STEP_SECONDS / 86400.0)
	for g in fishes.duplicate():
		g.live(STEP_SECONDS / 3600.0, water)
	for c in critters.duplicate():
		c.live(STEP_SECONDS / 3600.0, water)
	for c in corys.duplicate():
		c.live(STEP_SECONDS / 3600.0, water)
	if int(clock) % 3600 == 0:
		_hourly()


func _frame(delta: float) -> void:
	var hour := fmod(clock / 3600.0, 24.0)
	night = hour < LIGHT_ON or hour >= LIGHT_OFF
	var dawn := clampf(minf(hour - (LIGHT_ON - 0.5), LIGHT_OFF - hour) / 0.5, 0.0, 1.0)
	light.color = Color(0.22, 0.27, 0.42).lerp(Color.WHITE, dawn)

	_build_grid()
	_separate(delta)
	_update_co2_fx()
	_update_flakes(delta)
	_update_bubbles(delta)
	_update_hud(hour, delta)
	var gd := algae.diatoms + algae.green
	glass_mat.set_shader_parameter("cover", algae.glass_cover())
	glass_mat.set_shader_parameter("brown", algae.diatoms / gd if gd > 0.0 else 0.5)
	hair_node.queue_redraw()
	for i in moss_nodes.size():
		if moss_nodes[i].get_meta("cm", -1.0) != mosses[i].cm:     # replacé seulement quand il grandit
			moss_nodes[i].set_meta("cm", mosses[i].cm)
			_place_moss(i)
	queue_redraw()


## Range les poissons vivants (guppys et Corydoras) par cases, et liste les guppys affamés.
func _build_grid() -> void:
	grid.clear()
	feeders.clear()
	for g in fishes:
		if not g.dead:
			_grid_add(g)
			if g.hunger > 0.25 and not flakes.is_empty():
				feeders.append(g)
	for c in corys:
		if not c.dead:
			_grid_add(c)
	feeders.sort_custom(func(a, b): return a.length > b.length)   # du plus gros au plus petit


func _grid_add(f: Fish) -> void:
	var k := Vector2i(floori(f.pos.x / GRID), floori(f.pos.z / GRID))
	if grid.has(k):
		grid[k].append(f)
	else:
		grid[k] = [f]


## Poissons des cases autour de p (r cases de chaque côté).
func _near(p: Vector3, r: int) -> Array:
	var out: Array = []
	var cx := floori(p.x / GRID)
	var cz := floori(p.z / GRID)
	for x in range(cx - r, cx + r + 1):
		for z in range(cz - r, cz + r + 1):
			var k := Vector2i(x, z)
			if grid.has(k):
				out.append_array(grid[k])
	return out


## Les poissons s'écartent un peu les uns des autres, et les poissons libres contournent le pondoir.
func _separate(delta: float) -> void:
	var live: Array[Fish] = []
	for g in fishes:
		if not g.dead:
			live.append(g)
	for c in corys:                          # les Corydoras s'écartent aussi (plus de poissons superposés)
		if not c.dead:
			live.append(c)
	for a in live:
		var a_box: bool = a is Guppy and a.in_box
		for bb in _near(a.pos, 1):
			var b: Fish = bb
			if b.get_instance_id() <= a.get_instance_id() or b.dead or a_box != (b is Guppy and b.in_box):
				continue
			var d := a.pos - b.pos
			var r := 18.0 * (a.body_scale + b.body_scale)
			var dist := d.length()
			if dist < r and dist > 0.01:
				var push := d / dist * minf(r - dist, 40.0 * delta)
				a.pos += push * 0.5
				b.pos -= push * 0.5
	for g in live:
		if not (g is Guppy and g.in_box):
			g.pos = g.pos.move_toward(keep_out(g.pos), 120.0 * delta)
	# crevettes et escargots : écartement sur le sol (largeur, profondeur)
	var cr: Array[Critter] = []
	for c in critters:
		if not c.dead and c.hop <= 0.0:
			cr.append(c)
	for i in cr.size():
		var a := cr[i]
		for j in range(i + 1, cr.size()):
			var b := cr[j]
			var d := Vector2(a.pos.x - b.pos.x, a.pos.z - b.pos.z)
			var r := (a.length + b.length) * StemPlant.PX_PER_CM * 0.35
			var dist := d.length()
			if dist < r and dist > 0.01 and absf(a.pos.y - b.pos.y) < r:
				var push := d / dist * minf(r - dist, 20.0 * delta) * 0.5
				a.pos += Vector3(push.x, 0, push.y)
				b.pos -= Vector3(push.x, 0, push.y)


## Point équivalent hors du pondoir (pour les poissons libres).
func keep_out(p: Vector3) -> Vector3:
	if not owned.pondoir:
		return p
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
	for bb in bubbles:
		if view.project(bb[0]).y <= 20.0:
			vfx("bulle_eclate", bb[0])
	bubbles = bubbles.filter(func(bb): return view.project(bb[0]).y > 20.0)


func _update_hud(hour: float, delta: float) -> void:
	var day := int(clock / 86400.0)
	hud_time.text = "Jour %d  %02d:%02d" % [day, int(hour), int(fmod(hour, 1.0) * 60.0)]
	speed_btn.text = str(SPEEDS[speed_i][0])
	money_lbl.text = Economy.euros(money)
	bottom_bar.position.y = view.size.y - bottom_bar.size.y - 6    # collée au bas de l'écran, quelle que soit sa hauteur
	for k in badges:
		badges[k].text = str(stock[k]) if stock[k] < 1000 else "∞"
	feed_btn.disabled = stock.repas <= 0
	fert_btn.disabled = stock.engrais <= 0
	strip_btn.disabled = stock.bandelettes <= 0
	for b in drop_btns:
		b.disabled = stock.gouttes <= 0
	if shop_panel.visible:
		for c in cards:
			if is_instance_valid(c[0]):
				c[0].modulate.a = 0.45 if (c[2] != "" and owned[c[2]]) or money < c[1] else 1.0
		if is_instance_valid(shop_buy_btn) and not shop_sel.is_empty():
			var have: bool = shop_sel[3] != "" and owned[shop_sel[3]]
			shop_buy_btn.disabled = have or money < shop_sel[1]
			shop_buy_btn.text = "Déjà acheté" if have else "Acheter " + Economy.euros(shop_sel[1])
		preview_t += delta
		for pm in previews:
			pm.set_shader_parameter("phase", -preview_t * 7.0)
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
	var cy := 0
	var cf := 0
	for c in corys:
		if not c.dead:
			if c.is_fry():
				cf += 1
			else:
				cy += 1
	var eggs := 0
	for e in cory_eggs:
		eggs += e.n
	var pop_extra := "\nCorydoras : %d adultes et jeunes, %d petits, %d œufs sur la vitre   Vallisneria : %d pieds   Mousse : %d cm" % [cy, cf, eggs, vallis.size(), int(moss_total())]
	hud_pop.text = "Guppys : %d mâles, %d femelles, %d jeunes, %d alevins   (alevins mangés : %d)\nCrevettes : %d mâles, %d femelles (%d grainées), %d jeunes   (mangées : %d)   Planorbes : %d (%d pontes)\n\nTouche un poisson, une crevette ou un escargot pour voir sa fiche." % [
		m, fe, young, fry, eaten_fry, sh[0], sh[1], sh[3], sh[2], eaten_shrimp, sn, clutches.size()]
	hud_pop.text = hud_pop.text.replace("\n\nTouche", pop_extra + "\n\nTouche")
	perf_ms = lerpf(perf_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.05)
	hud_pop.text += "\nPerformance : %d i/s, %.1f ms de calcul par image" % [Engine.get_frames_per_second(), perf_ms]
	msg_t -= delta
	if msg_t <= 0.0:
		hud_msg.text = ""
	info_panel.visible = selected != null or sel_critter != null

	genes_btn.visible = selected != null
	var price := 0.0
	if selected:
		price = Economy.guppy_price(selected, fishes)
	elif sel_critter:
		price = Economy.critter_price(sel_critter)
	sell_btn.visible = price > 0.0
	sell_btn.text = "Vendre " + Economy.euros(price)
	genes_btn.set_pressed_no_signal(show_genes)
	if selected:
		var t := selected.describe()
		if show_genes:
			t += "\nGènes : " + selected.genome.genotype_text()
		hud_info.text = t
		box_btn.text = "Sortir" if selected.in_box else "Pondoir"
		box_btn.visible = owned.pondoir and (selected.in_box or (not selected.male and selected.mature))
	elif sel_critter:
		box_btn.visible = false
		hud_info.text = sel_critter.describe()
	prune_btn.set_pressed_no_signal(prune_mode)
	co2_btn.set_pressed_no_signal(water.co2_on)
	co2_btn.text = "CO2" if owned.co2 else "CO2 (boutique)"
	lamp_btn.text = "Lampe " + str(LAMPS[lamp_i][0])
	if test_panel.visible:
		var stems := 0
		var rate := 0.0
		for pl in plants:
			stems += pl.live_stems()
			rate = maxf(rate, pl.rate_avg)
		var t := "Thermomètre : %.1f °C\nGouttes en stock : %d\n" % [water.temp, stock.gouttes]
		if tests.is_empty():
			t += "\nAucune mesure : une bandelette donne pH, KH, GH, nitrites, nitrates à peu près ;\nles gouttes mesurent un paramètre précisément (l'ammoniaque seulement en gouttes)."
		for k in tests:
			t += "\n" + tests[k]
		t += "\n\nCe qu'on voit : %d tiges, pointes qui poussent de %.1f cm/jour" % [stems, rate]
		hud_test.text = t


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
	for e in cory_eggs:                  # œufs de Corydoras collés sur la vitre avant
		var c0 := view.project(Vector3(e.x, e.y, 2.0))
		var key := Vector2(e.x, e.y)
		if not egg_dots.has(key):            # positions tirées une fois pour toutes
			var rng := RandomNumberGenerator.new()
			rng.seed = int(e.x * 13.0 + e.y)
			var dots := PackedVector2Array()
			for j in 40:
				dots.append(Vector2(rng.randf_range(-14, 14), rng.randf_range(-10, 10)))
			egg_dots[key] = dots
		var ripe: float = 1.0 - e.t / e.len                 # les œufs foncent avant d'éclore
		for j in mini(e.n, 40):
			var o: Vector2 = egg_dots[key][j]
			draw_circle(c0 + o, 2.2, Color(0.96, 0.92, 0.78).lerp(Color(0.45, 0.32, 0.2), ripe * 0.8))
	for cl in clutches:                  # pontes : petites masses gélatineuses
		var p := view.project(cl[0])
		draw_circle(p, 3.0 * view.scale(cl[0].z), Color(0.95, 0.85, 0.7, 0.55))
	# pondoir : boîte transparente suspendue contre la vitre avant
	if not owned.pondoir:
		return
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


# --- Sauvegarde et temps hors ligne (étape 7) -------------------------------------

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_now()


func save_now() -> void:
	if not use_save or not is_inside_tree():
		return
	var fish_data := []
	for f in fishes:
		var sp := []
		for s in f.sperm:
			sp.append([SaveGame.dump(s[0]), s[1], s[2]])
		fish_data.append({"f": SaveGame.dump(f), "genome": SaveGame.dump(f.genome), "sperm": sp})
	var crit := []
	for c in critters:
		crit.append(SaveGame.dump(c))
	var pl := []
	for p in plants:
		pl.append(SaveGame.dump(p))
	var co := []
	for c in corys:
		co.append(SaveGame.dump(c))
	var va := []
	for v in vallis:
		va.append(SaveGame.dump(v))
	SaveGame.write({
		"version": SaveGame.VERSION, "unix": Time.get_unix_time_from_system(),
		"tank": SaveGame.dump(self, ["acc", "save_t", "offline", "away", "tab", "speed_i", "flakes", "bubbles", "bubble_t",
			"night", "msg_t", "use_save", "prune_mode", "show_genes", "plant_x", "free_min", "free_max", "box_min", "box_max", "rock_x", "bubble_src",
			"feeders", "grid", "egg_dots", "perf_ms", "tap_k", "tap_last", "harass_ratio", "hunts", "hunts_won"]),
		"water": SaveGame.dump(water), "algae": SaveGame.dump(algae),
		"fish": fish_data, "critters": crit, "plants": pl, "corys": co, "vallis": va})


func _genome(d: Dictionary) -> Genome:
	var g := Genome.new()
	SaveGame.restore(g, d)
	return g


func _load(data: Dictionary) -> void:
	SaveGame.restore(self, data.tank)
	SaveGame.restore(water, data.water)
	SaveGame.restore(algae, data.algae)
	for i in data.plants.size():
		var d: Dictionary = data.plants[i]
		if i >= plants.size():
			_add_plant(plants[0].leaf_tex, d.base_x, d.depth, 0, 0.0)
		SaveGame.restore(plants[i], d)
	for d in data.fish:
		var f := Guppy.new()
		f.view = view
		f.tank = self
		f.genome = _genome(d.genome)
		SaveGame.restore(f, d.f)
		for s in d.sperm:
			f.sperm.append([_genome(s[0]), s[1], s[2]])
		add_child(f)
		f.setup_look(shadow_tex)
		fishes.append(f)
	for d in data.get("corys", []):
		var c := Cory.new()
		c.view = view
		c.tank = self
		SaveGame.restore(c, d)
		add_child(c)
		c.setup(cory_tex, shadow_tex)
		corys.append(c)
	for d in data.get("vallis", []):
		var v := Vallis.new()
		v.view = view
		v.tank = self
		SaveGame.restore(v, d)
		add_child(v)
		v.z_index = view.order(v.depth)
		vallis.append(v)
	for m in mosses:
		_moss_node(m)
	for d in data.critters:
		var c := Critter.new()
		c.view = view
		c.tank = self
		SaveGame.restore(c, d)
		add_child(c)
		if c.kind == Critter.Kind.SHRIMP:
			c.setup(shrimp_tex, shrimp_walk)
		else:
			c.setup(snail_tex)
		critters.append(c)


## Le bac rattrape le temps passé jeu fermé (temps réel, au plus 3 jours), puis affiche un résumé.
func _catch_up(data: Dictionary) -> void:
	var gone := clampf(Time.get_unix_time_from_system() - data.unix, 0.0, AWAY_MAX)
	var n := int(gone / STEP_SECONDS)
	if n < 6:
		return
	var before_f := 0
	for g in fishes:
		if not g.dead:
			before_f += 1
	var before_s := _count(Critter.Kind.SHRIMP)
	var before_n := _count(Critter.Kind.SNAIL)
	var fry0 := eaten_fry
	away = {"born": 0, "deaths": {}}
	offline = true
	for i in n:
		_sim_step()
	offline = false
	var after_f := 0
	for g in fishes:
		if not g.dead:
			after_f += 1
	var h := int(n * STEP_SECONDS / 3600.0)
	var t := "Pendant ton absence (%d j %d h) :\n" % [h / 24, h % 24]
	t += "- guppys : %d → %d, %d alevins nés, %d mangés\n" % [before_f, after_f, away.born, eaten_fry - fry0]
	if not away.deaths.is_empty():
		var parts := []
		for k in away.deaths:
			parts.append("%d (%s)" % [away.deaths[k], k])
		t += "- morts : " + ", ".join(parts) + "\n"
	t += "- Corydoras : %d, œufs sur la vitre : %d paquets\n" % [cory_count(), cory_eggs.size()]
	t += "- crevettes : %d → %d, planorbes : %d → %d\n" % [before_s, _count(Critter.Kind.SHRIMP), before_n, _count(Critter.Kind.SNAIL)]
	if not owned.distributeur:
		t += "- personne ne les a nourris (le distributeur automatique est à la boutique)\n"
	if algae.glass_cover() > 0.3:
		t += "- la vitre est à nettoyer\n"
	away_lbl.text = t
	away_panel.visible = true
	message("")
