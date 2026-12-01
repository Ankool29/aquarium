class_name WaterSim
extends RefCounted
## Chimie de l'eau du bac par bilans (étape 1). Chiffres : docs/RECHERCHE_EAU.md.
## Azote suivi en mg/L de N ; le temps en jours.

# Eau du robinet
const TAP_KH := 6.0
const TAP_GH := 8.0
const TAP_NO3_N := 10.0 / 4.43
const TAP_CL := 20.0
const AIR_CO2 := 0.6            # mg/L à l'équilibre avec l'air

# Bactéries (capacité exprimée en mg de N traités par jour)
const MU_AOB := 0.64            # croissance max /jour (génération ~26 h)
const MU_NOB := 0.35            # (génération ~48 h, Nitrobacter 13-43 h en culture pure)
const DECAY := 0.08             # mortalité /jour (déclin sans nourriture)
const KS_AOB := 0.5             # demi-saturation, mg N/L (plafond vers 2,5-4 mg/L)
const KS_NOB := 0.3
const CAP_PER_M2 := 250.0       # mg N/m²/jour (0,24-0,27 g N/m²/j)
const SEED_START := 1.0         # bactéries présentes dans un bac neuf
const SEED_MATURE := 120.0      # apport d'une masse filtrante mûre

# Stœchiométrie de la nitrification, par mg de N oxydé
const O2_AOB := 3.43
const O2_NOB := 1.14
const ALK_PER_N := 7.14         # mg CaCO3
const CO2_PER_N := 6.29         # CO2 libéré par l'alcalinité consommée
const CACO3_PER_DEG := 17.85

# Charge fictive (choix de jeu à régler)
const ENDO_TAN := 0.036         # mg N par g de poisson et par jour
const FOOD_TAN := 0.035         # part du poids de nourriture mangée en TAN
const FOOD_N := 0.064           # azote de la nourriture non mangée (40 % de protéines)
const EAT_MAX := 0.03           # ration max mangée par jour, fraction de la biomasse
const DECOMP := 0.3             # décomposition des restes /jour
const RESP_O2 := 7.2            # mg O2 par g de poisson et par jour
const MICROBE_CO2 := 3.0        # mg/L/jour de CO2 de fond (biofilm) : ~2 mg/L à l'équilibre, comme un bac non injecté (2Hr Aquarist)

var volume := 60.0              # L
var temp := 25.0                # °C (réglée par le chauffage)
var flow := 1.0                 # brassage relatif
var filter_area := 1.0          # m² de support
var acid := 0.0                 # décalage acide (sol technique, bois : plus tard)

var tan := 0.0
var no2 := 0.0
var no3 := TAP_NO3_N
var o2 := 8.3
var co2 := AIR_CO2
var kh := TAP_KH
var gh := TAP_GH
var cl := TAP_CL
var aob := SEED_START
var nob := SEED_START
var biomass := 0.0              # g de poissons fictifs
var waste := 0.0                # mg de nourriture non mangée
var day := 0.0


func reset() -> void:
	tan = 0.0; no2 = 0.0; no3 = TAP_NO3_N; o2 = o2_sat(); co2 = AIR_CO2
	kh = TAP_KH; gh = TAP_GH; cl = TAP_CL
	aob = SEED_START; nob = SEED_START; waste = 0.0; day = 0.0


func o2_sat() -> float:
	var t := temp
	return 14.62 - 0.3898 * t + 0.006969 * t * t - 0.00005897 * t * t * t


func ph() -> float:
	var p := 7.0 - log(maxf(co2, 0.05) / (3.0 * maxf(kh, 0.05))) / log(10.0) - acid
	return clampf(p, 4.5, 9.0)


## Part toxique (NH3) de l'ammoniaque totale, Emerson et al. 1975.
func nh3_fraction() -> float:
	var pka := 0.09018 + 2729.92 / (temp + 273.15)
	return 1.0 / (pow(10.0, pka - ph()) + 1.0)


func capacity() -> float:
	return CAP_PER_M2 * filter_area


func step(dt: float) -> void:
	var v := volume
	var f_t := pow(1.07, temp - 25.0)
	var o2x := maxf(o2 - 0.5, 0.0)
	var f_o2 := o2x / (0.5 + o2x)
	var f_kh := minf(kh / 0.5, 1.0)  # sans carbonates, la nitrification cale

	var r_a := minf(aob * tan / (KS_AOB + tan) * f_t * f_o2 * f_kh, tan * v / dt)
	var r_n := minf(nob * no2 / (KS_NOB + no2) * f_t * f_o2, (no2 * v + r_a * dt) / dt)

	var excr := biomass * ENDO_TAN
	var dec := DECOMP * waste
	waste -= dec * dt

	tan += (excr + dec * FOOD_N - r_a) * dt / v
	no2 += (r_a - r_n) * dt / v
	no3 += r_n * dt / v
	tan = maxf(tan, 0.0); no2 = maxf(no2, 0.0)
	kh = maxf(kh - ALK_PER_N * r_a * dt / v / CACO3_PER_DEG, 0.0)

	var cap := capacity()
	aob = maxf(aob + (MU_AOB * r_a * (1.0 - aob / cap) - DECAY * aob) * dt, 0.05)
	nob = maxf(nob + (MU_NOB * r_n * (1.0 - nob / cap) - DECAY * nob) * dt, 0.05)

	var resp := biomass * RESP_O2
	var ka := 8.0 * flow
	o2 += (ka * (o2_sat() - o2) - (resp + O2_AOB * r_a + O2_NOB * r_n + dec * 0.5) / v) * dt
	o2 = maxf(o2, 0.0)
	co2 += (2.0 * flow * (AIR_CO2 - co2) + MICROBE_CO2 + (resp * 1.1 + CO2_PER_N * r_a) / v) * dt
	co2 = maxf(co2, 0.05)
	day += dt


# --- Actions du joueur -------------------------------------------------------

func feed(grams: float) -> void:
	var mg := grams * 1000.0
	var eaten := minf(mg, biomass * EAT_MAX * 1000.0)
	tan += FOOD_TAN * eaten / volume
	waste += mg - eaten


## Nourriture effectivement mangée par les poissons (mg).
func eat(mg: float) -> void:
	tan += FOOD_TAN * mg / volume


## Restes ou cadavre qui vont se décomposer (mg de matière).
func add_waste(mg: float) -> void:
	waste += mg


func add_ammonia(mg_n_per_l: float) -> void:
	tan += mg_n_per_l


func change_water(frac: float) -> void:
	var k := 1.0 - frac
	tan *= k; no2 *= k
	no3 = no3 * k + TAP_NO3_N * frac
	kh = kh * k + TAP_KH * frac
	gh = gh * k + TAP_GH * frac
	cl = cl * k + TAP_CL * frac
	co2 = co2 * k + 5.7 * frac  # l'eau du robinet arrive chargée en CO2 (pH 7,5)


func seed_mature_media() -> void:
	aob = minf(aob + SEED_MATURE, capacity())
	nob = minf(nob + SEED_MATURE, capacity())


func add_salt(grams: float) -> void:
	cl += grams * 1000.0 * 0.607 / volume


# --- Valeurs affichées (comme les tests d'aquariophilie) ---------------------

func nh4_total() -> float: return tan * 1.29
func nh3_free() -> float: return tan * nh3_fraction() * 1.21
func no2_mg() -> float: return no2 * 3.29
func no3_mg() -> float: return no3 * 4.43
func nitrite_protected() -> bool: return cl >= 6.0 * no2_mg()
