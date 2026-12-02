class_name Economy
extends RefCounted
## Argent, boutique, prix de vente et tests de l'eau (étape 7). Tous les prix sont des choix de jeu.

const START_MONEY := 50.0
const START_STOCK := {"repas": 30, "engrais": 5, "bandelettes": 5, "gouttes": 0}
const START_OWNED := {"lampe_forte": false, "co2": false, "distributeur": false, "pondoir": false}

## Boutique : [id, nom, prix, catégorie, quantité]
const ITEMS := [
	["repas", "Nourriture\n100 repas", 4.0, "stock", 100],
	["engrais", "Engrais\n10 doses", 5.0, "stock", 10],
	["bandelettes", "Bandelettes\n25 tests", 6.0, "stock", 25],
	["gouttes", "Tests en gouttes\n10 mesures", 8.0, "stock", 10],
	["crevettes", "5 crevettes\nNeocaridina", 6.0, "animal", 5],
	["planorbes", "2 planorbes", 2.0, "animal", 2],
	["bouture", "Bouture\nde Rotala", 2.0, "animal", 1],
	["lampe_forte", "Lampe forte", 25.0, "gear", 1],
	["co2", "Kit CO2", 30.0, "gear", 1],
	["distributeur", "Distributeur\nautomatique", 15.0, "gear", 1],
	["pondoir", "Pondoir", 10.0, "gear", 1],
]

## Couples de guppys de souche : [nom, prix, mâle (X, Y, récessifs), femelle (X, récessifs)]
const STRAINS := [
	["Snakeskin vert", 8.0, [["Grt"], ["Ssb", "Sst"], []], [["Grt"], []]],
	["Tuxedo queue rouge", 8.0, [[], ["Rdt", "Bcp"], []], [["Rdt", "Bcp"], []]],
	["Bleu tacheté", 7.0, [[], ["Var"], []], [["Var"], []]],
	["Blond queue rouge", 9.0, [[], ["Rdt"], ["b"]], [["Rdt"], ["b"]]],
	["Doré tacheté", 9.0, [[], ["Var"], ["g"]], [["Var"], ["g"]]],
	["Bleu (r)", 10.0, [[], ["Grt"], ["r"]], [["Grt"], ["r"]]],
	["Albinos queue rouge", 12.0, [[], ["Rdt"], ["a"]], [["Rdt"], ["a"]]],
]

## Paliers d'une bandelette du commerce : on lit la case la plus proche.
const STRIP := {
	"pH": [6.0, 6.4, 6.8, 7.2, 7.6, 8.0, 8.4],
	"KH": [0.0, 3.0, 6.0, 10.0, 15.0, 20.0],
	"GH": [0.0, 4.0, 7.0, 14.0, 21.0],
	"NO2": [0.0, 0.5, 1.0, 3.0, 5.0, 10.0],
	"NO3": [0.0, 10.0, 25.0, 50.0, 100.0, 250.0],
}


static func euros(v: float) -> String:
	return ("%.2f €" % v).replace(".", ",")


static func _pad(v: float, pads: Array) -> float:
	var best: float = pads[0]
	for p in pads:
		if absf(p - v) < absf(best - v):
			best = p
	return best


static func strip_text(w: WaterSim) -> String:
	return "pH ≈ %.1f · KH ≈ %d · GH ≈ %d · NO2 ≈ %s · NO3 ≈ %d" % [
		_pad(w.ph(), STRIP.pH), int(_pad(w.kh, STRIP.KH)), int(_pad(w.gh, STRIP.GH)),
		str(_pad(w.no2_mg(), STRIP.NO2)), int(_pad(w.no3_mg(), STRIP.NO3))]


static func drop_text(w: WaterSim, what: String) -> String:
	match what:
		"NH3":
			return "Ammonium total %.2f mg/L (dont NH3 toxique %.3f)" % [w.nh4_total(), w.nh3_free()]
		"NO2":
			return "Nitrites %.2f mg/L" % w.no2_mg()
		"NO3":
			return "Nitrates %.0f mg/L" % w.no3_mg()
		"pH":
			return "pH %.1f" % w.ph()
		"PO4":
			return "Phosphates %.2f mg/L" % w.po4
	return ""


## Prix de rachat d'un guppy par la boutique.
## Mâle : queue, motifs (plus rares dans le bac = plus chers), fond de couleur ; femelle : taille.
## Décote pour la santé et la consanguinité. Entre 0,50 € et ~8 €.
static func guppy_price(f: Guppy, fishes: Array) -> float:
	if f.dead or not f.mature or f.is_fry():
		return 0.0
	var g := f.genome
	var p := 0.0
	if f.male:
		p = 1.0 + 1.5 * g.tail_len()
		var traits := _traits(g)
		for t in traits:
			var same := 0
			var males := 0
			for o in fishes:
				if o.male and o.mature and not o.dead:
					males += 1
					if t in _traits(o.genome):
						same += 1
			p += 0.4 + 1.6 * (1.0 - float(same) / maxf(males, 1.0))
	else:
		p = 0.8 + 0.6 * clampf((f.length - 3.5) / 2.0, 0.0, 1.0)
		for t in ["blond", "doré", "albinos", "bleu"]:
			if t in _traits(g):
				p += 0.8
	p *= clampf(f.health, 0.3, 1.0) * (1.0 - 0.12 * g.inbreeding())
	return clampf(snappedf(p, 0.1), 0.5, 8.0)


static func _traits(g: Genome) -> Array:
	var t := []
	if g.snake_body(): t.append("snakeskin")
	if g.red_tail(): t.append("queue rouge")
	if g.green_tail(): t.append("queue verte")
	if g.variegated(): t.append("taches")
	if g.tuxedo(): t.append("tuxedo")
	if g.blond(): t.append("blond")
	if g.golden(): t.append("doré")
	if g.albino(): t.append("albinos")
	if g.blue(): t.append("bleu")
	return t


static func critter_price(c: Critter) -> float:
	if c.dead or not c.mature:
		return 0.0
	return 0.8 if c.kind == Critter.Kind.SHRIMP else 0.1
