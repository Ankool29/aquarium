class_name Genome
extends RefCounted
## Génome d'un guppy (étape 4). Sources : docs/RECHERCHE_GUPPY.md, cahier docs/ETAPE4.md.
## Chromosomes sexuels : c1 vient de la mère (toujours X), c2 du père (X ou Y).
## Gènes de motifs liés au sexe : exprimés seulement chez le mâle, portés en silence par la femelle.
## Autosomes : paires d'allèles, 1 = sauvage / dominant, 0 = récessif.

const XY_SHARED := ["Rdt", "Var", "Bcp"]   # sur X et Y, dominants
const X_ONLY := ["Grt"]                     # sur le X seul, dominant
const Y_ONLY := ["Ssb", "Sst"]              # sur le Y seul
const XY_SWAP := 0.02                       # échange X-Y chez le père, par gène (choix de jeu)
const BASE := ["b", "g", "a", "r"]          # blond, doré, albinos, bleu : récessifs
const LOAD := ["L0", "L1", "L2", "L3", "L4", "L5"]
const POLY := {"tail": 5, "orange": 4, "size": 3}

var wingei := 0.0                 # part Endler (Poecilia wingei) : 0 = guppy, 1 = Endler pur
var c1 := {}
var c2 := {}
var auto := {}                              # nom -> [allèle mère, allèle père]


static func _chrom(is_y: bool) -> Dictionary:
	var c := {"y": is_y}
	for k in XY_SHARED + X_ONLY + Y_ONLY:
		c[k] = false
	return c


## Poisson fondateur : allèles tirés selon des fréquences de souche d'élevage.
static func founder(male: bool, x_genes: Array, y_genes: Array, recessive_het: Array, recessive_hom: Array = []) -> Genome:
	var g := Genome.new()
	g.c1 = _chrom(false)
	g.c2 = _chrom(male)
	for k in x_genes:
		g.c1[k] = true
	for k in y_genes:
		g.c2[k] = true
	for k in BASE:
		g.auto[k] = [0 if k in recessive_hom else 1, 0 if k in recessive_het or k in recessive_hom else 1]
	for k in LOAD:
		g.auto[k] = [0 if randf() < 0.12 else 1, 0 if randf() < 0.12 else 1]
	for p in POLY:
		for i in POLY[p]:
			g.auto["%s%d" % [p, i]] = [1 if randf() < 0.5 else 0, 1 if randf() < 0.5 else 0]
	return g


## Un petit de cette mère et de ce père.
static func cross(mom: Genome, dad: Genome) -> Genome:
	var g := Genome.new()
	g.wingei = (mom.wingei + dad.wingei) * 0.5   # part Endler : hybrides fertiles (Seriously Fish)
	# X de la mère : ses deux X se mélangent (gène par gène, choix de jeu simple)
	g.c1 = _chrom(false)
	for k in XY_SHARED + X_ONLY:
		g.c1[k] = mom.c1[k] if randf() < 0.5 else mom.c2[k]
	# du père : son X (fille) ou son Y (fils), avec de rares échanges X-Y sur les gènes partagés
	var dad_x: Dictionary = dad.c1
	var dad_y: Dictionary = dad.c2
	var to_son := randf() < 0.5
	var give: Dictionary = (dad_y if to_son else dad_x).duplicate()
	var other: Dictionary = dad_x if to_son else dad_y
	for k in XY_SHARED:
		if randf() < XY_SWAP:
			give[k] = other[k]
	g.c2 = give
	for k in mom.auto:
		g.auto[k] = [mom.auto[k][randi() % 2], dad.auto[k][randi() % 2]]
	return g


func is_male() -> bool:
	return c2.y


func _has(k: String) -> bool:
	return c1[k] or c2[k]


func _hom(k: String) -> bool:
	return auto[k][0] == 0 and auto[k][1] == 0


func _poly(p: String) -> float:
	var s := 0
	for i in POLY[p]:
		s += auto["%s%d" % [p, i]][0] + auto["%s%d" % [p, i]][1]
	return s / float(POLY[p] * 2)


## Nombre de gènes défavorables en double : la consanguinité.
func inbreeding() -> int:
	var n := 0
	for k in LOAD:
		if _hom(k):
			n += 1
	return n


func albino() -> bool: return _hom("a")
func golden() -> bool: return _hom("g")
func blond() -> bool: return _hom("b")
func blue() -> bool: return _hom("r")
func snake_body() -> bool: return is_male() and c2.Ssb
func snake_tail() -> bool: return is_male() and c2.Sst
func red_tail() -> bool: return is_male() and _has("Rdt")
func green_tail() -> bool: return is_male() and _has("Grt")
func variegated() -> bool: return is_male() and _has("Var")
func tuxedo() -> bool: return is_male() and _has("Bcp")
func orange() -> float: return 0.0 if blue() else _poly("orange")
func tail_len() -> float: return clampf(_poly("tail") - 0.12 * inbreeding(), 0.0, 1.0)
func size_factor() -> float: return 0.85 + 0.3 * _poly("size")


## Attrait pour les femelles : l'orange avant tout, puis la queue (Houde ; Rowe).
func attractiveness() -> float:
	return clampf(0.2 + 0.55 * orange() + 0.25 * tail_len() - 0.08 * inbreeding(), 0.05, 1.0)


func describe() -> String:
	var parts: Array[String] = []
	if is_male():
		if snake_body() or snake_tail():
			parts.append("Snakeskin" + ("" if snake_body() and snake_tail() else (" (corps)" if snake_body() else " (queue)")))
		if tuxedo():
			parts.append("Tuxedo")
		var tail := "queue bleue"
		if red_tail():
			tail = "queue rouge"
		elif green_tail():
			tail = "queue vert-jaune"
		if variegated():
			tail += " tachetée"
		parts.append(tail)
		parts.append("orange %d %%" % round(orange() * 100))
		parts.append("queue %s" % ["courte", "moyenne", "longue"][clampi(int(tail_len() * 3.0), 0, 2)])
	var base := []
	if albino():
		base.append("albinos")
	else:
		if golden(): base.append("doré")
		if blond(): base.append("blond")
	if blue():
		base.append("bleu")
	parts.append("fond " + (" ".join(base) if base.size() > 0 else "gris sauvage"))
	if inbreeding() >= 2:
		parts.append("signes de consanguinité")
	return ", ".join(parts)


## Génotype complet (mode éleveur).
func genotype_text() -> String:
	var chrom := func(c: Dictionary) -> String:
		var on := []
		for k in XY_SHARED + (Y_ONLY if c.y else X_ONLY):
			if c[k]:
				on.append(k)
		return ("Y" if c.y else "X") + "[" + " ".join(on) + "]"
	var t: String = chrom.call(c1) + " " + chrom.call(c2) + "\n"
	var names := {"b": "B/b blond", "g": "G/g doré", "a": "A/a albinos", "r": "R/r bleu"}
	var bits := []
	for k in BASE:
		var up: String = names[k].substr(0, 1)
		var lo: String = names[k].substr(2, 1)
		bits.append((up if auto[k][0] else lo) + (up if auto[k][1] else lo))
	t += " ".join(bits) + "   charge %d/6" % inbreeding()
	t += "\nqueue %d %%  orange %d %%  taille %d %%" % [round(_poly("tail") * 100), round(_poly("orange") * 100), round(_poly("size") * 100)]
	return t
