class_name Fish
extends Node2D
## Un poisson qui nage en 2.5D : position (x, hauteur, profondeur), cap qui tourne en douceur,
## 8 vues PixelLab choisies selon le cap (le demi-tour passe par la vue de face ou de dos),
## corps qui ondule par shader, ombre sur le sable, taille et voile selon la profondeur.
## Le « cerveau » (classe fille) choisit les buts via decide() ; ce script s'occupe du mouvement.

const MAX_SPEED := 95.0          # px / s en nage rapide
const CRUISE := 42.0
const ACCEL := 60.0
const TURN_RATE := 3.2           # rad / s à faible vitesse
const ARRIVE := 70.0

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
var body_scale := 1.0            # taille du poisson (mâle plus petit que la femelle)
var vigor := 1.0                 # 1 = en forme ; plus bas, nage molle
var sigmoid := 0.0               # parade en S (0 à 1)
var dead := false
var burst := 0.0                 # fuite éclair (C-start) : accélération et virage très vifs
var alarm := 0.0                 # secondes d'agitation après une frayeur : banc plus serré
var foreshorten := true          # les vues trois-quarts PixelLab du mâle ressemblent au profil : on les raccourcit
# vue PixelLab pour chaque secteur de 45° du cap (0 = vers la droite, sens horaire vu de dessus)
var frame_by_sector := [0, 7, 2, 5, 4, 3, 6, 1]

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
	decide()


## Choix d'un nouveau but ; remplacé par le cerveau de chaque espèce.
func decide() -> void:
	wander(bounds_min, bounds_max, CRUISE)


func wander(lo: Vector3, hi: Vector3, spd: float) -> void:
	target = Vector3(randf_range(lo.x, hi.x), randf_range(lo.y, hi.y), randf_range(lo.z, hi.z))
	speed_goal = randf_range(spd * 0.6, spd * 1.4)


## Fuite éclair loin de `from` (C-start), force k de 0 à 1 (accoutumance).
func startle(from: Vector3, k: float) -> void:
	if dead or k < 0.15:
		return
	var away := pos - from
	away.y *= 0.3
	if away.length() < 1.0:
		away = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	target = (pos + away.normalized() * 220.0 * k).clamp(bounds_min, bounds_max)
	speed_goal = MAX_SPEED * lerpf(1.0, 1.5, k)
	pause_left = 0.0
	burst = randf_range(0.6, 1.0) * k
	alarm = maxf(alarm, 30.0 * k)


func go_to_world(p: Vector3, spd: float) -> void:
	target = p.clamp(bounds_min, bounds_max)
	speed_goal = spd
	pause_left = 0.0


