class_name DepthView
extends RefCounted
## Projection 2.5D du bac : une position (x, hauteur, profondeur) devient un point de l'écran,
## une échelle, une teinte de brume et un ordre d'affichage.
## Profondeur : 0 = contre la vitre avant, DEPTH = contre la vitre du fond.
## Perspective : l'échelle suit 1 / distance, et le sol converge vers une ligne d'horizon,
## si bien que les rangées de sable se resserrent vers le fond comme dans un vrai bac.

const DEPTH := 400.0
const FAR_SCALE := 0.5             # un objet au fond paraît moitié moins grand
const FAR_X := 0.78                # resserrement horizontal du fond du bac

var size := Vector2(1280, 720)
var sand_h := 190.0                # hauteur de la bande de sable à l'écran (bord avant compris)
var front_pad := 26.0              # tranche de sable vue à travers la vitre avant


func k(d: float) -> float:
	return clampf(d / DEPTH, 0.0, 1.0)


func scale(d: float) -> float:
	return 1.0 / (1.0 + (1.0 / FAR_SCALE - 1.0) * k(d))


## 0 devant, 1 au fond, en suivant la perspective (comme l'échelle).
func persp(d: float) -> float:
	return (1.0 - scale(d)) / (1.0 - FAR_SCALE)


func front_y() -> float:
	return size.y - front_pad


func back_y() -> float:
	return size.y - sand_h


func horizon() -> float:
	return (back_y() - front_y() * FAR_SCALE) / (1.0 - FAR_SCALE)


## Ligne du sol à cette profondeur.
func floor_y(d: float) -> float:
	var h := horizon()
	return h + (front_y() - h) * scale(d)


func project(p: Vector3) -> Vector2:
	var cx := size.x * 0.5
	return Vector2(cx + (p.x - cx) * lerpf(1.0, FAR_X, persp(p.z)), floor_y(p.z) - p.y * scale(p.z))


## Point de l'écran -> position à une profondeur donnée.
func unproject(screen: Vector2, d: float) -> Vector3:
	var cx := size.x * 0.5
	var x := cx + (screen.x - cx) / lerpf(1.0, FAR_X, persp(d))
	return Vector3(x, (floor_y(d) - screen.y) / scale(d), d)


## Profondeur du sable touché à cette hauteur d'écran.
func depth_at(screen_y: float) -> float:
	var h := horizon()
	var s := clampf((screen_y - h) / (front_y() - h), FAR_SCALE, 1.0)
	return (1.0 / s - 1.0) / (1.0 / FAR_SCALE - 1.0) * DEPTH


## Voile d'eau entre la vitre et l'objet (0 = net, ~0,6 = au fond).
func fog(d: float) -> float:
	return k(d) * 0.6


func order(d: float) -> int:
	return int((1.0 - k(d)) * 100.0)
