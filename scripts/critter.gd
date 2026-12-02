class_name Critter
extends Node2D
## Petits animaux utiles (étape 6) : crevette Neocaridina et planorbe.
## Ils marchent ou rampent d'un point de broutage à l'autre (sable, roche, plantes, vitres pour
## l'escargot), mangent restes et algues, grandissent et se reproduisent.
## Chiffres : docs/RECHERCHE_INVERTEBRES_ALGUES.md.

enum Kind { SHRIMP, SNAIL }

const SHRIMP_MATURE := 75.0      # jours à 25 °C
const SHRIMP_INCUB := 30.0       # jours à 25 °C
const SHRIMP_MOLT := 25.0        # une mue tous les ~25 jours chez l'adulte (choix de jeu)
const SNAIL_MATURE := 42.0       # choix de jeu
const SNAIL_CLUTCH := 10
const SHRIMP_LC50_NH3 := 0.5     # deux fois plus sensible que le guppy (choix de jeu)

var kind := Kind.SHRIMP
var id := 0
var view: DepthView
var tank
var pos := Vector3.ZERO
var target := Vector3.ZERO
var route: Array[Vector3] = []
var yaw := 0.0
var graze_left := 0.0
var hop := 0.0                   # petite nage de la crevette (0 = au sol)
var flick := 0.0                 # bond en arrière après une frayeur (crevette)
var flick_dir := Vector3.ZERO
var age := 100.0
var length := 3.0
var adult_len := 3.0
var male := false
var mature := false
var health := 1.0
var hunger := 0.3
var cause := ""
var dead := false
var dead_t := 0.0
var berried := false
var egg_t := 0.0
var egg_len := SHRIMP_INCUB
var eggs := 0
var molt_t := 0.0
var mass := 0.1

var frames: Array[Texture2D] = []
var walk: Array = []             # crevette : 8 directions × 8 images de marche (PixelLab)
var walk_t := randf() * 8.0
var sprite: Sprite2D
var mat: ShaderMaterial
const FRAME_BY_SECTOR := [0, 7, 2, 5, 4, 3, 6, 1]


func init(k: Kind, age_days: float, is_male: bool) -> void:
	kind = k
	male = is_male
	if kind == Kind.SHRIMP:
		adult_len = randf_range(3.0, 3.4) if male else randf_range(3.5, 4.0)   # The Shrimp Farm, Fish Laboratory
	else:
		adult_len = randf_range(1.4, 1.8)                                   # UF/IFAS : 15-18 mm
	age = 0.0
	molt_t = randf() * SHRIMP_MOLT
	_grow(age_days)


func _grow(days: float) -> void:
	age += days
	var birth := 0.1 if kind == Kind.SHRIMP else 0.15
	length = adult_len - (adult_len - birth) * exp(-age / (25.0 if kind == Kind.SHRIMP else 20.0))
	mass = (0.004 if kind == Kind.SHRIMP else 0.03) * pow(length, 3.0)   # g : ~0,17 g pour une femelle adulte (choix de jeu)
	mature = age >= (SHRIMP_MATURE if kind == Kind.SHRIMP else SNAIL_MATURE)


func setup(textures: Array[Texture2D], walk_frames: Array = []) -> void:
	frames = textures
	walk = walk_frames
	sprite = Sprite2D.new()
	sprite.texture = frames[0]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/pixel_sharp.gdshader")
	mat.set_shader_parameter("tex_size", Vector2(frames[0].get_width(), frames[0].get_height()))
	sprite.material = mat
	add_child(sprite)
	_pick()


## Prochain point de broutage. L'escargot longe le sable jusqu'au pied de la vitre avant de grimper.
func _pick() -> void:
	var spot: Array = tank.critter_spot(kind)
	route.clear()
	if kind == Kind.SNAIL and pos.y > 2.0:
		route.append(Vector3(pos.x, 0.0, pos.z))
	if spot[1]:
		route.append(Vector3(spot[0].x, 0.0, spot[0].z))
	route.append(spot[0])
	target = route.pop_front()


