class_name StemPlant
extends Node2D
## Touffe de Rotala (étape 5) : des tiges faites de nœuds et d'entre-nœuds, qui poussent selon la
## lumière, le CO2 et les nutriments, se ramifient sous une coupe, perdent leurs feuilles en carence.
## Chiffres : docs/RECHERCHE_PLANTE.md. Plante « cohérente », pas botanique exacte.

const PX_PER_CM := 21.0          # le bac fait ~60 cm pour 1280 px
const SURFACE_H := 545.0         # hauteur de la surface (px du monde)
const MAX_RATE := 1.8            # cm par jour d'éclairage en conditions idéales : avec 9 h de lumière,
                                 # ~0,7 cm/jour en moyenne (light.fish : 2,5-5 cm/semaine)
const BASE_INTERNODE := 0.55     # cm (choix de jeu)
const DRY_PER_CM := 8.0          # mg de matière sèche par cm de tige feuillée (choix de jeu)
const N_FRAC := 0.03             # part de la matière sèche
const P_FRAC := 0.004
const K_FRAC := 0.02             # Elodea ~2 % (Wisconsin DNR)
const FE_FRAC := 0.0002
const KS_LIGHT := 60.0           # µmol/m²/s
const LIGHT_COMP := 15.0
const KS_CO2 := 6.0              # mg/L (100-200 µmol/L)
const LIGHT_ATT := 0.035         # /cm d'eau : le fond reçoit ~40 % de la surface (choix de jeu)
const ROOT_DAYS := 7.0           # une bouture s'enracine en une semaine (Gensou)
const MAX_STEMS := 60

var view: DepthView
var tank
var base_x := 0.0
var depth := 100.0
var stems: Array = []            # {nodes, parent, pnode, apex, lean, dx, dz, root, dead}
var leaf_tex: Array[Texture2D] = []
var leaves_node: Node2D
var hit_points: Array = []       # [position écran, tige, nœud] pour la taille
var rate_avg := 0.0              # cm/jour par pointe, pour l'affichage
var limit := ""                  # ce qui freine la pousse
var seed_val := 0.0
var redraw_t := 0.0


func setup(textures: Array[Texture2D], n_stems: int, height_cm: float) -> void:
	leaf_tex = textures
	seed_val = randf() * 100.0
	for i in n_stems:
		var st := _new_stem(-1, 0, randf_range(-0.22, 0.22))
		st.dx = randf_range(-32.0, 32.0)
		st.dz = randf_range(-25.0, 25.0)
		st.lean += st.dx * 0.004                  # la touffe s'évase
		st.root = ROOT_DAYS
		var h := height_cm * randf_range(0.7, 1.1)
		var built := 0.0
		while built < h:
			st.nodes.append(_new_node(BASE_INTERNODE, randf_range(5.0, 40.0)))
			built += BASE_INTERNODE
		stems.append(st)
	z_index = view.order(depth)
	leaves_node = Node2D.new()
	leaves_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaf.gdshader")
	m.set_shader_parameter("fog", view.fog(depth))
	leaves_node.material = m
	leaves_node.draw.connect(_draw_leaves)
	add_child(leaves_node)


func _new_stem(parent: int, pnode: int, lean: float) -> Dictionary:
	return {"nodes": [], "parent": parent, "pnode": pnode, "apex": true, "lean": lean,
		"dx": 0.0, "dz": 0.0, "root": ROOT_DAYS, "dead": false}


func _new_node(length: float, age: float) -> Dictionary:
	return {"len": length, "age": age, "hp": 1.0, "leaf": true, "v": randi() % 3, "red": 0.0, "pale": 0.0}


func live_stems() -> int:
	var n := 0
	for s in stems:
		if not s.dead:
			n += 1
	return n


## Position (monde) de chaque nœud de chaque tige ; les tiges filles partent d'un nœud de leur mère.
func _geometry() -> Array:
	var out := []
	out.resize(stems.size())
	for i in stems.size():
		var s: Dictionary = stems[i]
		var pts: Array[Vector3] = []
		if s.dead:
			out[i] = pts
			continue
		var p: Vector3
		if s.parent < 0:
			p = Vector3(base_x + s.dx, 0.0, depth + s.dz)
		else:
			var pp: Array = out[s.parent]
			if pp.is_empty() or s.pnode >= pp.size():
				out[i] = pts
				continue
			p = pp[s.pnode]
		var a: float = s.lean
		for n in s.nodes:
			var l: float = n.len * PX_PER_CM
			if p.y >= SURFACE_H - 2.0:
				# à la surface, la tige s'étale à l'horizontale
				p.x += l * (1.0 if s.lean >= 0.0 else -1.0)
			else:
				p.x += l * sin(a)
				p.y = minf(p.y + l * cos(a), SURFACE_H)
			a *= 0.8                              # la tige se redresse vers la lumière
			pts.append(p)
		out[i] = pts
	return out


## PAR reçu à une hauteur donnée (µmol/m²/s).
func par_at(h: float, par_surface: float) -> float:
	return par_surface * exp(-LIGHT_ATT * (SURFACE_H - h) / PX_PER_CM)


