class_name Guppy
extends Fish
## Guppy : besoins, santé selon l'eau, comportement (étape 3), génome, croissance et
## reproduction (étape 4). Chiffres : docs/RECHERCHE_GUPPY.md, docs/ETAPE4.md.

const LC50_NH3_MALE := 1.03      # mg/L NH3, 96 h (Forneck et al. 2023)
const LC50_NH3_FEMALE := 1.34
const TEMP_OK := Vector2(22.0, 28.0)
const PH_OK := Vector2(6.8, 8.4)
const O2_GASP := 3.0             # choix de jeu
const FLAKE_MG := 15.0
const BIRTH_LEN := 0.7           # cm
const GROWTH_K := 0.0167         # /jour : taille adulte vers 6 mois
const MALE_MATURE := 49.0        # jours (7 semaines)
const MALE_LOOK := 35.0          # âge où le jeune mâle commence à se colorer
const SPERM_HALF_LIFE := 60.0    # jours (réserve jusqu'à ~8 mois)
const GESTATION := 28.0          # jours à 25 °C
const FRY_DAYS := 21.0           # alevin pendant 3 semaines : proie des adultes (choix de jeu)

var id := 0
var genome: Genome
var mother_id := 0
var father_id := 0
var generation := 0
var age := 0.0                   # âge physiologique, jours (le chaud fait vieillir plus vite)
var length := BIRTH_LEN
var adult_len := 3.0
var mature_age := MALE_MATURE
var mature := false
var male := true
var hunger := 0.3
var health := 1.0
var cause := ""
var mass := 0.01
var tank
var think_t := randf() * 0.4      # départ au hasard : les poissons ne réfléchissent pas tous sur la même image
var court_t := 0.0
var partner: Guppy
var sperm: Array = []            # [génome du père, quantité, id du père]
var pregnant := false
var gest_t := 0.0
var gest_len := GESTATION
var last_mate := -99.0           # jour de jeu du dernier accouplement
var in_box := false
var look_male := false
var seed_val := 0.0
# étape 9 : banc par voisins, chasse des alevins, harcèlement (docs/ETAPE9.md)
var schooling := false
var roam := Vector3.ZERO         # but lointain du banc
var prey: Guppy                  # alevin poursuivi
var hunt_t := 0.0
var chaser: Guppy                # adulte qui poursuit cet alevin
var fleeing := false
var harass := 0.0                # gêne immédiate (parades, tentatives), s'efface en ~20 s
var stress := 0.0                # stress durable des femelles (mâles en surnombre)
var stress_days := 0.0


func init_genome(g: Genome, age_days: float) -> void:
	genome = g
	male = g.is_male()
	# Endler : 2,5 cm au plus, femelles plus rondes ; maturité vers 2 mois (Seriously Fish)
	var w := g.wingei
	adult_len = (lerpf(3.0, 2.2, w) if male else lerpf(5.0, 2.8, w)) * g.size_factor()
	mature_age = lerpf(MALE_MATURE, 35.0, w) if male else lerpf(randf_range(70.0, 140.0), randf_range(55.0, 65.0), w)
	seed_val = float(id % 97) * 1.7
	age = 0.0
	_grow(age_days)


func _grow(days: float) -> void:
	age += days
	length = adult_len - (adult_len - BIRTH_LEN) * exp(-GROWTH_K * age)
	mass = 0.0129 * pow(length, 3.14)          # FishBase, longueur-poids
	mature = age >= mature_age
	if mat and (male and age >= MALE_LOOK) != look_male:
		_apply_frames()
	_apply_scale()


func _apply_frames() -> void:
	look_male = male and age >= MALE_LOOK
	frames = tank.male_tex if look_male else tank.female_tex
	frame_by_sector = [0, 7, 2, 5, 4, 3, 6, 1] if look_male else [0, 7, 6, 5, 4, 3, 2, 1]
	foreshorten = look_male
	if mat:
		mat.set_shader_parameter("tex_size", Vector2(frames[0].get_width(), frames[0].get_height()))


func _apply_scale() -> void:
	# le sprite mâle représente ~3 cm à l'échelle 0,78 ; le sprite femelle ~5 cm à 1,25
	body_scale = 0.78 * length / 3.0 if look_male else 1.25 * length / 5.0


