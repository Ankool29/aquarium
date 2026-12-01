class_name Fish
extends Node2D
## Un poisson qui nage en 2.5D : position (x, hauteur, profondeur), cap qui tourne en douceur,
## 8 vues PixelLab choisies selon le cap (le demi-tour passe par la vue de face ou de dos),
## corps qui ondule par shader, ombre sur le sable, taille et brume selon la profondeur.

const MAX_SPEED := 95.0          # px / s en nage rapide
const CRUISE := 42.0
const ACCEL := 60.0
const TURN_RATE := 3.2           # rad / s à faible vitesse
const ARRIVE := 70.0
# vue PixelLab pour chaque secteur de 45° du cap (0 = vers la droite, sens horaire vu de dessus)
const FRAME_BY_SECTOR := [0, 7, 2, 5, 4, 3, 6, 1]

var view: DepthView
var bounds_min := Vector3(70, 40, 30)
var bounds_max := Vector3(1210, 560, 370)
var pos := Vector3(640, 200, 150)
var yaw := 0.0                   # cap dans le plan horizontal : 0 = droite, PI/2 = vers le fond
var speed := 20.0
var vy := 0.0
var target := Vector3(640, 200, 150)
var speed_goal := CRUISE
var pause_left := 0.0
var phase := 0.0
var effort := 0.0                # 0 = glisse, 1 = nage à fond

var frames: Array[Texture2D] = []
var sprite: Sprite2D
var mat: ShaderMaterial
var shadow: Sprite2D


func setup(textures: Array[Texture2D], shadow_tex: Texture2D) -> void:
	frames = textures
	sprite = Sprite2D.new()
	sprite.texture = frames[0]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/fish_swim.gdshader")
	mat.set_shader_parameter("tex_size", Vector2(frames[0].get_width(), frames[0].get_height()))
	sprite.material = mat
	add_child(sprite)
	shadow = Sprite2D.new()
	shadow.texture = shadow_tex
	shadow.top_level = true
	shadow.z_as_relative = false
	shadow.z_index = -8
	add_child(shadow)
	_pick_target()


func go_to(screen: Vector2) -> void:
	var p := view.unproject(screen, pos.z)
	target = p.clamp(bounds_min, bounds_max)
	speed_goal = MAX_SPEED
	pause_left = 0.0


func _pick_target() -> void:
	target = Vector3(randf_range(bounds_min.x, bounds_max.x), randf_range(bounds_min.y, bounds_max.y),
			randf_range(bounds_min.z, bounds_max.z))
	speed_goal = randf_range(CRUISE * 0.6, CRUISE * 1.4)


func _process(delta: float) -> void:
	var to := target - pos
	var flat := Vector2(to.x, to.z)
	var dist := to.length()
	var want := 0.0
	if pause_left > 0.0:
		pause_left -= delta
		if pause_left <= 0.0:
			_pick_target()
	elif dist < 14.0:
		if randf() < 0.45:
			pause_left = randf_range(0.8, 3.0)
		else:
			_pick_target()
	else:
		want = speed_goal * minf(dist / ARRIVE, 1.0)
		# le cap tourne vers le but, plus vite quand le poisson va lentement
		if flat.length() > 4.0:
			var goal_yaw := atan2(flat.y, flat.x)
			var rate := TURN_RATE * lerpf(1.0, 0.55, minf(speed / MAX_SPEED, 1.0))
			yaw = rotate_toward(yaw, goal_yaw, rate * delta)
			# il ralentit pour tourner serré
			want *= lerpf(0.45, 1.0, (cos(angle_difference(yaw, goal_yaw)) + 1.0) * 0.5)
	var prev := speed
	speed = move_toward(speed, want, ACCEL * delta)
	vy = move_toward(vy, clampf(to.y, -40.0, 40.0) * (0.6 if want > 0.0 else 0.0), 50.0 * delta)
	pos += Vector3(cos(yaw), 0.0, sin(yaw)) * speed * delta + Vector3(0, vy * delta, 0)
	pos = pos.clamp(bounds_min, bounds_max)

	# effort de nage : fort quand il accélère, faible quand il glisse
	var accel := (speed - prev) / maxf(delta, 0.001)
	effort = lerpf(effort, clampf(0.25 + speed / MAX_SPEED * 0.6 + accel / ACCEL * 0.5, 0.15, 1.0), 4.0 * delta)
	phase += delta * (4.0 + effort * 9.0)
	_draw_fish()


func _draw_fish() -> void:
	var deg := wrapf(rad_to_deg(yaw), 0.0, 360.0)
	var sector := int(round(deg / 45.0)) % 8
	var frame: int = FRAME_BY_SECTOR[sector]
	sprite.texture = frames[frame]
	var side := absf(cos(yaw))                  # 1 de profil, 0 de face / de dos
	var facing_right := cos(yaw) >= 0.0
	mat.set_shader_parameter("tail_dir", 1.0 if facing_right else -1.0)
	mat.set_shader_parameter("amplitude", (0.8 + effort * 3.4) * side)
	mat.set_shader_parameter("fan", effort)
	mat.set_shader_parameter("phase", -phase * 2.0)
	# inclinaison quand il monte ou descend (seulement de profil)
	var pitch := clampf(vy / maxf(speed + 10.0, 10.0), -1.0, 1.0) * 0.28 * side
	sprite.rotation = -pitch if facing_right else pitch

	var s := view.scale(pos.z)
	scale = Vector2(s, s)
	position = view.project(pos)
	z_index = view.order(pos.z)
	mat.set_shader_parameter("fog", view.fog(pos.z))

	# ombre : sur le sable, plus nette et plus sombre quand le poisson est près du fond
	var near := 1.0 - clampf(pos.y / 450.0, 0.0, 1.0)
	shadow.position = Vector2(position.x, view.floor_y(pos.z) - 2.0)
	shadow.scale = Vector2(s * lerpf(1.3, 0.8, near), s * 0.5)
	shadow.modulate = Color(0, 0, 0, 0.32 * near * near)