## Frayeur : la crevette recule d'un bond (choix de jeu) ; l'escargot ne réagit pas.
func startle(from: Vector3, k: float) -> void:
	if dead or kind != Kind.SHRIMP or k < 0.15:
		return
	var away := Vector3(pos.x - from.x, 0.0, pos.z - from.z)
	flick_dir = away.normalized() if away.length() > 1.0 else Vector3.RIGHT
	flick = 0.4 * k
	hop = 1.0


func _process(delta: float) -> void:
	if dead:
		dead_t += delta
		sprite.modulate = Color(0.85, 0.75, 0.7, clampf(1.0 - dead_t / 20.0, 0.0, 1.0))
		_draw_me(Vector3.RIGHT)
		return
	var spd := (14.0 if kind == Kind.SHRIMP else 3.5) * clampf(health * 1.3, 0.3, 1.0)
	var to := target - pos
	var move := Vector3.ZERO
	if flick > 0.0:
		flick -= delta
		pos += flick_dir * 120.0 * delta
		pos.x = clampf(pos.x, 60.0, tank.view.size.x - 60.0)
		pos.z = clampf(pos.z, 20.0, 380.0)
		if flick <= 0.0:
			_pick()
	elif graze_left > 0.0:
		graze_left -= delta
		if graze_left <= 0.0:
			_pick()
	elif to.length() < 3.0 and not route.is_empty():
		target = route.pop_front()
	elif to.length() < 3.0:
		graze_left = randf_range(4.0, 14.0) if kind == Kind.SHRIMP else randf_range(20.0, 60.0)
	else:
		move = to.normalized()
		pos += move * minf(spd * delta, to.length())
	# la crevette fait parfois un petit bond en nageant
	if kind == Kind.SHRIMP:
		if hop <= 0.0 and randf() < 0.002:
			hop = 1.0
		hop = maxf(hop - delta * 0.8, 0.0)
	_draw_me(move)


func _draw_me(move: Vector3) -> void:
	var flat := Vector2(move.x, move.z)
	if flat.length() > 0.05:
		yaw = rotate_toward(yaw, atan2(flat.y, flat.x), 4.0 * get_process_delta_time())
	var sector := int(round(wrapf(rad_to_deg(yaw), 0.0, 360.0) / 45.0)) % 8
	var dir: int = FRAME_BY_SECTOR[sector]
	sprite.texture = frames[dir]
	if not walk.is_empty() and not dead:
		# pattes : 10 images/s en marche, 3 images/s en broutant (elle trie le sol avec ses pattes)
		walk_t += get_process_delta_time() * (10.0 if move.length() > 0.0 else 3.0)
		sprite.texture = walk[dir][int(walk_t) % 8]
	# sur une vitre, l'escargot monte ou descend : on tourne le profil dans le sens de la marche
	sprite.rotation = 0.0
	if kind == Kind.SNAIL and absf(move.y) > Vector2(move.x, move.z).length():
		sprite.texture = frames[0]
		sprite.rotation = -PI * 0.5 * signf(move.y)
	var lift := sin(hop * PI) * 30.0
	var p := pos + Vector3(0, lift, 0)
	# taille : le sprite crevette fait ~4 cm sur 64 px, l'escargot ~2 cm sur 64 px (21 px/cm)
	var px := length * 21.0 / (62.0 if kind == Kind.SHRIMP else 44.0)
	var s := view.scale(p.z) * px
	scale = Vector2(s, s)
	position = view.project(p) - Vector2(0, 14.0 * s)
	z_index = view.order(p.z) + 1
	mat.set_shader_parameter("fog", view.fog(p.z))


## Vie pendant `hours` heures de jeu.
func live(hours: float, w: WaterSim) -> void:
	if dead:
		return
	var days := hours / 24.0
	var tf := pow(2.0, (w.temp - 25.0) / 10.0)            # le chaud accélère la vie (2Hr Aquarist)
	_grow(days * tf)
	hunger = minf(hunger + hours / 24.0, 1.0)
	# broutage : restes de nourriture puis algues
	if hunger > 0.1:
		var need := mass * 1000.0 * 0.03 * hours / 24.0 * 2.0   # ~3 % du poids par jour (choix de jeu)
		var got: float = tank.graze(need, mass, days, kind == Kind.SNAIL)
		hunger = maxf(hunger - got / maxf(mass * 1000.0 * 0.03, 0.001), 0.0)
	_health(hours, w)
	if dead:
		return
	if kind == Kind.SHRIMP:
		_shrimp_cycle(days, tf, w)
	elif mature and hunger < 0.2 and randf() < 0.15 * days * tf:
		tank.add_clutch(pos, SNAIL_CLUTCH, 14.0 / tf)    # il ne pond que bien nourri : les restes font pulluler
	var old := 450.0 if kind == Kind.SHRIMP else 330.0  # 1-2 ans ; ~1 an
	if age > old and randf() < (age - old) / 200.0 * 0.02 * days:
		_die(w, "vieillesse")


