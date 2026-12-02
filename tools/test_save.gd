extends SceneTree
## Sauvegarde, rechargement et temps hors ligne (étape 7).
## godot --headless --fixed-fps 60 --script res://tools/test_save.gd -- save

var tank
var frames := 0
var phase := 0
var before := {}


func _snap(t) -> Dictionary:
	var genomes := []
	for f in t.fishes:
		genomes.append([f.id, f.age, f.genome.genotype_text(), f.sperm.size(), f.pregnant])
	return {"clock": t.clock, "money": t.money, "fish": genomes, "critters": t.critters.size(),
		"stems": t.plants.map(func(p): return p.live_stems()), "no3": t.water.no3, "algae": t.algae.diatoms,
		"stock": t.stock.duplicate(), "owned": t.owned.duplicate(), "cuttings": t.cuttings.size(), "corys": t.corys.size(), "vallis": t.vallis.size(), "moss": t.moss_total()}


func _initialize() -> void:
	SaveGame.erase()
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)


func _process(_d: float) -> bool:
	frames += 1
	if phase == 0:
		if frames == 2:
			tank.speed_i = 3
			tank.money += 100.0
			for it in Economy.ITEMS:
				if it[0] == "distributeur":
					tank._buy(it)
			tank._buy_strain(Economy.STRAINS[6]) # albinos
			tank._test_strip()
			for it in Economy.ITEMS:
				if it[0] in ["corydoras", "vallisneria", "mousse"]:
					tank._buy(it)
		if tank.clock > 20.0 * 86400.0:
			tank.speed_i = 0
			before = _snap(tank)
			tank.save_now()
			# on fait comme si le jeu avait été fermé il y a 2 jours
			var d := SaveGame.read()
			d.unix -= 2.0 * 86400.0
			SaveGame.write(d)
			tank.use_save = false
			tank.queue_free()
			phase = 1
		return false
	if phase == 1:
		tank = load("res://scenes/tank.tscn").instantiate()
		root.add_child(tank)
		phase = 2
		return false
	var after := _snap(tank)
	print("Argent : ", before.money, " -> ", after.money, " | stocks ", before.stock, " -> ", after.stock)
	print("Matériel : ", after.owned, " | boutures ", before.cuttings, " -> ", after.cuttings)
	print("Horloge : jour %.2f -> %.2f (rattrapé %.2f j)" % [before.clock / 86400.0, after.clock / 86400.0, (after.clock - before.clock) / 86400.0])
	print("Tiges : ", before.stems, " -> ", after.stems, " | algues diat ", before.algae, " -> ", after.algae)
	var same := 0
	for a in before.fish:
		for b in after.fish:
			if a[0] == b[0] and a[2] == b[2] and a[3] == b[3]:
				same += 1
	print("Guppys : %d avant, %d après, %d retrouvés avec le même génome et la même réserve de sperme" % [before.fish.size(), after.fish.size(), same])
	print("Crevettes+planorbes : ", before.critters, " -> ", after.critters)
	print("Corydoras ", before.corys, " -> ", after.corys, " | Vallisneria ", before.vallis, " -> ", after.vallis, " | mousse ", before.moss, " -> ", after.moss)
	print("Résumé :\n", tank.away_lbl.text)
	print("Tests gardés : ", tank.tests)
	tank.use_save = false
	SaveGame.erase()
	return true
