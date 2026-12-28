class_name Vallis
extends Node2D
## Pied de Vallisneria (étape 8) : rosette de rubans qui montent jusqu'à la surface puis s'y couchent ;
## nouveaux pieds par stolons sous le sable. Aime l'eau dure (KH), pas besoin de CO2.
## Chiffres : docs/RECHERCHE_ESPECES_1.md ; vitesses : choix de jeu calé sur « pousse rapide ».

const PX := StemPlant.PX_PER_CM
const SURFACE := StemPlant.SURFACE_H
const MAX_RATE := 2.5            # cm par jour d'éclairage pour une feuille jeune (choix de jeu)
const MAX_LEAVES := 9
const LEAF_LIFE := 150.0         # jours (choix de jeu)
const DRY_PER_CM := 4.0          # mg de matière sèche par cm de ruban (choix de jeu)
const RUNNER_CHANCE := 0.05      # par jour quand le pied pousse bien (choix de jeu)

var view: DepthView
var tank
var base_x := 0.0
var depth := 200.0
var leaves: Array = []           # {len, age, lean, ph, w}
var rate_avg := 0.0
var new_leaf_t := 0.0


func setup(n_leaves: int, len_cm: float) -> void:
	for i in n_leaves:
		_add_leaf(len_cm * randf_range(0.5, 1.0), randf_range(0.0, 60.0))
	z_index = view.order(depth)


func _add_leaf(l: float, age: float) -> void:
	leaves.append({"len": l, "age": age, "lean": randf_range(-0.25, 0.25), "ph": randf() * TAU, "w": randf_range(0.35, 0.55)})


## Pousse pendant dt jours ; renvoie vrai si le pied lance un stolon.
func grow(dt: float, w: WaterSim, par_surface: float) -> bool:
	var no3 := w.no3_mg() + w.nh4_total()
	var f_n := no3 / (no3 + 1.0)
	var f_p := w.po4 / (w.po4 + 0.05)
	var f_kh := clampf(w.kh / 4.0, 0.25, 1.0)                 # eau douce : pousse freinée (TFH, Tankarium)
	var par := StemPlant.LIGHT_COMP + par_surface * 0.7 if w.lights else 0.0
	var f_l := maxf(par - StemPlant.LIGHT_COMP, 0.0) / (maxf(par - StemPlant.LIGHT_COMP, 0.0) + StemPlant.KS_LIGHT) / 0.8
	var f_co2 := clampf(w.co2 / (w.co2 + 3.0) / 0.8, 0.0, 1.0)   # se contente du CO2 de l'eau (choix de jeu)
	var f_t := clampf(1.0 - absf(w.temp - 25.0) / 15.0, 0.3, 1.0)
	var rate := MAX_RATE * minf(minf(f_l, f_co2), minf(minf(f_n, f_p), f_kh)) * f_t
	var total := 0.0
	var keep: Array = []
	for lf in leaves:
		lf.age += dt
		var r: float = rate * clampf(1.0 - lf.age / 60.0, 0.15, 1.0)    # les vieilles feuilles s'allongent moins
		if lf.len * PX > SURFACE * 1.4:
			r *= 0.2
		lf.len += r * dt
		total += r * dt
		if lf.age < LEAF_LIFE:
			keep.append(lf)
		else:
			w.add_waste(lf.len * DRY_PER_CM * 0.5)                   # la feuille meurt et pourrit
	leaves = keep
	new_leaf_t += dt * clampf(rate / MAX_RATE * 1.5, 0.0, 1.0)
	if new_leaf_t >= 4.0 and leaves.size() < MAX_LEAVES:
		new_leaf_t = 0.0
		_add_leaf(1.0, 0.0)
	if dt > 0.0:
		rate_avg += (rate - rate_avg) * minf(dt, 1.0)
	if total > 0.0:
		var dry := total * DRY_PER_CM
		w.plant_uptake(dry * StemPlant.N_FRAC, dry * StemPlant.P_FRAC, dry * StemPlant.K_FRAC, dry * StemPlant.FE_FRAC)
		w.plant_o2 += dry * 1.07
		w.plant_co2 += dry * 1.47
	return leaves.size() >= 6 and randf() < RUNNER_CHANCE * dt * clampf(rate / MAX_RATE * 2.0, 0.0, 1.0)


## Point écran de la base, pour l'arracher en mode Taille.
var redraw_t := 0.0


## Les rubans ondulent : redessin 20 fois par seconde (avant : seulement à chaque pas de chimie).
func _process(delta: float) -> void:
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 20.0
		queue_redraw()


func base_screen() -> Vector2:
	return view.project(Vector3(base_x, 0.0, depth))


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var s := view.scale(depth)
	var fog := view.fog(depth)
	var fogc := Color(0.22, 0.40, 0.50)
	var base := view.project(Vector3(base_x, 0.0, depth))
	position = Vector2.ZERO
	for lf in leaves:
		var pts := PackedVector2Array()
		var l: float = lf.len * PX
		var n := maxi(int(l / 18.0), 2)
		var p := Vector3(base_x, 0.0, depth)
		var step := l / n
		for i in n + 1:
			pts.append(view.project(p))
			if p.y >= SURFACE - 1.0:
				# à la surface, le ruban se couche et flotte
				p.x += step * (1.0 if lf.lean >= 0.0 else -1.0)
				p.y = SURFACE + sin(t * 0.7 + lf.ph + i * 0.4) * 3.0
			else:
				var sway: float = sin(t * 0.8 + lf.ph + p.y * 0.012) * 0.35 * (p.y / SURFACE)
				p.x += step * sin(lf.lean + sway)
				p.y = minf(p.y + step * cos(lf.lean + sway), SURFACE)
		var young: float = clampf(lf.age / 20.0, 0.0, 1.0)
		var c := Color(0.42, 0.66, 0.24).lerp(Color(0.24, 0.50, 0.20), young)
		if lf.age > LEAF_LIFE * 0.8:
			c = c.lerp(Color(0.62, 0.58, 0.28), (lf.age - LEAF_LIFE * 0.8) / (LEAF_LIFE * 0.2))
		c = c.lerp(fogc, fog)
		var wd: float = lf.w * PX * s
		draw_polyline(pts, c.darkened(0.25), wd + 2.0)
		draw_polyline(pts, c, wd)
		draw_polyline(pts, c.lightened(0.18), maxf(wd * 0.25, 1.0))   # nervure
	draw_circle(base, 5.0 * s, Color(0.30, 0.42, 0.20).lerp(fogc, fog))
