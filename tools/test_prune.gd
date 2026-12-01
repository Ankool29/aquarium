extends SceneTree
## Taille et bouturage au toucher (avec une vraie fenêtre : xvfb-run ... --resolution 1280x720).
var tank
var f := 0
var pl
var before := 0
func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
func _touch(p: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = p
	root.push_input(ev)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		pl = tank.plants[3]
		before = pl.live_stems()
		tank.prune_mode = true
		var h = pl.hit_points[1]                     # deuxième nœud de la première tige
		_touch(h[0])
	if f == 14:
		print("tiges avant %d après %d, boutures %d" % [before, pl.live_stems(), tank.cuttings.size()])
		_touch(Vector2(640, 700))
	if f == 18:
		print("boutures après replantation %d, touffes %d" % [tank.cuttings.size(), tank.plants.size()])
		return true
	return false