func setup_look(shadow_tex: Texture2D) -> void:
	look_male = male and age >= MALE_LOOK
	setup(tank.male_tex if look_male else tank.female_tex, shadow_tex)
	_apply_frames()
	_apply_scale()
	var g := genome
	mat.set_shader_parameter("tail_hue", 0.0 if g.red_tail() else (0.27 if g.green_tail() else 0.6))
	mat.set_shader_parameter("body_hue", 0.22 if g.snake_body() else 0.58)
	mat.set_shader_parameter("orange_amt", g.orange())
	mat.set_shader_parameter("snake_body", 1.0 if g.snake_body() else 0.0)
	mat.set_shader_parameter("snake_tail", 1.0 if g.snake_tail() else 0.0)
	mat.set_shader_parameter("var_spots", 1.0 if g.variegated() else 0.0)
	mat.set_shader_parameter("tuxedo", 1.0 if g.tuxedo() else 0.0)
	mat.set_shader_parameter("tail_scale", lerpf(0.8, 1.25, g.tail_len()))
	mat.set_shader_parameter("blond", 1.0 if g.blond() else 0.0)
	mat.set_shader_parameter("golden", 1.0 if g.golden() else 0.0)
	mat.set_shader_parameter("albino", 1.0 if g.albino() else 0.0)
	mat.set_shader_parameter("blue_base", 1.0 if g.blue() else 0.0)
	mat.set_shader_parameter("seed", seed_val)


func _process(delta: float) -> void:
	super._process(delta)
	if mat:
		# les couleurs du mâle apparaissent entre 5 et 7 semaines
		mat.set_shader_parameter("recolor", clampf((age - MALE_LOOK) / 14.0, 0.0, 1.0) if look_male else 0.0)
		mat.set_shader_parameter("gravid", gest_t / gest_len if pregnant else 0.0)


## Évolution pendant `hours` heures de jeu.
func live(hours: float, w: WaterSim) -> void:
	if dead:
		return
	var days := hours / 24.0
	var tf := pow(2.0, (w.temp - 25.0) / 10.0)   # le chaud accélère la vie (Aquarium Co-Op)
	_grow(days * tf)
	hunger = minf(hunger + hours / 24.0, 1.0)
	if not male and mature:
		# harcèlement : surtout quand les mâles sont en surnombre (Darden & Croft ; Jerry et al.)
		stress = lerpf(tank.harass_pressure(in_box), stress, exp(-hours * 0.693 / 6.0))
		stress_days = stress_days + days if stress > 0.7 else maxf(stress_days - days, 0.0)
	_health(hours, w)
	if dead:
		return
	if not male:
		_reproduce(days, tf)
	# vieillesse : 2 à 3 ans à 25 °C (choix de jeu pour la courbe)
	if age > 600.0 and randf() < (age - 600.0) / 400.0 * 0.02 * days:
		_die(w, "vieillesse")


func _health(hours: float, w: WaterSim) -> void:
	var harm := 0.0
	cause = ""
	var lc50 := LC50_NH3_MALE if male else LC50_NH3_FEMALE
	var h_nh3 := pow(w.nh3_free() / lc50, 2.0) / 96.0
	var h_no2 := maxf(w.no2_mg() - 0.1, 0.0) / 10.0 / 96.0 * (0.3 if w.nitrite_protected() else 1.0)
	var t := w.temp
	var h_t := pow(maxf(TEMP_OK.x - t, t - TEMP_OK.y) / 4.0, 2.0) / 48.0 if (t < TEMP_OK.x or t > TEMP_OK.y) else 0.0
	var p := w.ph()
	var h_ph := pow(maxf(PH_OK.x - p, p - PH_OK.y) / 0.5, 2.0) / 96.0 if (p < PH_OK.x or p > PH_OK.y) else 0.0
	var h_o2 := (2.0 - w.o2) / 2.0 / 12.0 if w.o2 < 2.0 else 0.0
	var h_food := 1.0 / 240.0 if hunger >= 1.0 else 0.0   # jeûne supporté une dizaine de jours (choix de jeu)
	var worst := 0.0
	for pair in [[h_nh3, "ammoniaque"], [h_no2, "nitrites"], [h_t, "température"], [h_ph, "pH"], [h_o2, "manque d'oxygène"], [h_food, "faim"]]:
		harm += pair[0]
		if pair[0] > worst and pair[0] > 0.0002:
			worst = pair[0]
			cause = pair[1]
	health = minf(health + hours * (maxf(1.0 - harm * 200.0, 0.0) / 48.0 - harm), 1.0)
	if stress_days > 2.0:
		health = minf(health, 0.8)       # choix de jeu : effet faible
		if cause == "":
			cause = "harcelée par les mâles"
	if health <= 0.0:
		_die(w, cause)
	vigor = clampf(health * 1.4, 0.25, 1.0)