## Appelé à chaque image avant le mouvement (cerveau).
func think(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	think(delta)
	alarm = maxf(alarm - delta, 0.0)
	if dead:
		_sink(delta)
		_draw_fish()
		return
	var to := target - pos
	var flat := Vector2(to.x, to.z)
	var dist := to.length()
	var want := 0.0
	if pause_left > 0.0:
		pause_left -= delta
		if pause_left <= 0.0:
			decide()
	elif dist < 14.0:
		if randf() < 0.45:
			pause_left = randf_range(0.8, 3.0)
		else:
			decide()
	else:
		var hurry := speed_goal > MAX_SPEED * 1.05 or burst > 0.0      # chasse ou fuite : pas de freinage à l'arrivée
		want = speed_goal * (1.0 if hurry else minf(dist / ARRIVE, 1.0)) * lerpf(0.35, 1.0, vigor)
		if flat.length() > 4.0:
			var goal_yaw := atan2(flat.y, flat.x)
			var rate := TURN_RATE * lerpf(1.0, 0.55, minf(speed / MAX_SPEED, 1.0)) * (5.0 if burst > 0.0 else 1.0)
			yaw = rotate_toward(yaw, goal_yaw, rate * delta)
			want *= lerpf(0.45, 1.0, (cos(angle_difference(yaw, goal_yaw)) + 1.0) * 0.5)
	var prev := speed
	speed = move_toward(speed, want, ACCEL * delta * (10.0 if burst > 0.0 else 1.0))
	if burst > 0.0:
		burst -= delta
		effort = 1.0
	var dv := 2.5 if speed_goal >= MAX_SPEED * 0.65 or burst > 0.0 else 1.0   # pressé : il monte et plonge plus vite
	var vy_goal := clampf(to.y, -40.0, 40.0) * 0.6
	if dv > 1.0:
		vy_goal = to.y / maxf(dist, 1.0) * maxf(speed, 50.0)   # plongée franche vers le but
	vy = move_toward(vy, vy_goal if want > 0.0 else 0.0, 50.0 * dv * delta)
	pos += Vector3(cos(yaw), 0.0, sin(yaw)) * speed * delta + Vector3(0, vy * delta, 0)
	pos = pos.clamp(bounds_min, bounds_max)

	var accel := (speed - prev) / maxf(delta, 0.001)
	effort = lerpf(effort, clampf(0.25 + speed / MAX_SPEED * 0.6 + accel / ACCEL * 0.5, 0.15, 1.0), 4.0 * delta)
	phase += delta * (4.0 + effort * 9.0 + sigmoid * 14.0) * lerpf(0.5, 1.0, vigor)
	_draw_fish()


## Poisson mort : il se couche sur le flanc et coule lentement.
func _sink(delta: float) -> void:
	speed = 0.0
	effort = 0.0
	yaw = 0.0 if cos(yaw) >= 0.0 else PI
	pos.y = maxf(pos.y - 25.0 * delta, 6.0)


func _draw_fish() -> void:
	# vue principale = secteur de 45° le plus proche ; près de la frontière, on trame avec la vue voisine
	var f := wrapf(rad_to_deg(yaw), 0.0, 360.0) / 45.0
	var sector := int(round(f)) % 8
	var frac: float = f - roundf(f)                     # -0,5 à 0,5
	var other := (sector + (1 if frac > 0.0 else 7)) % 8
	var bl := 0.5 * smoothstep(0.2, 0.5, absf(frac))
	sprite.texture = frames[frame_by_sector[sector]]
	mat.set_shader_parameter("tex_b", frames[frame_by_sector[other]])
	mat.set_shader_parameter("blend", 0.0 if dead else bl)
	var side := absf(cos(yaw))                  # 1 de profil, 0 de face / de dos
	var facing_right := cos(yaw) >= 0.0
	mat.set_shader_parameter("tail_dir", 1.0 if facing_right else -1.0)
	mat.set_shader_parameter("amplitude", (0.8 + effort * 3.4) * side * vigor)
	mat.set_shader_parameter("fan", effort)
	mat.set_shader_parameter("phase", -phase * 2.0)
	mat.set_shader_parameter("sigmoid", sigmoid * side)
	var pitch := clampf(vy / maxf(speed + 10.0, 10.0), -1.0, 1.0) * 0.28 * side
	sprite.rotation = -pitch if facing_right else pitch
	var sx_a := 0.72 if (foreshorten and sector % 2 == 1) else 1.0
	var sx_b := 0.72 if (foreshorten and other % 2 == 1) else 1.0
	sprite.scale.x = lerpf(sx_a, sx_b, bl)
	# 0 : profil ou trois-quarts ; 1 : de dos (on voit surtout la queue) ; 2 : de face (surtout le corps)
	mat.set_shader_parameter("view_mode", 1 if sector == 2 else (2 if sector == 6 else 0))
	if dead:
		sprite.rotation = PI if facing_right else -PI    # ventre en l'air
		sprite.modulate = Color(0.75, 0.75, 0.72)

	var s := view.scale(pos.z) * body_scale
	scale = Vector2(s, s)
	position = view.project(pos)
	z_index = view.order(pos.z)
	mat.set_shader_parameter("fog", view.fog(pos.z))

	var near := 1.0 - clampf(pos.y / 450.0, 0.0, 1.0)
	shadow.position = Vector2(position.x, view.floor_y(pos.z) - 2.0)
	shadow.scale = Vector2(s * lerpf(1.3, 0.8, near), s * 0.5)
	shadow.modulate = Color(0, 0, 0, 0.32 * near * near)
