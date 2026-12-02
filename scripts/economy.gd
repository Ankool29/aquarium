class_name Economy
extends RefCounted
## Argent, boutique, prix de vente et tests de l'eau (étape 7). Tous les prix sont des choix de jeu.

const START_MONEY := 50.0
const START_STOCK := {"repas": 30, "engrais": 5, "bandelettes": 5, "gouttes": 0}
const START_OWNED := {"lampe_forte": false, "co2": false, "distributeur": false, "pondoir": false}

const CATEGORIES := ["Poissons", "Crevettes et escargots", "Plantes", "Accessoires", "Consommables"]

const GUPPY_DESC := "Guppy (Poecilia reticulata), vivipare. La femelle garde le sperme plusieurs mois et donne 10 à 40 petits environ toutes les 4 semaines. Eau 22 à 28 °C, plutôt dure, pH 7 à 8. Les adultes chassent les alevins : plantes denses ou pondoir. Au moins 2 femelles par mâle, sinon elles sont harcelées."

## Boutique : [id, nom, prix, sorte, quantité, catégorie, conseil d'élevage]
const ITEMS := [
	["crevettes", "5 crevettes\nNeocaridina", 6.0, "animal", 5, "Crevettes et escargots",
		"Crevette de 3 à 4 cm qui broute le biofilm, les restes et les algues. Très sensible à l'ammoniaque et aux nitrites ; un GH d'au moins 4 pour réussir ses mues. La femelle porte ses œufs 30 jours, les petits naissent formés et les guppys les mangent sans plantes denses."],
	["planorbes", "2 planorbes", 2.0, "animal", 2, "Crevettes et escargots",
		"Escargot hermaphrodite qui mange restes et algues. Il pond quand la nourriture abonde : trop nourrir le bac le fait pulluler, sans restes il dépérit."],
	["corydoras", "6 Corydoras\nbronze", 18.0, "animal", 6, "Poissons",
		"Corydoras bronze (Corydoras aeneus), poisson de fond de 6 à 7 cm qui fouille le sable et mange les restes tombés. Grégaire : au moins 6. Eau 25 à 28 °C. Vit 5 à 10 ans et plus. Un grand changement d'eau un peu plus fraîche déclenche la ponte : position en T, 100 à 200 œufs collés sur la vitre, éclosion en 3 jours à 28 °C, une semaine à 20 °C ; les adultes en mangent une partie."],
	["vallisneria", "3 pieds de\nVallisneria", 4.0, "animal", 3, "Plantes",
		"Vallisneria : longs rubans qui montent jusqu'à la surface. S'étend toute seule par stolons sous le sable ; à éclaircir en mode Taille. Aime l'eau dure et calcaire, pousse mal si le KH est bas. Pas besoin de CO2."],
	["mousse", "Mousse de Java", 3.0, "animal", 1, "Plantes",
		"Mousse de Java : coussin posé sur la roche qui grossit de 1 à 4 cm par mois selon la lumière. Elle cache les alevins et les bébés crevettes et retient le biofilm dont les crevettes se nourrissent. Se taille."],
	["bouture", "Bouture\nde Rotala", 2.0, "animal", 1, "Plantes",
		"Plante à tiges (Rotala). Pousse vite avec beaucoup de lumière, du CO2 et de l'engrais, rougit sous forte lumière. Se taille et se bouture. Touchez le sable pour la planter."],
	["lampe_forte", "Lampe forte", 25.0, "gear", 1, "Accessoires",
		"Plus de lumière : les plantes poussent plus vite et rougissent. Sans CO2, les algues filamenteuses en profitent."],
	["co2", "Kit CO2", 30.0, "gear", 1, "Accessoires",
		"Diffuse du CO2 le jour : les plantes poussent bien plus vite et battent les algues. Le pH baisse un peu quand il marche."],
	["distributeur", "Distributeur\nautomatique", 15.0, "gear", 1, "Accessoires",
		"Donne un repas chaque jour à midi, même jeu fermé. Il prend la nourriture du stock."],
	["pondoir", "Pondoir", 10.0, "gear", 1, "Accessoires",
		"Petite boîte contre la vitre : une femelle pleine y met bas sans que les adultes mangent ses petits."],
	["repas", "Nourriture\n100 repas", 4.0, "stock", 100, "Consommables",
		"Flocons. Ce qui n'est pas mangé pourrit en ammoniaque : mieux vaut peu à la fois."],
	["engrais", "Engrais\n10 doses", 5.0, "stock", 10, "Consommables",
		"Nitrates, phosphates, potassium et fer pour les plantes. Trop d'engrais sans plantes vigoureuses nourrit les algues."],
	["bandelettes", "Bandelettes\n25 tests", 6.0, "stock", 25, "Consommables",
		"Une bandelette donne à peu près pH, KH, GH, nitrites et nitrates. Elle ne mesure pas l'ammoniaque."],
	["gouttes", "Tests en gouttes\n10 mesures", 8.0, "stock", 10, "Consommables",
		"Chaque mesure donne une valeur précise d'un paramètre. Seul moyen de mesurer l'ammoniaque."],
]

