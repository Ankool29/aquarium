extends SceneTree
## Étape 9 : bancs par voisins, chasse des alevins, harcèlement, ordre à la mangeoire (x1, sans écran).
## godot --headless --fixed-fps 60 --script res://tools/test_behavior.gd

var tank
var t := 0.0
var phase := 0
var step := 0
var next := 0.0
var eaten := {}                 # guppy -> miettes mangées
var last_h := {}
var log := []
var hunts_goal := 0


func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)


func _guppies(spec: Array) -> void:
	for g in tank.fishes:
		g.queue_free()
	tank.fishes.clear()
	for s in spec:                      # [mâle, âge, nombre]
		for i in s[2]:
			tank._spawn(Genome.founder(s[0], [], [], []), s[1], Vector3(randf_range(200, 1080), randf_range(200, 450), randf_range(60, 340)))


func _clusters() -> Array:
	var live: Array = []
	for g in tank.fishes:
		if not g.dead and not g.is_fry() and not g.in_box:
			live.append(g)
	var group := {}
	var n := 0
	var nn := 0.0
	for g in live:
		var best := 1e9
		for o in live:
			if o != g:
				best = minf(best, g.pos.distance_to(o.pos))
		nn += best
		if group.has(g):
			continue
		n += 1
		var todo := [g]
		group[g] = n
		while not todo.is_empty():
			var a = todo.pop_back()
			for o in live:
				if not group.has(o) and a.pos.distance_to(o.pos) < tank.SEE:
					group[o] = n
					todo.append(o)
	return [n, nn / maxf(live.size(), 1)]


func _track() -> void:
	for g in tank.fishes:
		if last_h.has(g) and g.hunger < last_h[g] - 0.001:
			eaten[g] = eaten.get(g, 0) + 1
		last_h[g] = g.hunger


func _drop(n: int) -> void:
	for g in tank.fishes:
		g.hunger = 0.6
		last_h[g] = 0.6
	for i in n:
		tank.flakes.append([Vector3(randf_range(450, 830), 520.0, randf_range(120, 280)), 0.0])


func _set_plants(mode: String) -> void:
	if mode == "aucune":
		for pl in tank.plants:
			pl.queue_free()
		tank.plants.clear()
		tank.plant_x.clear()
		for v in tank.vallis:
			v.queue_free()
		tank.vallis.clear()
		tank.mosses.clear()
	elif mode == "beaucoup":
		var lt = tank.plants[0].leaf_tex
		for i in 8:
			var x := 150.0 + i * 130.0
			tank._add_plant(lt, x, randf_range(80, 320), 7, 0.0)
			tank.plant_x.append(x)


func _fry(n: int) -> void:
	for i in n:
		var c: Vector3 = tank.fry_spot()       # l'alevin naît puis file vers un coin de plantes : on le pose déjà là
		var at := Vector3(randf_range(150, 1130), randf_range(40, 200), randf_range(60, 340))
		if c != Vector3.ZERO:
			at = Vector3(c.x + randf_range(-40, 40), randf_range(40, minf(c.y, 200.0)), c.z + randf_range(-40, 40))
		var g = tank._spawn(Genome.founder(randf() < 0.5, [], [], []), 3.0, at)
		g.decide()


func _process(delta: float) -> bool:
	t += delta
	if t < 1.0:
		return false
	_track()
	match phase:
		0:   # bancs
			if step == 0:
				_guppies([[true, 200.0, 6], [false, 200.0, 10]])
				step = 1
				next = t + 10.0
			elif t >= next:
				var c := _clusters()
				print("banc t=%2ds : %d groupes, voisin le plus proche %.0f px" % [int(next - 1), c[0], c[1]])
				next += 10.0
				step += 1
				if step > 6:
					phase = 1
					step = 0
		1, 2, 3:   # chasse avec trois couvertures
			if step == 0:
				var mode: String = ["normale", "beaucoup", "aucune"][phase - 1]
				_set_plants(mode)
				_guppies([[true, 200.0, 4], [false, 200.0, 6]])
				_fry(15)
				tank.hunts = 0
				tank.hunts_won = 0
				log = [mode, tank.cover()]
				step = 1
				next = t + 3.0
			elif t >= next:
				next = t + 0.7
				var busy := 0
				for g in tank.fishes:
					if g.prey != null:
						busy += 1
				if tank.hunts < 60:
					var fry: Array = tank.fishes.filter(func(g): return g.is_fry() and g.chaser == null and not g.dead)
					if fry.size() < 15:
						_fry(15 - fry.size())
					var hunters: Array[Guppy] = []
					for g in tank.fishes:
						if not g.is_fry() and g.length >= 2.5:
							hunters.append(g)
					if not fry.is_empty():
						var f = fry.pick_random()
						var h = tank._hunter_for(f, hunters)
						if h:
							tank.hunts += 1
							h.hunt(f)
				elif busy == 0:
					print("chasse, plantes %s (couverture %.2f) : %d/%d alevins attrapés (%.0f %%), tirage hors écran : %.0f %%" % [log[0], log[1], tank.hunts_won, tank.hunts, 100.0 * tank.hunts_won / tank.hunts, 100.0 * (1.0 - log[1])])
					phase += 1
					step = 0
		4, 5:   # harcèlement : la nourriture des femelles
			if step == 0:
				var spec := [[true, 200.0, 2], [false, 200.0, 4]] if phase == 4 else [[true, 200.0, 6], [false, 200.0, 2]]
				_guppies(spec)
				eaten.clear()
				step = 1
				next = t + 20.0
			elif t >= next and step <= 6:
				_drop(tank.fishes.filter(func(g): return not g.male).size() * 2)
				step += 1
				next = t + 25.0
			elif t >= next:
				var fe := 0
				var nf := 0
				var hs := 0.0
				for g in tank.fishes:
					if not g.male:
						nf += 1
						fe += eaten.get(g, 0)
						hs += g.harass
				tank._update_harass()
				var st := 0.0
				for g in tank.fishes:
					if not g.male:
						for i in 72:
							g.live(1.0, tank.water)
						st += g.stress
				print("harcèlement %s : %.1f miettes par femelle sur 6 repas (gêne %.2f), stress après 3 j %.2f, santé %.2f" % [
					"1 mâle pour 2 femelles" if phase == 4 else "3 mâles pour 1 femelle", float(fe) / nf, hs / nf, st / nf,
					tank.fishes.filter(func(g): return not g.male)[0].health])
				phase += 1
				step = 0
		6:   # ordre à la mangeoire selon la taille, repas rares
			if step == 0:
				_guppies([[false, 220.0, 4], [true, 200.0, 3], [false, 30.0, 3], [true, 30.0, 3]])
				eaten.clear()
				step = 1
				next = t + 5.0
			elif t >= next and step <= 8:
				_drop(4)
				step += 1
				next = t + 20.0
			elif t >= next:
				var by := {}
				for g in tank.fishes:
					var k: String = "%s %.1f cm" % ["mâle" if g.male else "femelle", snappedf(g.length, 0.5)]
					by[k] = by.get(k, [0, 0])
					by[k][0] += eaten.get(g, 0)
					by[k][1] += 1
				for k in by:
					print("mangeoire, %s : %.1f miettes chacun" % [k, float(by[k][0]) / by[k][1]])
				return true
	return false