## Pousse pendant dt jours. Renvoie la croissance totale (cm) ; met à jour l'eau.
func grow(dt: float, w: WaterSim, par_surface: float) -> float:
	var no3 := w.no3_mg() + w.nh4_total()
	var f_n := no3 / (no3 + 1.0)
	var f_p := w.po4 / (w.po4 + 0.05)
	var f_k := w.k / (w.k + 1.0)
	var fe := w.fe + 0.003                      # traces de fer du sol et de la nourriture (choix de jeu)
	var f_fe := fe / (fe + 0.01)
	var f_co2 := (w.co2 / (w.co2 + KS_CO2)) / (30.0 / (30.0 + KS_CO2))
	var f_t := clampf(1.0 - absf(w.temp - 25.0) / 15.0, 0.3, 1.0)
	var factors := {"CO2": f_co2, "azote": f_n, "phosphore": f_p, "potassium": f_k, "fer": f_fe}
	var geo := _geometry()
	var total := 0.0
	var tips := 0
	var light_sum := 0.0
	for i in stems.size():
		var s: Dictionary = stems[i]
		if s.dead or s.nodes.is_empty():
			continue
		var pts: Array = geo[i]
		if pts.is_empty():
			continue
		var top: Vector3 = pts[pts.size() - 1]
		var par := par_at(top.y, par_surface) if w.lights else 0.0
		var f_l := maxf(par - LIGHT_COMP, 0.0) / (maxf(par - LIGHT_COMP, 0.0) + KS_LIGHT) / 0.8
		light_sum += f_l
		if s.root < ROOT_DAYS:
			s.root += dt
		if s.apex:
			tips += 1
			# loi du minimum : le facteur le plus rare commande (RECHERCHE_EAU, Aquasabi)
			var rate := MAX_RATE * minf(minf(f_l, minf(f_co2, 1.0)), minf(minf(f_n, f_p), minf(f_k, f_fe))) * f_t
			if s.root < ROOT_DAYS:
				rate *= 0.3                       # bouture pas encore enracinée
			if top.y >= SURFACE_H - 2.0:
				rate *= 0.6
			var g := rate * dt
			var last: Dictionary = s.nodes[s.nodes.size() - 1]
			last.len += g
			total += g
			# lumière faible : entre-nœuds allongés (Gensou) ; chaud : plus longs aussi (2Hr Aquarist)
			var target := BASE_INTERNODE * (1.0 + 1.5 * (1.0 - clampf(f_l, 0.0, 1.0))) * (1.0 + 0.03 * (w.temp - 24.0))
			if last.len >= target:
				s.nodes.append(_new_node(0.05, 0.0))
			# ramification spontanée quand la plante pousse vite (2Hr Aquarist)
			if s.nodes.size() > 10 and live_stems() < MAX_STEMS and randf() < 0.03 * dt * clampf(rate / MAX_RATE * 2.0, 0.0, 1.0):
				var at := randi_range(2, s.nodes.size() / 2)
				stems.append(_new_stem(i, at, randf_range(0.25, 0.45) * (1.0 if randf() < 0.5 else -1.0)))
		_leaves(s, pts, dt, w, par_surface, f_n, f_k, f_fe)
	if tips > 0 and dt > 0.0:
		# moyenne glissante sur environ une journée (nuits comprises)
		rate_avg += (total / dt / tips - rate_avg) * minf(dt, 1.0)
	# ce qui freine le plus (affichage)
	limit = "lumière" if (tips > 0 and light_sum / maxf(tips, 1) < 0.35) else ""
	var worst := 0.6
	for key in factors:
		if factors[key] < worst:
			worst = factors[key]
			limit = key
	if total > 0.0:
		var dry := total * DRY_PER_CM
		w.plant_uptake(dry * N_FRAC, dry * P_FRAC, dry * K_FRAC, dry * FE_FRAC)
		w.plant_o2 += dry * 1.07                  # CH2O : ~1,07 mg O2 par mg de matière sèche
		w.plant_co2 += dry * 1.47
	return total


## État des feuilles : âge, carences, ombre ; couleur rouge sous forte lumière et nitrates bas.
func _leaves(s: Dictionary, pts: Array, dt: float, w: WaterSim, par_surface: float, f_n: float, f_k: float, f_fe: float) -> void:
	var n: int = mini(s.nodes.size(), pts.size())   # le nœud né pendant ce pas n'a pas encore de position
	for j in n:
		var nd: Dictionary = s.nodes[j]
		nd.age += dt
		if not nd.leaf:
			continue
		var par := par_at(pts[j].y, par_surface)
		var harm := 0.0
		var old: bool = j < n - 4
		if old and f_n < 0.3:
			harm += 0.12 * (1.0 - f_n / 0.3)      # azote : les vieilles feuilles jaunissent d'abord
		if f_k < 0.3:
			harm += 0.05
		if par < LIGHT_COMP and w.lights:
			harm += 0.06                          # à l'ombre, le bas de la tige se dégarnit
		if nd.age > 120.0:
			harm += 0.02
		nd.hp = clampf(nd.hp + (0.05 * dt if harm == 0.0 else -harm * dt), 0.0, 1.0)
		if nd.hp <= 0.0:
			nd.leaf = false
			w.add_waste(DRY_PER_CM * BASE_INTERNODE)
		if j >= n - 3:
			nd.pale = clampf((0.5 - f_fe) / 0.5, 0.0, 1.0)            # fer : jeunes feuilles pâles
			var red_light := clampf((par - 70.0) / 60.0, 0.0, 1.0)
			var red_n := clampf((10.0 - w.no3_mg()) / 8.0, 0.0, 1.0)
			nd.red = lerpf(nd.red, red_light * lerpf(0.35, 1.0, red_n), clampf(dt * 2.0, 0.0, 1.0))


