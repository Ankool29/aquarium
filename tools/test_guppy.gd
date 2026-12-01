extends SceneTree
## Bac en accéléré, sans écran : un repas par jour à midi, 25 % d'eau par semaine.
## godot --headless --fixed-fps 60 --script res://tools/test_guppy.gd [jours]

var tank
var last_day := -1
var fed_day := -1
var frames := 0
var days := 150


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		days = int(args[0])
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		tank.speed_i = 3
	var day := int(tank.clock / 86400.0)
	if fmod(tank.clock / 3600.0, 24.0) >= 12.0 and fed_day != day:
		fed_day = day
		tank.feed()
	if day != last_day:
		last_day = day
		if day % 7 == 6:
			tank.water.change_water(0.25)
		if day % 10 == 0:
			var pheno := {}
			var gens := {}
			for g in tank.fishes:
				if g.dead or g.is_fry():
					continue
				gens[g.generation] = gens.get(g.generation, 0) + 1
				if g.male and g.age >= 49:
					var k: String = g.genome.describe().split(", orange")[0]
					pheno[k] = pheno.get(k, 0) + 1
			print("j%d %s | NH3 %.3f NO2 %.2f NO3 %.0f pH %.2f KH %.1f | générations %s" % [day, tank.hud_pop.text,
				tank.water.nh3_free(), tank.water.no2_mg(), tank.water.no3_mg(), tank.water.ph(), tank.water.kh, gens])
			for k in pheno:
				print("     %d × %s" % [pheno[k], k])
		if day >= days:
			return true
	return false
