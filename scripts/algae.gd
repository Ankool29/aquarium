class_name Algae
extends RefCounted
## Algues du bac (étape 6), trois populations en mg de matière sèche :
## diatomées (brunes, bac neuf, silicates, lumière faible), algues vertes en film (lumière, nutriments,
## plantes peu compétitives), filamenteuses (lumière forte, nutriments, plantes freinées par le CO2).
## Sources : docs/RECHERCHE_INVERTEBRES_ALGUES.md. Vitesses : choix de jeu.

const CAP := 3000.0              # mg : bac entièrement colonisé
const TAP_SI := 10.0             # silicates de l'eau du robinet, mg/L (choix de jeu)
const SPORES := 2.0              # mg/jour : les spores arrivent toujours
const N_FRAC := 0.05
const P_FRAC := 0.007

var diatoms := 60.0
var green := 5.0
var hair := 0.0
var silica := TAP_SI
var biofilm := 40.0              # mg : film bactérien sur toutes les surfaces, nourriture de base des brouteurs
const BIOFILM_RATE := 40.0       # mg/jour (choix de jeu)
const BIOFILM_CAP := 100.0
const GRAZE := {"biofilm": 1.0, "diatoms": 0.3, "green": 0.2, "hair": 0.06}   # part raclée /g/jour
const SNAIL_X := {"biofilm": 1.0, "diatoms": 3.0, "green": 3.0, "hair": 0.2}   # le planorbe racle le film, pas les filaments
const REFUGE := 15.0             # mg d'algues que les brouteurs n'atteignent pas (recoins)


func grow(dt: float, w: WaterSim, par: float, plant_vigor: float) -> void:
	biofilm = minf(biofilm + BIOFILM_RATE * dt, BIOFILM_CAP)
	var fl := par / (par + 80.0) if w.lights else 0.0
	var n := w.no3_mg() + w.nh4_total()
	var f_n := n / (n + 2.0)
	var f_p := w.po4 / (w.po4 + 0.05)
	var f_co2 := clampf((w.co2 / (w.co2 + 6.0)) / 0.833, 0.0, 1.0)
	var f_si := silica / (silica + 2.0)
	# diatomées : silicates d'un bac neuf, préfèrent la lumière faible (Tankflare)
	var r_d := 0.9 * f_si * (1.0 - 0.5 * fl) * (1.0 if w.lights else 0.0)
	# vertes : lumière + nutriments, freinées par des plantes vigoureuses (Buce Plant)
	var r_g := 0.7 * fl * f_n * f_p * (1.0 - 0.7 * plant_vigor)
	# filamenteuses : lumière forte, nutriments, plantes bridées par le manque de CO2 (Buce Plant, Hidden Reef)
	var strong := clampf((par - 100.0) / 100.0, 0.0, 1.0)
	var r_h := 0.9 * fl * strong * f_n * f_p * (1.0 - 0.8 * f_co2) * (1.0 - 0.5 * plant_vigor)
	var before := diatoms + green + hair
	var total := before
	diatoms += (r_d * diatoms * (1.0 - total / CAP) - 0.03 * diatoms) * dt + SPORES * dt * 0.3
	green += (r_g * green * (1.0 - total / CAP) - 0.03 * green) * dt + SPORES * dt * 0.3
	hair += (r_h * hair * (1.0 - total / CAP) - 0.03 * hair) * dt + SPORES * dt * 0.3 * strong
	diatoms = maxf(diatoms, 0.0)
	green = maxf(green, 0.0)
	hair = maxf(hair, 0.0)
	var grown := maxf(diatoms + green + hair - before, 0.0)
	silica = maxf(silica - r_d * diatoms * dt * 0.5 / w.volume, 0.0)   # les frustules consomment la silice
	if grown > 0.0:
		w.plant_uptake(grown * N_FRAC, grown * P_FRAC, 0.0, 0.0)
		if w.lights:
			w.plant_o2 += grown * 1.07
			w.plant_co2 += grown * 1.47
	w.add_waste(0.03 * before * dt * 0.5)


## Broutage par un animal de `grams` g pendant `days` jours : renvoie ce qu'il a mangé (mg).
## Le biofilm d'abord ; un brouteur ne racle qu'une petite part des algues par jour (choix de jeu),
## et à peine les filamenteuses.
func graze(amount: float, grams: float, days: float, snail: bool) -> float:
	var got := 0.0
	for k in GRAZE:
		var avail: float = get(k)
		var reach := (avail - REFUGE) * (1.0 if k == "biofilm" else minf(GRAZE[k] * (SNAIL_X[k] if snail else 1.0) * grams * days, 0.5))
		var take := clampf(minf(reach, amount - got), 0.0, avail)
		set(k, avail - take)
		got += take
		if got >= amount:
			break
	return got


func change_water(frac: float) -> void:
	silica = silica * (1.0 - frac) + TAP_SI * frac


## Nettoyer la vitre : environ la moitié des diatomées et du film y poussent.
func clean_glass() -> void:
	diatoms *= 0.55
	green *= 0.5


func remove_hair() -> void:
	hair *= 0.3


func glass_cover() -> float:
	return clampf((diatoms + green) * 0.5 / (CAP * 0.35), 0.0, 1.0)


func hair_cover() -> float:
	return clampf(hair / (CAP * 0.25), 0.0, 1.0)
