class_name Fish
extends Node2D
## Un poisson qui nage : pilotage « steering », virages en courbe, demi-tour animé,
## corps qui ondule par shader. Position calculée au sous-pixel, affichée au pixel de l'écran.

const MAX_SPEED := 95.0          # px logiques / s en nage rapide
const CRUISE := 45.0             # nage tranquille
const MAX_FORCE := 70.0          # accélération max (px/s²)
const ARRIVE_RADIUS := 80.0
const TURN_TIME := 0.28          # durée d'un demi-tour

var bounds := Rect2(60, 80, 1160, 500)
var pos := Vector2(640, 300)
var vel := Vector2(20, 0)
var target := Vector2(640, 300)
var speed_goal := CRUISE
var facing := 1.0                # 1 = vers la droite
var turn_t := 1.0                # avancement du demi-tour (1 = fini)
var pause_left := 0.0
var phase := 0.0
var depth := 1                   # 0 = derrière la plante, 1 = devant
var on_new_target: Callable      # appelé quand le poisson choisit un nouveau but

var sprite: Sprite2D
var mat: ShaderMaterial


func setup(tex: Texture2D) -> void:
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/fish_swim.gdshader")
	mat.set_shader_parameter("tex_size", Vector2(tex.get_width(), tex.get_height()))
	sprite.material = mat
	add_child(sprite)
	_pick_target()


func go_to(p: Vector2) -> void:
	target = Vector2(clampf(p.x, bounds.position.x, bounds.end.x), clampf(p.y, bounds.position.y, bounds.end.y))
	speed_goal = MAX_SPEED
	pause_left = 0.0


func _pick_target() -> void:
	target = Vector2(randf_range(bounds.position.x, bounds.end.x), randf_range(bounds.position.y, bounds.end.y))
	speed_goal = randf_range(CRUISE * 0.6, CRUISE * 1.3)
	if on_new_target.is_valid():
		on_new_target.call(self)


func _process(delta: float) -> void:
	var to := target - pos
	var dist := to.length()
	if pause_left > 0.0:
		pause_left -= delta
		vel = vel.move_toward(Vector2.ZERO, MAX_FORCE * 0.6 * delta)
		if pause_left <= 0.0:
			_pick_target()
	elif dist < 12.0:
		if randf() < 0.45:
			pause_left = randf_range(0.8, 3.0)   # s'arrête un moment, nageoires actives
		else:
			_pick_target()
	else:
		var want := speed_goal
		if dist < ARRIVE_RADIUS:
			want *= dist / ARRIVE_RADIUS        # ralentit en arrivant
		var desired := to / dist * want
		desired.y *= 0.6                        # un poisson monte et descend moins vite qu'il n'avance
		var steer := (desired - vel).limit_length(MAX_FORCE * delta)
		vel += steer
	pos += vel * delta

	# Demi-tour quand la vitesse change franchement de sens
	if turn_t >= 1.0 and absf(vel.x) > 8.0 and signf(vel.x) != facing:
		facing = signf(vel.x)
		turn_t = 0.0
	if turn_t < 1.0:
		turn_t = minf(turn_t + delta / TURN_TIME, 1.0)

	# Ondulation : fréquence liée à la vitesse, un petit battement même à l'arrêt
	var spd := vel.length()
	phase += delta * (3.0 + spd * 0.12)
	mat.set_shader_parameter("phase", -phase * 2.2)
	mat.set_shader_parameter("amplitude", 1.2 + minf(spd / MAX_SPEED, 1.0) * 2.3)

	# Affichage : retournement par écrasement, position arrondie au pixel physique (×2)
	var sx := facing
	if turn_t < 1.0:
		sx = -facing * cos(turn_t * PI)          # passe par 0 au milieu du demi-tour
	sprite.scale = Vector2(sx, 1.0)
	position = (pos * 2.0).round() / 2.0
