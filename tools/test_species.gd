extends SceneTree
## Étape 8 en accéléré : Corydoras (ponte après changement d'eau), Vallisneria (stolons),
## mousse de Java (pousse), Endler et hybrides.
## godot --headless --fixed-fps 60 --script res://tools/test_species.gd -- 60

var tank
var frames := 0
var days := 60
var last_day := -1
var fed := -1


func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: days = int(a[0])


func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		for it in Economy.ITEMS:
			if it[0] in ["corydoras", "vallisneria", "mousse"]:
				tank._buy(it)
		for st in Economy.STRAINS:
			if st[0] == "Endler sauvage":
				tank._buy_strain(st)
				tank._buy_strain(st)
		tank.speed_i = 3
	var day := int(tank.clock / 86400.0)
	var hour := fmod(tank.clock / 3600.0, 24.0)
	if hour >= 12.0 and fed != day:
		fed = day
		tank.feed()
	if day != last_day:
		last_day = day
		if day % 7 == 6:
			tank._change_water()
		if day % 5 == 0:
			var w := {"guppy": 0, "endler": 0, "hybride": 0}
			for f in tank.fishes:
				if f.dead: continue
				var k := "endler" if f.genome.wingei >= 0.95 else ("guppy" if f.genome.wingei <= 0.05 else "hybride")
				w[k] += 1
			var eggs := 0
			for e in tank.cory_eggs: eggs += e.n
			var leaves := 0
			for v in tank.vallis: leaves += v.leaves.size()
			var maxlen := 0.0
			for v in tank.vallis:
				for lf in v.leaves: maxlen = maxf(maxlen, lf.len)
			print("j%d | poissons %s | Cory %d (petits %d) œufs %d mangés %d | Vallis %d pieds %d feuilles, plus longue %.0f cm, %.2f cm/j | mousse %.1f cm | couverture %.2f | KH %.1f NO3 %.0f" % [
				day, w, tank.cory_count(), tank.corys.size() - tank.cory_count(), eggs, tank.eaten_eggs, tank.vallis.size(), leaves, maxlen,
				tank.vallis[0].rate_avg if tank.vallis.size() > 0 else 0.0, tank.moss_total(), tank.cover(), tank.water.kh, tank.water.no3_mg()])
		if day >= days:
			return true
	return false
