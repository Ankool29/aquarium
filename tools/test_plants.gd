extends SceneTree
## Plantes en accéléré, sans écran : un repas par jour, 25 % d'eau par semaine, engrais 2 fois par semaine.
## godot --headless --fixed-fps 60 --script res://tools/test_plants.gd -- [jours] [co2 0/1] [lumière 0-2] [engrais 0/1]

var tank
var last_day := -1
var fed_day := -1
var frames := 0
var days := 30
var fert := true


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
	if a.size() > 0: days = int(a[0])
	if a.size() > 1: tank.water.co2_on = a[1] == "1"
	if a.size() > 2: tank.lamp_i = int(a[2])
	if a.size() > 3: fert = a[3] == "1"


func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		tank.speed_i = 3
	var day := int(tank.clock / 86400.0)
	var hour := fmod(tank.clock / 3600.0, 24.0)
	if hour >= 12.0 and fed_day != day:
		fed_day = day
		tank.feed()
		if fert and (day % 7 == 1 or day % 7 == 4):
			tank.water.fertilize()
	if day != last_day:
		last_day = day
		if day % 7 == 6:
			tank.water.change_water(0.25)
		if day % 5 == 0:
			var stems := 0
			var nodes := 0
			var leaves := 0
			var lim := ""
			var rate := 0.0
			for pl in tank.plants:
				stems += pl.live_stems()
				rate = maxf(rate, pl.rate_avg)
				if pl.limit != "": lim = pl.limit
				for s in pl.stems:
					if not s.dead:
						nodes += s.nodes.size()
						for nd in s.nodes:
							if nd.leaf: leaves += 1
			var w = tank.water
			print("j%d tiges %d nœuds %d feuilles %d pousse %.2f cm/j (%s) | NO3 %.0f PO4 %.2f K %.1f Fe %.2f CO2 %.1f O2 %.1f pH %.2f" % [
				day, stems, nodes, leaves, rate, lim, w.no3_mg(), w.po4, w.k, w.fe, w.co2, w.o2, w.ph()])
		if day >= days:
			return true
	return false
