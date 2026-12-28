class_name Cory
extends Fish
## Corydoras bronze (étape 8) : poisson de fond grégaire qui fouille le sable et mange les restes.
## Ponte déclenchée par un grand changement d'eau ; œufs collés sur la vitre (gérés par le bac).
## Chiffres : docs/RECHERCHE_ESPECES_1.md.

const BIRTH_LEN := 0.5            # cm (choix de jeu)
const GROWTH_K := 0.012           # /jour : adulte vers 8 mois (choix de jeu)
const MATURE_AGE := 240.0         # jours (choix de jeu)
const SPAWN_GAP := 10.0           # jours entre deux pontes (Springer 2014 : 10,4 j)
const TEMP_OK := Vector2(22.0, 29.0)
const PX_PER_CM := 22.0
const BODY_PX := 80.0             # longueur du corps dans le sprite de 96 px

var id := 0
var tank
var age := 0.0
var length := BIRTH_LEN
var adult_len := 6.5
var male := false
var mature := false
var health := 1.0
var hunger := 0.3
var mass := 0.01
var cause := ""
var spawn_cd := 0.0
var think_t := randf() * 0.5
var surface_t := 0.0
var sand_ms := -99999


func init(age_days: float, is_male: bool) -> void:
	male = is_male
	adult_len = randf_range(5.5, 6.2) if male else randf_range(6.3, 7.0)   # mâles plus petits
	bounds_min.y = 8.0
	frame_by_sector = [0, 1, 2, 3, 4, 5, 6, 7]
	foreshorten = false
	_grow(age_days)


func _grow(days: float) -> void:
	age += days
	length = adult_len - (adult_len - BIRTH_LEN) * exp(-GROWTH_K * age)
	mass = 0.012 * pow(length, 3.0)              # g : ~3 g adulte (choix de jeu)
	mature = age >= MATURE_AGE
	body_scale = length * PX_PER_CM / BODY_PX


func is_fry() -> bool:
	return age < 30.0


## Cerveau : fouille le sable en groupe, remonte parfois respirer en surface.
func think(delta: float) -> void:
	if dead or tank == null:
		return
	if burst > 0.0:
		return
	think_t -= delta
	if think_t > 0.0:
		return
	think_t = 0.2 if alarm > 0.0 else 0.5
	if surface_t > 0.0:
		surface_t -= 0.5
	elif randf() < 0.004:
		# petit aller-retour à la surface pour avaler de l'air (Tankflare)
		surface_t = 2.5
		go_to_world(Vector3(pos.x, bounds_max.y, pos.z), MAX_SPEED)


func decide() -> void:
	if tank == null or dead:
		super.decide()
		return
	if surface_t > 0.0:
		return
	var f = tank.nearest_flake(pos, false) if hunger > 0.2 else null
	if f != null and f.y < 30.0:
		go_to_world(Vector3(f.x, 8.0, f.z), CRUISE)
		return
	# un point de sable, près de ses voisins (ou du Corydoras le plus proche s'il est isolé)
	var c: Vector3 = tank.flock_center(self, tank.corys)
	var t := Vector3(randf_range(bounds_min.x, bounds_max.x), randf_range(8.0, 22.0), randf_range(bounds_min.z, bounds_max.z))
	target = t.lerp(Vector3(c.x, t.y, c.z), 0.8 if alarm > 0.0 else 0.5).clamp(bounds_min, bounds_max)
	speed_goal = randf_range(CRUISE * 0.4, CRUISE * 0.9)
	if randf() < 0.6:
		pause_left = 0.0
	if not tank.night and randf() < 0.5:
		pause_left = randf_range(1.5, 5.0)        # fouille le sable avec ses barbillons
	target = tank.keep_out(target)


## Nuage de sable quand il se pose pour fouiller (au plus un toutes les 2 s).
func _process(delta: float) -> void:
	var was := pause_left > 0.0
	super._process(delta)
	if not was and pause_left > 0.0 and pos.y < 25.0 and not dead and tank and Time.get_ticks_msec() - sand_ms > 2000:
		sand_ms = Time.get_ticks_msec()
		tank.vfx("sable", Vector3(pos.x, 0.0, pos.z))


## Frayeur : il file et plonge au ras du sable.
func startle(from: Vector3, k: float) -> void:
	super.startle(from, k)
	surface_t = 0.0
	target.y = 8.0


func live(hours: float, w: WaterSim) -> void:
	if dead:
		return
	var days := hours / 24.0
	var tf := pow(2.0, (w.temp - 25.0) / 10.0)
	_grow(days * tf)
	hunger = minf(hunger + days, 1.0)
	if hunger > 0.1:
		# fouilleur : paillettes tombées et restes, pas les algues
		var got: float = tank.scavenge(mass * 1000.0 * 0.02 * days * 2.0)
		hunger = maxf(hunger - got / maxf(mass * 1000.0 * 0.02, 0.05), 0.0)
	_health(hours, w)
	if dead:
		return
	spawn_cd = maxf(spawn_cd - days, 0.0)
	if not male and mature and spawn_cd <= 0.0 and hunger < 0.4 and tank.cory_spawn_ready(self):
		spawn_cd = SPAWN_GAP
		var n := int(lerpf(100.0, 200.0, clampf((length - 6.0) / 1.0, 0.0, 1.0)) * randf_range(0.8, 1.1))
		tank.cory_spawn(self, n)
	# vieillesse : 5 à 10 ans et plus (Chewy) ; choix de jeu : après 6 ans
	if age > 2200.0 and randf() < 0.002 * days:
		_die(w, "vieillesse")


func _health(hours: float, w: WaterSim) -> void:
	var harm := 0.0
	cause = ""
	harm += pow(w.nh3_free() / 1.0, 2.0) / 96.0       # même ordre que le guppy (choix de jeu)
	if harm > 0.0002:
		cause = "ammoniaque"
	var no2 := maxf(w.no2_mg() - 0.5, 0.0) / 10.0 / 96.0
	if no2 > harm:
		cause = "nitrites"
	harm += no2
	if w.temp < TEMP_OK.x or w.temp > TEMP_OK.y:
		harm += pow(maxf(TEMP_OK.x - w.temp, w.temp - TEMP_OK.y) / 4.0, 2.0) / 48.0
		cause = "température"
	if w.o2 < 2.0:
		harm += (2.0 - w.o2) / 48.0
		cause = "oxygène"
	if hunger >= 1.0:
		harm += 1.0 / 240.0
		cause = "faim"
	health = minf(health + hours * (maxf(1.0 - harm * 200.0, 0.0) / 48.0 - harm), 1.0)
	# grégaire : seul ou presque, il reste stressé (choix de jeu sur « au moins 6 »)
	if tank.cory_count() < 3:
		health = minf(health, 0.7)
		if cause == "":
			cause = "trop seul (au moins 6)"
	if health <= 0.0:
		_die(w, cause)


func _die(w: WaterSim, why: String) -> void:
	dead = true
	health = 0.0
	cause = why
	w.add_waste(mass * 1000.0 * 0.25)
	tank.on_cory_death(self)


func describe() -> String:
	var s := "Corydoras " + (("mâle" if male else "femelle") if mature else "jeune")
	s += " n°%d · %d jours · %.1f cm" % [id, int(age), length]
	if dead:
		return s + " — mort (" + cause + ")"
	s += " · santé %d %% · faim %d %%" % [round(health * 100), round(hunger * 100)]
	if cause != "":
		s += " · souffre : " + cause
	if not male and mature:
		s += "\nPond après un grand changement d'eau" + ("" if spawn_cd <= 0.0 else " (repos %d j)" % ceili(spawn_cd))
	return s