func _health(hours: float, w: WaterSim) -> void:
	var harm := 0.0
	cause = ""
	var nh3 := w.nh3_free()
	var lc50 := SHRIMP_LC50_NH3 if kind == Kind.SHRIMP else 1.0
	harm += pow(nh3 / lc50, 2.0) / 96.0
	if harm > 0.0002:
		cause = "ammoniaque"
	var no2 := maxf(w.no2_mg() - (0.05 if kind == Kind.SHRIMP else 0.2), 0.0) / (5.0 if kind == Kind.SHRIMP else 10.0) / 96.0
	if no2 > harm:
		cause = "nitrites"
	harm += no2
	var lo := 18.0
	var hi := 28.0 if kind == Kind.SHRIMP else 30.0
	if w.temp < lo or w.temp > hi:
		harm += pow(maxf(lo - w.temp, w.temp - hi) / 4.0, 2.0) / 48.0
		cause = "température"
	var p := w.ph()
	if p < 6.3 or p > 8.3:
		harm += pow(maxf(6.3 - p, p - 8.3) / 0.5, 2.0) / 96.0
		cause = "pH"
	if hunger >= 1.0:
		harm += 1.0 / 240.0
		cause = "faim"
	health = minf(health + hours * (maxf(1.0 - harm * 200.0, 0.0) / 48.0 - harm), 1.0)
	if health <= 0.0:
		_die(w, cause)


func _shrimp_cycle(days: float, tf: float, w: WaterSim) -> void:
	if not mature:
		return
	molt_t += days * tf
	if molt_t >= SHRIMP_MOLT:
		molt_t = 0.0
		tank.vfx("mue", pos + Vector3(0, 6, 0))
		# mue : ratée si l'eau manque de minéraux (GH bas) — « anneau blanc »
		if w.gh < 4.0 and randf() < (4.0 - w.gh) * 0.15:
			_die(w, "mue ratée (GH trop bas)")
			return
		# la femelle s'accouple juste après la mue et devient grainée
		if not male and not berried and hunger < 0.5 and tank.has_male_shrimp():
			berried = true
			egg_t = 0.0
			egg_len = SHRIMP_INCUB / tf
			eggs = int(round(lerpf(15.0, 40.0, clampf((length - 3.0) / 1.0, 0.0, 1.0)) * randf_range(0.8, 1.2)))
	if berried:
		egg_t += days
		if egg_t >= egg_len:
			berried = false
			molt_t = SHRIMP_MOLT - 3.0               # nouvelle ponte quelques jours après (Gensou)
			tank.shrimp_hatch(self, eggs)


func _die(w: WaterSim, why: String) -> void:
	dead = true
	health = 0.0
	cause = why
	berried = false
	w.add_waste(mass * 1000.0 * 0.25)


func is_baby() -> bool:
	return not mature and length < (1.0 if kind == Kind.SHRIMP else 0.5)


func describe() -> String:
	var s := ""
	if kind == Kind.SHRIMP:
		s = "Crevette " + (("mâle" if male else "femelle") if mature else "juvénile")
	else:
		s = "Planorbe" + ("" if mature else " (jeune)")
	s += " n°%d · %d jours · %.1f cm" % [id, int(age), length]
	if dead:
		return s + " — morte (" + cause + ")"
	s += " · santé %d %% · faim %d %%" % [round(health * 100), round(hunger * 100)]
	if cause != "":
		s += " · souffre : " + cause
	if berried:
		s += "\nGrainée : %d œufs, éclosion dans %d jours" % [eggs, int(egg_len - egg_t)]
	return s
