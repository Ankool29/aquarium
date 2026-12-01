extends SceneTree
## Crevettes, planorbes et algues en accéléré, sans écran.
## godot --headless --fixed-fps 60 --script res://tools/test_inverts.gd -- jours lampe(0-2) co2(0/1) repas_par_jour
## 25 % d'eau par semaine.

var tank
var last_day := -1
var fed := 0
var frames := 0
var days := 90
var meals := 1


func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: days = int(a[0])
	if a.size() > 1: tank.lamp_i = int(a[1])
	if a.size() > 2: tank.water.co2_on = a[2] == "1"
	if a.size() > 3: meals = int(a[3])


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		tank.speed_i = 3
	var hour := fmod(tank.clock / 3600.0, 24.0)
	var day := int(tank.clock / 86400.0)
	var want := 0
	for i in meals:
		if hour >= 11.0 + i * 3.0:
			want += 1
	if day * 10 + want > fed and want > 0:
		fed = day * 10 + want
		tank.feed()
	if day != last_day:
		last_day = day
		if day % 7 == 6:
			tank._change_water()
		if day % 10 == 0:
			var al = tank.algae
			print("j%d | %s" % [day, tank.hud_pop.text.replace("\n", " | ")])
			print("     algues diat %d vertes %d fil %d (Si %.1f) | restes %d mg | NH3 %.3f NO2 %.2f NO3 %.0f PO4 %.2f CO2 %.0f GH %.1f | plantes %.2f cm/j" % [
				al.diatoms, al.green, al.hair, al.silica, tank.water.waste, tank.water.nh3_free(), tank.water.no2_mg(),
				tank.water.no3_mg(), tank.water.po4, tank.water.co2, tank.water.gh, tank.plants[0].rate_avg])
			var dead := {}
			var hun := [0.0, 0.0, 0, 0]
			for c in tank.critters:
				if c.dead:
					dead[c.cause] = dead.get(c.cause, 0) + 1
				else:
					hun[c.kind] += c.hunger
					hun[c.kind + 2] += 1
			print("     faim moyenne crevettes %.2f planorbes %.2f" % [hun[0] / maxi(hun[2], 1), hun[1] / maxi(hun[3], 1)])
			if not dead.is_empty():
				print("     morts récents : ", dead)
		if day >= days:
			return true
	return false
