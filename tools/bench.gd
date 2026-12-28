extends SceneTree
## Banc d'essai des performances (étape 11) : bac plein, temps par image et par poste, sans écran.
## godot --headless --fixed-fps 60 --script res://tools/bench.gd
var tank
var n := 0
var t0 := 0
var phase := 0
func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
func _process(delta: float) -> bool:
	n += 1
	if n == 5:
		for i in 54:
			tank._spawn(Genome.founder(i % 3 == 0, [], [], []), randf_range(5, 200), Vector3(randf_range(200, 1080), randf_range(50, 500), randf_range(40, 360)))
		for i in 24:
			tank._spawn_cory(200.0, i % 2 == 0, Vector3(randf_range(200, 1000), 10, randf_range(40, 300)))
	if n == 60:
		t0 = Time.get_ticks_usec()
	if n == 660:
		print("x1 : %.2f ms par image, %d guppys, %d cory, %d bestioles" % [(Time.get_ticks_usec() - t0) / 600000.0, tank.fishes.size(), tank.corys.size(), tank.critters.size()])
		tank.speed_i = tank.SPEEDS.size() - 1
		t0 = Time.get_ticks_usec()
	if n == 960:
		print("%s : %.2f ms par image" % [tank.SPEEDS[tank.speed_i][0], (Time.get_ticks_usec() - t0) / 300000.0])
		var T := func(label: String, f: Callable, k: int):
			var a := Time.get_ticks_usec()
			for i in k:
				f.call()
			print("%s : %.3f ms" % [label, (Time.get_ticks_usec() - a) / 1000.0 / k])
		for g in tank.fishes: g.hunger = 0.8
		for i in 60: tank.flakes.append([Vector3(randf_range(300, 900), 400.0, randf_range(80, 300)), 0.0])
		tank._build_grid()
		T.call("repas : nearest_flake x60", func(): for g in tank.fishes: tank.nearest_flake(g.pos, false, g), 20)
		T.call("_separate", func(): tank._separate(0.016), 100)
		tank._build_grid()
		T.call("neighbours x60 (tous, 1 fois)", func(): for g in tank.fishes: tank.neighbours(g), 50)
		T.call("refuge x60", func(): for g in tank.fishes: tank.refuge(g.pos), 50)
		T.call("cover", func(): tank.cover(), 100)
		T.call("_sim_step", func(): tank._sim_step(), 20)
		T.call("fish _process x84", func(): for g in tank.fishes + tank.corys: g._process(0.016), 50)
		T.call("critter _process", func(): for c in tank.critters: c._process(0.016), 50)
		T.call("_update_hud", func(): tank._update_hud(10.0, 0.016), 50)
		return true
	return false
