class_name Guppy
extends Fish
## Cerveau du guppy (étape 3) : besoins simples et choix d'action par priorités.
## Chiffres : docs/RECHERCHE_GUPPY.md. Le temps physiologique est en heures de jeu.

const MALE_LEN := 3.0            # cm
const FEMALE_LEN := 5.0
const LC50_NH3_MALE := 1.03      # mg/L NH3, 96 h (Forneck et al. 2023)
const LC50_NH3_FEMALE := 1.34
const TEMP_OK := Vector2(22.0, 28.0)
const PH_OK := Vector2(6.8, 8.4)
const O2_GASP := 3.0             # choix de jeu
const FLAKE_MG := 15.0

var male := true
var hunger := 0.3                # 0 = rassasié, 1 = affamé
var health := 1.0
var cause := ""                  # ce qui fait souffrir le poisson, pour l'affichage
var tank                         # la scène du bac (eau, nourriture, autres poissons, nuit)
var think_t := 0.0
var court_t := 0.0               # durée restante de parade
var partner: Guppy
var mass := 0.4                  # g


func init(is_male: bool) -> void:
	male = is_male
	var length := MALE_LEN if male else FEMALE_LEN
	mass = 0.0129 * pow(length, 3.14)          # FishBase, longueur-poids
	body_scale = 0.78 if male else 1.25   # le sprite femelle occupe moins sa toile : ~5 cm contre ~3 cm
	if not male:
		frame_by_sector = [0, 7, 6, 5, 4, 3, 2, 1]  # vues de face / de dos inversées chez la femelle


## Évolution des besoins et de la santé pendant `hours` heures de jeu.
func live(hours: float, w: WaterSim) -> void:
	if dead:
		return
	hunger = minf(hunger + hours / 24.0, 1.0)
	var harm := 0.0
	cause = ""
	var lc50 := LC50_NH3_MALE if male else LC50_NH3_FEMALE
	var nh3 := w.nh3_free()
	var h_nh3 := pow(nh3 / lc50, 2.0) / 96.0
	var no2 := w.no2_mg()
	var h_no2 := maxf(no2 - 0.1, 0.0) / 10.0 / 96.0 * (0.3 if w.nitrite_protected() else 1.0)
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
	# guérison lente en bonne eau, gênée puis dépassée par les nuisances
	health = minf(health + hours * (maxf(1.0 - harm * 200.0, 0.0) / 48.0 - harm), 1.0)
	if health <= 0.0:
		health = 0.0
		dead = true
		w.add_waste(mass * 1000.0 * 0.25)   # le corps se décompose (choix de jeu)
	vigor = clampf(health * 1.4, 0.25, 1.0)


func think(delta: float) -> void:
	if dead:
		sigmoid = 0.0
		return
	# parade en cours : le mâle reste près de la femelle, courbé en S
	if court_t > 0.0:
		court_t -= delta
		sigmoid = minf(sigmoid + delta * 4.0, 1.0)
		if partner and not partner.dead:
			target = partner.pos + Vector3(-28.0 if partner.pos.x > pos.x else 28.0, 4.0, 0.0)
			speed_goal = 25.0
		if court_t <= 0.0:
			decide()
		return
	sigmoid = maxf(sigmoid - delta * 3.0, 0.0)
	think_t -= delta
	# nourriture : on la repère vite
	if think_t <= 0.0:
		think_t = 0.4
		var f = tank.nearest_flake(pos) if hunger > 0.25 and not tank.night else null
		if f != null:
			go_to_world(f, MAX_SPEED)
		# un mâle qui suit une femelle parade quand il est assez près
		elif partner and not partner.dead and pos.distance_to(partner.pos) < 45.0 and randf() < 0.5:
			court_t = randf_range(1.0, 2.2)
			pause_left = 0.0
	if tank.try_eat(self):
		# ration quotidienne : environ 3 % du poids (choix de jeu, cohérent avec le banc d'essai)
		hunger = maxf(hunger - FLAKE_MG / (mass * 1000.0 * 0.03), 0.0)


func decide() -> void:
	if tank == null or dead:
		super.decide()
		return
	partner = null
	var water_h := bounds_max.y
	if tank.water.o2 < O2_GASP:
		# il manque d'oxygène : il monte respirer en surface
		wander(Vector3(bounds_min.x, water_h - 25.0, bounds_min.z), Vector3(bounds_max.x, water_h, bounds_max.z), CRUISE * 1.2)
	elif tank.night or health < 0.35:
		# repos la nuit, ou poisson malade : près du fond, lentement
		wander(Vector3(bounds_min.x, 15.0, bounds_min.z), Vector3(bounds_max.x, water_h * 0.3, bounds_max.z), CRUISE * 0.35)
		if randf() < 0.5:
			pause_left = randf_range(3.0, 8.0)
	elif male and randf() < 0.45:
		# les mâles poursuivent les femelles en continu
		partner = tank.nearest_female(self)
		if partner:
			go_to_world(partner.pos, CRUISE * 1.5)
		else:
			_shoal()
	else:
		_shoal()


## Nage en groupe lâche, dans le haut et le milieu de l'eau.
func _shoal() -> void:
	var lo := Vector3(bounds_min.x, bounds_max.y * 0.4, bounds_min.z)
	wander(lo, bounds_max, CRUISE)
	var c: Vector3 = tank.school_center(self)
	target = target.lerp(c, 0.35).clamp(bounds_min, bounds_max)


func describe() -> String:
	var s := "Mâle" if male else "Femelle"
	if dead:
		return s + " — mort"
	var t := "%s · santé %d %% · faim %d %%" % [s, round(health * 100), round(hunger * 100)]
	if cause != "":
		t += " · souffre : " + cause
	return t
