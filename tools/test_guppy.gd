extends SceneTree
## Bac de l'étape 3 en accéléré, sans écran : un repas par jour, 25 % d'eau par semaine.
## godot --headless --fixed-fps 60 --script res://tools/test_guppy.gd

var tank
var last_day := -1
var fed_day := -1
var frames := 0


func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		tank.speed_i = 2
	var day := int(tank.clock / 86400.0)
	if fmod(tank.clock / 3600.0, 24.0) >= 12.0 and fed_day != day:
		fed_day = day
		tank.feed()
	if day != last_day:
		last_day = day
		if day % 7 == 6:
			tank.water.change_water(0.25)
		var alive := 0
		var hs := []
		for g in tank.fishes:
			if not g.dead:
				alive += 1
			hs.append("%d/%d" % [round(g.health * 100), round(g.hunger * 100)])
		print("j%d vivants %d santé %s | NH3 %.3f NO2 %.2f NO3 %.0f O2 %.1f pH %.2f KH %.1f" % [day, alive, ",".join(hs),
			tank.water.nh3_free(), tank.water.no2_mg(), tank.water.no3_mg(), tank.water.o2, tank.water.ph(), tank.water.kh])
		if day >= 14:
			return true
	return false