## Taille : coupe la tige au-dessus du nœud ; renvoie la partie coupée (bouture) ou [].
func cut(si: int, ni: int) -> Array:
	var s: Dictionary = stems[si]
	if s.dead or ni >= s.nodes.size() - 1:
		return []
	var top: Array = s.nodes.slice(ni + 1)
	s.nodes = s.nodes.slice(0, ni + 1)
	s.apex = false
	# les branches portées par la partie coupée partent avec elle
	for k in stems.size():
		if stems[k].parent == si and stems[k].pnode > ni:
			_kill(k)
	# deux nouvelles pousses sous la coupe (Aquasabi)
	if live_stems() < MAX_STEMS:
		stems.append(_new_stem(si, ni, 0.35))
		stems.append(_new_stem(si, maxi(ni - 1, 0), -0.35))
		stems[stems.size() - 1].nodes.append(_new_node(0.05, 0.0))
		stems[stems.size() - 2].nodes.append(_new_node(0.05, 0.0))
	return top


func _kill(k: int) -> void:
	stems[k].dead = true
	for c in stems.size():
		if stems[c].parent == k and not stems[c].dead:
			_kill(c)


## Ajoute une bouture enracinée ici (dx, dz relatifs au pied de la touffe).
func plant_cutting(nodes: Array, dx: float, dz: float) -> void:
	var st := _new_stem(-1, 0, randf_range(-0.1, 0.1))
	st.dx = dx
	st.dz = dz
	st.root = 0.0
	st.nodes = nodes
	stems.append(st)


func _process(delta: float) -> void:
	redraw_t -= delta
	if redraw_t <= 0.0:
		redraw_t = 1.0 / 20.0           # balancement lent : 20 dessins par seconde suffisent
		queue_redraw()
		leaves_node.queue_redraw()


func _sway(p: Vector3) -> Vector3:
	var t := Time.get_ticks_msec() / 1000.0
	return p + Vector3(sin(t * 0.7 + seed_val + p.y * 0.01) * p.y * 0.008, 0.0, 0.0)


func _draw() -> void:
	var geo := _geometry()
	var k := view.scale(depth)
	var fog := view.fog(depth)
	var stem_col := Color(0.32, 0.45, 0.2).lerp(Color(0.22, 0.40, 0.50), fog)
	hit_points.clear()
	for i in stems.size():
		var pts: Array = geo[i]
		if pts.is_empty():
			continue
		var s: Dictionary = stems[i]
		var start: Vector3
		if s.parent < 0:
			start = Vector3(base_x + s.dx, 0.0, depth + s.dz)
		else:
			start = geo[s.parent][s.pnode] if s.pnode < geo[s.parent].size() else pts[0]
		var line := PackedVector2Array([view.project(_sway(start))])
		for j in pts.size():
			var sp := view.project(_sway(pts[j]))
			line.append(sp)
			hit_points.append([sp, i, j])
		draw_polyline(line, stem_col, maxf(1.5, 2.2 * k))


func _draw_leaves() -> void:
	var geo := _geometry()
	var k := view.scale(depth)
	for i in stems.size():
		var pts: Array = geo[i]
		var s: Dictionary = stems[i]
		for j in pts.size():
			var nd: Dictionary = s.nodes[j]
			if not nd.leaf:
				continue
			var tex: Texture2D = leaf_tex[nd.v]
			var grow := clampf(0.45 + nd.age * 0.25, 0.45, 1.0)   # jeune feuille plus petite
			# paire de feuilles ~2,5 cm d'envergure ; une paire sur deux est vue de profil (feuilles opposées croisées)
			var size := Vector2(tex.get_width() * (1.0 if j % 2 == 0 else 0.55), tex.get_height()) * 1.5 * k * grow
			var p := view.project(_sway(pts[j]))
			# couleur codée dans la teinte du sommet : rouge, jaunissement, pâleur (shaders/leaf.gdshader)
			var col := Color(nd.red, 1.0 - nd.hp, nd.pale, 1.0)
			leaves_node.draw_texture_rect(tex, Rect2(p - Vector2(size.x * 0.5, size.y * 0.85), size), false, col)
