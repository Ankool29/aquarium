extends SceneTree
## Vérifie l'hérédité : gènes du Y transmis aux seuls fils, récessifs en proportions mendéliennes.
## godot --headless --script res://tools/test_genome.gd

func _init() -> void:
	var dad := Genome.founder(true, [], ["Ssb", "Sst", "Rdt"], ["b"])   # Bb, Snakeskin et queue rouge sur le Y
	var mom := Genome.founder(false, ["Var"], [], ["b"])                # Bb, porte Var sur un X
	var n := 4000
	var sons := 0
	var sons_snake := 0
	var daughters_snake := 0
	var blond := 0
	var var_sons := 0
	var daughters_carry_rdt := 0
	var daughters := 0
	for i in n:
		var c := Genome.cross(mom, dad)
		if c.is_male():
			sons += 1
			if c.snake_body(): sons_snake += 1
			if c.variegated(): var_sons += 1
		else:
			daughters += 1
			if c.c2.Ssb: daughters_snake += 1
			if c.c2.Rdt: daughters_carry_rdt += 1
		if c.blond(): blond += 1
	print("fils %.1f %% (attendu 50)" % (100.0 * sons / n))
	print("fils Snakeskin %.1f %% (attendu 100)" % (100.0 * sons_snake / sons))
	print("filles avec Snakeskin %d (attendu 0)" % daughters_snake)
	print("filles qui reçoivent Rdt par échange X-Y %.1f %% (attendu ~2)" % (100.0 * daughters_carry_rdt / daughters))
	print("fils tachetés (Var de la mère) %.1f %% (attendu 50)" % (100.0 * var_sons / sons))
	print("blonds %.1f %% (attendu 25 pour Bb x Bb)" % (100.0 * blond / n))
	quit()