func _die(w: WaterSim, why: String) -> void:
	health = 0.0
	dead = true
	cause = why
	pregnant = false
	w.add_waste(mass * 1000.0 * 0.25)   # le corps se décompose (choix de jeu)
	tank.on_death(self)


## Réserve de sperme, début et fin de gestation.
func _reproduce(days: float, tf: float) -> void:
	for s in sperm:
		s[1] *= exp(-days * 0.693 / SPERM_HALF_LIFE)
	sperm = sperm.filter(func(s): return s[1] > 0.02)
	if pregnant:
		gest_t += days
		if gest_t >= gest_len:
			pregnant = false
			tank.give_birth(self)
	elif mature and sperm.size() > 0:
		pregnant = true
		gest_t = 0.0
		gest_len = lerpf(GESTATION, 23.5, genome.wingei) / tf * (0.85 if sperm.size() >= 2 else 1.0)   # Evans & Magurran 2000 ; Endler 23-24 j


## Taille de la portée : 10 à 40 selon la femelle, plus avec plusieurs pères, moins si consanguine.
func brood_size() -> int:
	var w := genome.wingei                    # Endler : 5 à 25 petits (Seriously Fish)
	var n := lerpf(lerpf(10.0, 5.0, w), lerpf(40.0, 25.0, w), clampf((length / adult_len - 0.6) / 0.4, 0.0, 1.0)) * randf_range(0.7, 1.3)
	if sperm.size() >= 2:
		n *= 1.3
	n *= 1.0 - 0.1 * genome.inbreeding()
	if stress_days > 2.0:
		n *= 0.85
	return maxi(int(round(n)), 1)


## Père d'un alevin, tiré au hasard dans la réserve (pondéré par la quantité).
func pick_father() -> Array:
	var total := 0.0
	for s in sperm:
		total += s[1]
	var r := randf() * total
	for s in sperm:
		r -= s[1]
		if r <= 0.0:
			return s
	return sperm.back()


func receive(m: Guppy, amount: float, day: float) -> void:
	last_mate = day
	for s in sperm:
		if s[2] == m.id:
			s[1] += amount
			return
	sperm.append([m.genome, amount, m.id])


func think(delta: float) -> void:
	if dead:
		sigmoid = 0.0
		return
	harass = maxf(harass - delta * harass * 0.035, 0.0)
	if prey != null:
		_hunt(delta)
		return
	if burst > 0.0:
		return
	if chaser != null and _flee():
		return
	if court_t > 0.0:
		court_t -= delta
		sigmoid = minf(sigmoid + delta * 4.0, 1.0)
		if partner and not partner.dead:
			target = partner.pos + Vector3(-28.0 if partner.pos.x > pos.x else 28.0, 4.0, 0.0)
			speed_goal = 25.0
		if court_t <= 0.0:
			if partner and not partner.dead and pos.distance_to(partner.pos) < 60.0:
				tank.try_mate(self, partner, true)
			decide()
		return
	sigmoid = maxf(sigmoid - delta * 3.0, 0.0)
	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.15 if alarm > 0.0 else 0.4   # inquiet, il suit ses voisins de plus près (Bode et al.)
		var f = null
		# une femelle très harcelée ne va pas manger avec un mâle collé à elle (Magurran & Seghers)
		if hunger > 0.25 and not tank.night and not (harass > 0.3 and tank.male_near(self, 40.0)):
			f = tank.nearest_flake(pos, in_box, self)
		if f != null:
			schooling = false
			go_to_world(f, MAX_SPEED)
		elif partner and not partner.dead and pos.distance_to(partner.pos) < 45.0:
			if randf() < 0.5:
				court_t = randf_range(1.0, 2.2)     # parade en S
				pause_left = 0.0
			elif randf() < 0.05:
				tank.try_mate(self, partner, false)   # accouplement « en douce »
		elif schooling:
			_school()
	if tank.try_eat(self):
		# ration quotidienne : environ 3 % du poids (choix de jeu)
		hunger = maxf(hunger - FLAKE_MG / maxf(mass * 1000.0 * 0.03, 1.0), 0.0)


