extends SceneTree
## Vérifie qu'un toucher sur un poisson le sélectionne (avec une vraie fenêtre : xvfb-run ... --resolution 1280x720).
var tank
var f := 0
func _initialize() -> void:
	tank = load("res://scenes/tank.tscn").instantiate()
	root.add_child(tank)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var ev := InputEventScreenTouch.new()
		ev.pressed = true
		ev.position = tank.fishes[2].position
		root.push_input(ev)
	if f == 14:
		print("sélection : ", tank.selected.describe() if tank.selected else "AUCUNE")
		return true
	return false
