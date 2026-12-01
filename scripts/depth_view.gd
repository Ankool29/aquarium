class_name DepthView
extends RefCounted
## Projection 2.5D du bac : une position (x, hauteur, profondeur) devient un point de l'écran,
## une échelle, une teinte de brume et un ordre d'affichage.
## Profondeur : 0 = contre la vitre avant, DEPTH = contre la vitre du fond.

const DEPTH := 400.0
const FAR_SCALE := 0.6

var size := Vector2(1280, 720)
var sand_h := 72.0


func k(d: float) -> float:
	return clampf(d / DEPTH, 0.0, 1.0)


func scale(d: float) -> float:
	return lerpf(1.0, FAR_SCALE, k(d))


## Ligne du sol à cette profondeur : l'avant du sable est en bas de l'écran, le fond plus haut.
func floor_y(d: float) -> float:
	return lerpf(size.y - 10.0, size.y - sand_h + 6.0, k(d))


func project(p: Vector3) -> Vector2:
	var s := scale(p.z)
	var cx := size.x * 0.5
	return Vector2(cx + (p.x - cx) * lerpf(1.0, 0.82, k(p.z)), floor_y(p.z) - p.y * s)


## Point de l'écran -> position à une profondeur donnée.
func unproject(screen: Vector2, d: float) -> Vector3:
	var cx := size.x * 0.5
	var x := cx + (screen.x - cx) / lerpf(1.0, 0.82, k(d))
	return Vector3(x, (floor_y(d) - screen.y) / scale(d), d)


## Voile d'eau entre la vitre et l'objet (0 = net, ~0,5 = au fond).
func fog(d: float) -> float:
	return k(d) * 0.5


func order(d: float) -> int:
	return int((1.0 - k(d)) * 100.0)