func decide() -> void:
	if tank == null or dead:
		super.decide()
		return
	partner = null
	schooling = false
	var water_h := bounds_max.y
	if tank.water.o2 < O2_GASP:
		wander(Vector3(bounds_min.x, water_h - 25.0, bounds_min.z), Vector3(bounds_max.x, water_h, bounds_max.z), CRUISE * 1.2)
	elif tank.night or health < 0.35:
		wander(bounds_min, Vector3(bounds_max.x, lerpf(bounds_min.y, water_h, 0.3), bounds_max.z), CRUISE * 0.35)
		if randf() < 0.5:
			pause_left = randf_range(3.0, 8.0)
	elif is_fry() and not in_box:
		# les alevins restent cachés près des plantes
		var c: Vector3 = tank.fry_spot()
		if c == Vector3.ZERO:
			wander(bounds_min, Vector3(bounds_max.x, water_h * 0.4, bounds_max.z), CRUISE * 0.6)
		else:
			wander(Vector3(c.x - 40.0, bounds_min.y, c.z - 40.0), Vector3(c.x + 40.0, minf(c.y, water_h * 0.4), c.z + 40.0), CRUISE * 0.6)
	elif male and mature and randf() < 0.45:
		partner = tank.nearest_female(self)
		if partner:
			go_to_world(partner.pos, CRUISE * 1.5)
		else:
			_shoal()
	else:
		_shoal()
	_keep_out()


func _keep_out() -> void:
	if not in_box and tank:
		target = tank.keep_out(target)


func _shoal() -> void:
	var lo := Vector3(bounds_min.x, lerpf(bounds_min.y, bounds_max.y, 0.4), bounds_min.z)
	wander(lo, bounds_max, CRUISE)
	roam = target
	schooling = not in_box
	if schooling:
		_school()


## Banc par voisins (Couzin ; Herbert-Read) : il ne voit que ses 6 voisins les plus proches.
## Attraction vers leur centre s'il est loin, alignement sur leur cap, vitesse réglée sur la
## distance au plus proche. Agité, il serre le banc. Coefficients : choix de jeu.
func _school() -> void:
	var L := 36.0 * body_scale
	var tight := 0.7 if alarm > 0.0 else 1.0
	if pos.distance_to(roam) < 40.0:
		roam = Vector3(randf_range(bounds_min.x, bounds_max.x), randf_range(lerpf(bounds_min.y, bounds_max.y, 0.4), bounds_max.y), randf_range(bounds_min.z, bounds_max.z))
	var dir := (roam - pos).normalized() * 0.5
	var spd := CRUISE
	var nb: Array = tank.neighbours(self)
	if nb.is_empty():
		var o = tank.nearest_mate(self)     # isolé : il rejoint le congénère le plus proche
		if o != null:
			dir += (o.pos - pos).normalized() * 1.2
			spd = CRUISE * 1.3
	else:
		var c := Vector3.ZERO
		var h := Vector2.ZERO
		var nn := 1e9
		for o in nb:
			c += o.pos
			h += Vector2(cos(o.yaw), sin(o.yaw))
			nn = minf(nn, pos.distance_to(o.pos))
		c /= nb.size()
		var to_c := c - pos
		var d := to_c.length()
		if d > 3.0 * L * tight:
			dir += to_c / d * clampf((d - 3.0 * L * tight) / (3.0 * L), 0.0, 1.5)
		if h.length() > 0.1:
			h = h.normalized()
			dir += Vector3(h.x, 0.0, h.y) * 0.6
		spd = CRUISE * (1.35 if nn > 3.0 * L * tight else (0.7 if nn < 1.5 * L else 1.0))
	if not male and harass > 0.2:
		var m = tank.nearest_male(self)     # elle s'écarte du mâle qui la poursuit (Darden & Croft)
		if m != null and pos.distance_to(m.pos) < 120.0:
			dir += (pos - m.pos).normalized() * harass * 1.5
	if alarm > 0.0:
		spd *= 1.3
	if dir.length() < 0.01:
		return
	target = tank.keep_out((pos + dir.normalized() * 90.0).clamp(bounds_min, bounds_max))
	speed_goal = spd
	if alarm <= 0.0 and randf() < 0.02:
		pause_left = randf_range(0.8, 2.5)


