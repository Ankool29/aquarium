extends Control
## Étape 1 : banc d'essai de la chimie de l'eau (courbes + actions).

const STEP_SECONDS := 600.0              # pas de calcul : 10 min de jeu
const SAMPLE_SECONDS := 3600.0           # un point de courbe par heure de jeu
const HISTORY := 24 * 90                 # 90 jours affichés
const MAX_STEPS_PER_FRAME := 400
const SPEEDS := [["Pause", 0.0], ["x1", 1.0], ["x60", 60.0], ["x600", 600.0],
		["1 h/s", 3600.0], ["1 j/s", 86400.0]]

var sim := WaterSim.new()
var speed_i := 4
var acc := 0.0
var sample_acc := 0.0
var last_day := 0
var auto_dose := false
var auto_feed := true

var charts: Array[Chart] = []
var info: Label
var speed_btn: Button
var dose_btn: Button
var feed_btn: Button
var biomass_lbl: Label
var temp_lbl: Label
var flow_lbl: Label


func _ready() -> void:
	theme = Theme.new()
	theme.default_font_size = 20
	_build_ui()
	sim.reset()


func _process(delta: float) -> void:
	var spd: float = SPEEDS[speed_i][1]
	acc += delta * spd
	var n := 0
	while acc >= STEP_SECONDS and n < MAX_STEPS_PER_FRAME:
		acc -= STEP_SECONDS
		n += 1
		sim.step(STEP_SECONDS / 86400.0)
		_daily_events()
		sample_acc += STEP_SECONDS
		if sample_acc >= SAMPLE_SECONDS:
			sample_acc -= SAMPLE_SECONDS
			_sample()
	if n == MAX_STEPS_PER_FRAME:
		acc = 0.0  # le téléphone ne suit pas : on ralentit plutôt que de bloquer
	_update_info()


func _daily_events() -> void:
	var d := int(sim.day)
	if d == last_day:
		return
	last_day = d
	if auto_dose and sim.tan < 1.0:
		sim.add_ammonia(1.0)
	if auto_feed and sim.biomass > 0.0:
		sim.feed(sim.biomass * 0.02)


func _sample() -> void:
	var vals := [
		[sim.nh4_total()], [sim.nh3_free()], [sim.no2_mg()],
		[sim.no3_mg()], [sim.o2], [sim.co2],
		[sim.ph()], [sim.kh],
		[sim.aob / sim.capacity() * 100.0, sim.nob / sim.capacity() * 100.0],
	]
	for i in charts.size():
		charts[i].push(vals[i], HISTORY)


# --- Interface -----------------------------------------------------------------

func _build_ui() -> void:
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)

	_chart(grid, "Ammoniaque NH4", "%.2f", 1.0, -1.0)
	_chart(grid, "NH3 toxique", "%.3f", 0.05, 0.2)
	_chart(grid, "Nitrites NO2", "%.2f", 1.0, 0.1)
	_chart(grid, "Nitrates NO3", "%.0f", 50.0, -1.0)
	_chart(grid, "Oxygène", "%.1f", 10.0, -1.0)
	_chart(grid, "CO2", "%.1f", 10.0, -1.0)
	var ph := _chart(grid, "pH", "%.2f", 8.5, -1.0)
	ph.bottom = 5.0
	_chart(grid, "KH °d", "%.1f", 8.0, -1.0)
	var bact := _chart(grid, "Bactéries %", "%.0f", 100.0, -1.0, false)
	bact.add_series("NH4", Color(0.95, 0.7, 0.3))
	bact.add_series("NO2", Color(0.4, 0.85, 0.5))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	info = Label.new()
	info.add_theme_font_size_override("font_size", 18)
	col.add_child(info)

	speed_btn = _button(col, "", _next_speed)
	_button(col, "Nourrir (0,5 g)", func(): sim.feed(0.5))
	_button(col, "Ammoniaque +1 mg/L", func(): sim.add_ammonia(1.0))
	dose_btn = _button(col, "", _toggle_dose)
	feed_btn = _button(col, "", _toggle_feed)
	_button(col, "Changer 25 % d'eau", func(): sim.change_water(0.25))
	_button(col, "Masse filtrante mûre", sim.seed_mature_media)
	_button(col, "Sel (10 g)", func(): sim.add_salt(10.0))
	biomass_lbl = _stepper(col, func(k): sim.biomass = maxf(sim.biomass + 10.0 * k, 0.0))
	temp_lbl = _stepper(col, func(k): sim.temp = clampf(sim.temp + k, 18.0, 32.0))
	flow_lbl = _stepper(col, func(k): sim.flow = clampf(sim.flow + 0.25 * k, 0.25, 3.0))
	_button(col, "Bac neuf", _new_tank)
	_button(col, "Voir l'aquarium", func(): get_tree().change_scene_to_file("res://scenes/tank.tscn"))


func _chart(parent: Control, t: String, f: String, top: float, danger: float, single := true) -> Chart:
	var c := Chart.new()
	c.title = t
	c.fmt = f
	c.min_top = top
	c.danger = danger
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if single:
		c.add_series(t, Color(0.45, 0.8, 1.0))
	parent.add_child(c)
	charts.append(c)
	return c


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _stepper(parent: Control, cb: Callable) -> Label:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var minus := _button(row, "−", func(): cb.call(-1))
	minus.custom_minimum_size = Vector2(64, 52)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var plus := _button(row, "+", func(): cb.call(1))
	plus.custom_minimum_size = Vector2(64, 52)
	return lbl


func _toggle_dose() -> void:
	auto_dose = not auto_dose


func _toggle_feed() -> void:
	auto_feed = not auto_feed


func _next_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()


func _new_tank() -> void:
	sim.reset()
	last_day = 0
	acc = 0.0
	sample_acc = 0.0
	for c in charts:
		c.clear()


func _update_info() -> void:
	var d := int(sim.day)
	var h := int((sim.day - d) * 24.0)
	var prot := "oui" if sim.nitrite_protected() else "non"
	info.text = "Jour %d, %02d h\npH %.2f   KH %.1f   GH %.1f\nNH3 toxique %.3f mg/L\nChlorure %.0f mg/L (protège NO2 : %s)" % [
			d, h, sim.ph(), sim.kh, sim.gh, sim.nh3_free(), sim.cl, prot]
	speed_btn.text = "Vitesse : " + str(SPEEDS[speed_i][0])
	dose_btn.text = "Dosage auto ammoniaque : " + ("oui" if auto_dose else "non")
	feed_btn.text = "Nourrissage auto : " + ("oui" if auto_feed else "non")
	biomass_lbl.text = "Poissons fictifs %.0f g" % sim.biomass
	temp_lbl.text = "Température %.0f °C" % sim.temp
	flow_lbl.text = "Brassage x%.2f" % sim.flow
