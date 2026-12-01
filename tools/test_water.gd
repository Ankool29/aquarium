extends SceneTree
## Vérifie les critères de l'étape 1 sans écran :
## godot --headless --script res://tools/test_water.gd

func _run(sim: WaterSim, days: int, each_day: Callable) -> void:
	for d in days:
		each_day.call(sim, d)
		for i in 144:
			sim.step(1.0 / 144.0)


func _init() -> void:
	var s := WaterSim.new()
	s.reset()
	print("A. Bac neuf, ammoniaque +1 mg/L si < 1, 30 % d'eau par semaine")
	for d in 56:
		if s.tan < 1.0: s.add_ammonia(1.0)
		if d % 7 == 6: s.change_water(0.3)
		for i in 144: s.step(1.0 / 144.0)
		if d % 4 == 3:
			print("  j%d NH4 %.2f NO2 %.2f NO3 %.0f KH %.1f pH %.2f" % [d + 1, s.nh4_total(), s.no2_mg(), s.no3_mg(), s.kh, s.ph()])
	var b := WaterSim.new()
	b.reset()
	b.seed_mature_media()
	print("B. Bac ensemencé")
	for d in 5:
		b.add_ammonia(1.0)
		for i in 144: b.step(1.0 / 144.0)
		print("  j%d NH4 %.2f NO2 %.2f" % [d + 1, b.nh4_total(), b.no2_mg()])
	print("C. Bac cyclé laissé sans ammoniaque (capacité NH4 en %)")
	for d in 10:
		for i in 144: s.step(1.0 / 144.0)
		print("  j+%d %.0f %%" % [d + 1, s.aob / s.capacity() * 100.0])
	var p := WaterSim.new()
	p.reset(); p.tan = 1.0
	p.co2 = 3.0 * p.kh            # pH 7
	var f7 := p.nh3_free()
	p.co2 = 0.3 * p.kh            # pH 8
	print("D. NH3 à pH 7 : %.4f, à pH 8 : %.4f (rapport %.1f)" % [f7, p.nh3_free(), p.nh3_free() / f7])
	quit()