## Poursuite d'un alevin : il abandonne au bout de 6 s ou si l'alevin se cache.
func hunt(f: Guppy) -> void:
	prey = f
	hunt_t = 6.0
	f.chaser = self
	f.fleeing = false
	court_t = 0.0
	schooling = false


func _hunt(delta: float) -> void:
	hunt_t -= delta
	if not is_instance_valid(prey) or prey.dead or hunt_t <= 0.0 or tank.hidden(prey):
		_end_hunt()
		return
	go_to_world(prey.pos, MAX_SPEED * 1.15)
	if burst <= 0.0 and hunt_t > 0.5 and pos.distance_to(prey.pos) < 90.0 and randf() < delta * 2.0:
		burst = 0.35                        # attaque éclair
	if pos.distance_to(prey.pos) < 18.0 * (body_scale + prey.body_scale) + 4.0:   # au contact (l'écartement empêche d'aller plus près)
		tank.fry_caught(self, prey)
		_end_hunt()


func _end_hunt() -> void:
	if is_instance_valid(prey) and prey.chaser == self:
		prey.chaser = null
		prey.fleeing = false
	prey = null
	decide()


## L'alevin voit le chasseur à 70 px et file vers la cachette la plus proche.
func _flee() -> bool:
	if not is_instance_valid(chaser) or chaser.dead or chaser.prey != self:
		chaser = null
		fleeing = false
		return false
	if not fleeing and pos.distance_to(chaser.pos) < 70.0:
		fleeing = true
		burst = 0.3
	if fleeing:
		var r: Array = tank.refuge(pos)
		if r[1] > 0.0:                      # un alevin nage moins vite qu'un adulte (choix de jeu : 70 %)
			go_to_world(r[0], MAX_SPEED * 0.7)
		else:                               # aucune cachette : il file droit devant le chasseur
			go_to_world(pos + (pos - chaser.pos).normalized() * 120.0, MAX_SPEED * 0.7)
	return fleeing


func is_fry() -> bool:
	return age < FRY_DAYS


func age_text() -> String:
	if age < 30.0:
		return "%d jours" % int(age)
	return "%d mois" % int(age / 30.0)


func describe() -> String:
	var grown := mature or (male and age >= MALE_LOOK)
	var s := ("Mâle" if male else "Femelle") if grown else "Alevin"
	s += " n°%d · %s · %.1f cm" % [id, age_text(), length]
	if genome.wingei >= 0.95:
		s += " · Endler"
	elif genome.wingei > 0.05:
		s += " · hybride guppy × Endler (%d %% Endler)" % roundi(genome.wingei * 100.0)
	if dead:
		return s + " — mort (" + cause + ")"
	s += " · santé %d %% · faim %d %%" % [round(health * 100), round(hunger * 100)]
	if cause != "":
		s += " · souffre : " + cause
	if not male and stress > 0.5:
		s += " · harcelée (trop de mâles)"
	if pregnant:
		s += "\nGestante : jour %d sur %d" % [int(gest_t), int(gest_len)]
	elif not male and mature and sperm.size() == 0:
		s += "\nPas encore fécondée"
	if grown:
		s += "\n" + genome.describe()
	s += "\n" + ("Fondateur" if generation == 0 else "Génération %d · mère n°%d · père n°%d" % [generation, mother_id, father_id])
	return s