## Couples de guppys de souche : [nom, prix, mâle (X, Y, récessifs), femelle (X, récessifs), conseil]
const STRAINS := [
	["Snakeskin vert", 8.0, [["Grt"], ["Ssb", "Sst"], []], [["Grt"], []],
		"Motif peau de serpent porté par le Y : le père le donne à tous ses fils, jamais aux filles. Queue verte portée par l'X."],
	["Tuxedo queue rouge", 8.0, [[], ["Rdt", "Bcp"], []], [["Rdt", "Bcp"], []],
		"Arrière du corps noir (tuxedo) et queue rouge, deux gènes portés par l'X et le Y : ils passent aux fils comme aux filles, mais ne se voient que chez les mâles."],
	["Bleu tacheté", 7.0, [[], ["Var"], []], [["Var"], []],
		"Taches de couleur variées (variegated) portées par l'X et le Y. Facile, bonne souche de départ."],
	["Blond queue rouge", 9.0, [[], ["Rdt"], ["b"]], [["Rdt"], ["b"]],
		"Fond blond récessif : il faut deux copies du gène. Croisés avec une autre souche, les petits paraissent gris mais le portent ; il ressort chez leurs petits-enfants."],
	["Doré tacheté", 9.0, [[], ["Var"], ["g"]], [["Var"], ["g"]],
		"Fond doré récessif, comme le blond : deux copies nécessaires. Taches variées sur le mâle."],
	["Bleu (r)", 10.0, [[], ["Grt"], ["r"]], [["Grt"], ["r"]],
		"Fond bleu récessif : sans pigments jaunes ni rouges. Queue verte portée par l'X."],
	["Albinos queue rouge", 12.0, [[], ["Rdt"], ["a"]], [["Rdt"], ["a"]],
		"Albinos récessif aux yeux rouges : deux copies du gène nécessaires. Queue rouge portée par l'X et le Y."],
	["Endler sauvage", 10.0, [["Grt"], ["Var"], []], [["Grt"], []],
		"Endler (Poecilia wingei), cousin du guppy : 2,5 cm au plus, eau dure 24 à 30 °C, 5 à 25 petits tous les 23 jours environ, femelles prêtes vers 2 mois. Il se croise avec le guppy et les petits sont fertiles : gardez-le seul pour une lignée pure, qui se vend plus cher qu'un hybride.", 1.0],
	["Endler queue rouge", 11.0, [[], ["Rdt", "Var"], []], [["Rdt"], []],
		"Endler (Poecilia wingei) : 2,5 cm au plus, 5 à 25 petits tous les 23 jours environ. Queue rouge et taches portées par le Y : du père à tous ses fils. Se croise avec le guppy (petits fertiles).", 1.0],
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
	if g.wingei >= 0.95:
		p *= 1.3                      # lignée Endler pure
	elif g.wingei > 0.05:
		p *= 0.7                      # hybride guppy × Endler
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


static func critter_price(c) -> float:
	if c.dead or not c.mature:
		return 0.0
	if c is Cory:
		return 2.5
	return 0.8 if c.kind == Critter.Kind.SHRIMP else 0.1
