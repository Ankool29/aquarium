extends Node3D
## Essai 3D (prototype, à part du jeu) : le bac en vraie 3D vu de trois-quarts par une caméra fixe,
## avec les sprites PixelLab des guppys, crevettes et feuilles de Rotala posés dedans.
## Unités : centimètres. Bac intérieur 60 × 32 × 30 cm, eau jusqu'à 28 cm.
## x vers la droite, y vers le haut, z vers le spectateur (la vitre avant est à z = +15).

const W := 60.0
const H := 32.0
const D := 30.0
const WATER := 28.0
const MALE_MAP := [0, 7, 2, 5, 4, 3, 6, 1]
const FEMALE_MAP := [0, 7, 6, 5, 4, 3, 2, 1]

var cam: Camera3D
var face := Basis()                      # orientation des sprites : tournés vers la caméra
var cam_right := Vector3.RIGHT           # droite et fond de l'écran, à plat
var cam_back := Vector3.FORWARD
var sprite_shader: Shader
var fishes: Array = []                   # {node, mat, shadow, pos, target, yaw, speed, frames, map, size, phase}
var shrimps: Array = []                  # {node, mat, pos, target, yaw, t, wait}
var male_tex: Array[Texture2D] = []
var female_tex: Array[Texture2D] = []
var walk: Array = []
var noise := FastNoiseLite.new()


func _ready() -> void:
	sprite_shader = load("res://shaders/sprite3d.gdshader")
	noise.seed = 7
	noise.frequency = 0.08
	_environment()
	_camera()
	_tank()
	_sand()
	_rock(Vector3(14, 0, -4))
	for p in [Vector3(-22, 0, -8), Vector3(-12, 0, -11), Vector3(4, 0, -10), Vector3(22, 0, -9)]:
		_plant(p)
	for i in 8:
		male_tex.append(load("res://art/guppy/rot_%d.png" % i))
		female_tex.append(load("res://art/guppy_f/rot_%d.png" % i))
		var w: Array[Texture2D] = []
		for j in 8:
			w.append(load("res://art/shrimp/walk_%d_%d.png" % [i, j]))
		walk.append(w)
	for i in 6:
		_fish(i < 3)
	for i in 8:
		_shrimp()
	_ui()


# --- Lumière, ambiance, caméra ----------------------------------------------------

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.66)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = false
	env.fog_light_color = Color(0.16, 0.30, 0.36)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()                 # la rampe d'éclairage, au-dessus du bac
	sun.rotation_degrees = Vector3(-72, 20, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()                       # lueur bleutée dans l'eau
	lamp.position = Vector3(0, WATER - 4, 0)
	lamp.light_color = Color(0.5, 0.8, 0.9)
	lamp.light_energy = 0.5
	lamp.omni_range = 50.0
	add_child(lamp)


func _camera() -> void:
	# vue de trois-quarts : 30° sur le côté, 24° au-dessus
	var target := Vector3(0, 12.5, 2)
	var dist := 74.0
	var az := deg_to_rad(28.0)
	var el := deg_to_rad(24.0)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.position = target + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * dist
	add_child(cam)
	cam.look_at(target)
	var to_cam := cam.position - target
	to_cam.y = 0.0
	var back := to_cam.normalized()
	cam_right = Vector3.UP.cross(back).normalized()
	cam_back = -back
	face = Basis(cam_right, Vector3.UP, back)


# --- Bac, sable, roche ------------------------------------------------------------

func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = mat
	add_child(m)
	return m


func _tank() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.92, 0.95, 0.07)
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := 0.3
	_box(Vector3(W, H, t), Vector3(0, H / 2, D / 2), glass)          # vitre avant
	_box(Vector3(W, H, t), Vector3(0, H / 2, -D / 2), glass)         # vitre arrière
	_box(Vector3(t, H, D), Vector3(-W / 2, H / 2, 0), glass)
	_box(Vector3(t, H, D), Vector3(W / 2, H / 2, 0), glass)
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.08, 0.09, 0.1)
	frame.roughness = 0.4
	for y in [0.0, H]:                                                 # cadre noir haut et bas
		_box(Vector3(W + 0.8, 0.8, 0.8), Vector3(0, y, D / 2), frame)
		_box(Vector3(W + 0.8, 0.8, 0.8), Vector3(0, y, -D / 2), frame)
		_box(Vector3(0.8, 0.8, D + 0.8), Vector3(-W / 2, y, 0), frame)
		_box(Vector3(0.8, 0.8, D + 0.8), Vector3(W / 2, y, 0), frame)
	var water := StandardMaterial3D.new()                              # volume d'eau teinté
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.18, 0.48, 0.55, 0.16)
	water.roughness = 0.1
	water.metallic_specular = 0.6
	_box(Vector3(W - 0.4, WATER, D - 0.4), Vector3(0, WATER / 2, 0), water)
	var wood := StandardMaterial3D.new()                               # meuble sous le bac
	wood.albedo_color = Color(0.30, 0.20, 0.13)
	wood.roughness = 0.8
	_box(Vector3(W + 6, 40, D + 6), Vector3(0, -20.4, 0), wood)
	var wall := StandardMaterial3D.new()                               # mur de la pièce
	wall.albedo_color = Color(0.22, 0.19, 0.17)
	_box(Vector3(260, 160, 1), Vector3(0, 30, -D / 2 - 25), wall)
	var lid := StandardMaterial3D.new()                                # rampe d'éclairage
	lid.albedo_color = Color(0.12, 0.13, 0.14)
	lid.emission_enabled = true
	lid.emission = Color(1.0, 0.96, 0.85)
	lid.emission_energy_multiplier = 0.0
	_box(Vector3(W - 6, 1.2, 6), Vector3(0, H + 2.5, -3), lid)
	for x in [-W / 2 + 5, W / 2 - 5]:
		_box(Vector3(0.6, 2.5, 0.6), Vector3(x, H + 1.2, -3), lid)


func sand_h(x: float, z: float) -> float:
	# le sable monte vers le fond, avec de petites bosses
	return 4.0 + (-z / D + 0.5) * 4.0 + noise.get_noise_2d(x, z) * 1.0


func _sand() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 60
	var nz := 30
	for i in nx:
		for j in nz:
			var quad := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x := -W / 2 + 0.2 + (W - 0.4) * float(i + k[0]) / nx
				var z := -D / 2 + 0.2 + (D - 0.4) * float(j + k[1]) / nz
				quad.append(Vector3(x, sand_h(x, z), z))
			for idx in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(quad[idx])
	# face avant du sable, vue à travers la vitre
	for i in nx:
		var x0 := -W / 2 + 0.2 + (W - 0.4) * float(i) / nx
		var x1 := -W / 2 + 0.2 + (W - 0.4) * float(i + 1) / nx
		var z := D / 2 - 0.2
		var a := Vector3(x0, sand_h(x0, z), z)
		var b := Vector3(x1, sand_h(x1, z), z)
		for v in [a, Vector3(x0, 0, z), Vector3(x1, 0, z), a, Vector3(x1, 0, z), b]:
			st.add_vertex(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sand3d.gdshader")
	m.material_override = mat
	add_child(m)


func _rock(at: Vector3) -> void:
	var s := SphereMesh.new()
	s.radial_segments = 14
	s.rings = 8
	var mdt := MeshDataTool.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.get_mesh_arrays())
	mdt.create_from_surface(am, 0)
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		v *= 1.0 + noise.get_noise_3d(v.x * 9, v.y * 9, v.z * 9) * 0.35
		v.y = maxf(v.y, -0.2)
		mdt.set_vertex(i, v * Vector3(9, 6, 7))
	am.clear_surfaces()
	mdt.commit_to_surface(am)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.35, 0.30)
	mat.roughness = 0.95
	m.material_override = mat
	m.position = at + Vector3(0, sand_h(at.x, at.z) - 0.5, 0)
	add_child(m)


# --- Plantes : tiges et feuilles PixelLab ------------------------------------------

func _plant(base: Vector3) -> void:
	var leaves: Array[Transform3D] = []
	var leaf_custom: Array[Color] = []
	var segs: Array[Transform3D] = []
	var seg_custom: Array[Color] = []
	var leaf_tex: Texture2D = load("res://art/rotala/leaf_3.png")
	for s in 9:
		var p := base + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.0, 2.0))
		p.y = sand_h(p.x, p.z) - 0.3
		var lean := Vector3(randf_range(-0.12, 0.12), 1, randf_range(-0.08, 0.08)).normalized()
		var h := randf_range(14.0, 23.0)
		var n := int(h / 0.55)
		var ph := randf() * TAU
		for k in n:
			var q := p + lean * 0.55
			lean = (lean + Vector3(randf_range(-0.03, 0.03), 0, randf_range(-0.03, 0.03))).normalized()
			var hk := float(k) / n
			var d := q - p
			var y := d.normalized()
			var x := y.cross(Vector3.FORWARD).normalized()
			segs.append(Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3(1, d.length(), 1)), (p + q) * 0.5))
			seg_custom.append(Color(hk, ph, 0, 0))
			if k % 1 == 0 and k > 1:
				for side: float in [-1.0, 1.0]:
					var around: Vector3 = Vector3(cos(k * 1.57), 0, sin(k * 1.57)) * side * 0.55
					var lp: Vector3 = q + around
					var sc := lerpf(0.8, 1.15, hk)
					leaves.append(Transform3D(face.scaled(Vector3(1.8, 0.9, 1) * sc), lp))
					var tone := lerpf(0.75, 1.1, hk) * randf_range(0.9, 1.05)
					leaf_custom.append(Color(hk, ph, 0, tone))
			p = q
	# tiges : petites boîtes fines
	var stem_mat := ShaderMaterial.new()
	stem_mat.shader = load("res://shaders/sprite3d.gdshader")
	var white := ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_RGBA8, PackedByteArray([255, 255, 255, 255])))
	stem_mat.set_shader_parameter("tex", white)
	stem_mat.set_shader_parameter("tint", Color(0.30, 0.48, 0.22))
	stem_mat.set_shader_parameter("sway", 0.5)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 1, 0.14)
	_multimesh(bm, stem_mat, segs, seg_custom, false)
	var leaf_mat := ShaderMaterial.new()
	leaf_mat.shader = sprite_shader
	leaf_mat.set_shader_parameter("tex", leaf_tex)
	leaf_mat.set_shader_parameter("tex_w", 32.0)
	leaf_mat.set_shader_parameter("sway", 0.5)
	_multimesh(QuadMesh.new(), leaf_mat, leaves, leaf_custom, true)


func _multimesh(mesh: Mesh, mat: Material, xf: Array[Transform3D], custom: Array[Color], colors: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, custom[i])
		if colors:
			var t := custom[i].a
			mm.set_instance_color(i, Color(t, t, t))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)


# --- Guppys et crevettes ------------------------------------------------------------

func _sprite(tex: Texture2D, size: Vector2) -> Array:
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = sprite_shader
	mat.set_shader_parameter("tex", tex)
	mat.set_shader_parameter("tex_w", float(tex.get_width()))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return [m, mat]


func _rand_point() -> Vector3:
	var x := randf_range(-W / 2 + 6, W / 2 - 6)
	var z := randf_range(-D / 2 + 4, D / 2 - 4)
	return Vector3(x, randf_range(sand_h(x, z) + 4.0, WATER - 3.0), z)


func _fish(male: bool) -> void:
	var tex := male_tex if male else female_tex
	# le mâle fait ~3 cm (92 px sur 128), la femelle ~4,5 cm (92 px sur 160)
	var size := Vector2(4.2, 4.2) if male else Vector2(7.8, 7.8)
	var s := _sprite(tex[0], size)
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x * 0.6, size.x * 0.3)
	sh.mesh = pm
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/blob_shadow.gdshader")
	sh.material_override = smat
	add_child(sh)
	var p := _rand_point()
	fishes.append({"node": s[0], "mat": s[1], "shadow": sh, "pos": p, "target": _rand_point(), "yaw": randf() * TAU,
		"speed": 5.0, "frames": tex, "map": MALE_MAP if male else FEMALE_MAP, "phase": randf() * TAU, "wait": 0.0})


func _shrimp() -> void:
	var s := _sprite(walk[0][0], Vector2(3.6, 3.6))
	var x := randf_range(-W / 2 + 4, W / 2 - 4)
	var z := randf_range(-D / 2 + 3, D / 2 - 3)
	shrimps.append({"node": s[0], "mat": s[1], "pos": Vector3(x, sand_h(x, z), z), "target": Vector3(x, 0, z),
		"yaw": randf() * TAU, "t": randf() * 8.0, "wait": randf() * 4.0})


## Angle du cap vu de la caméra : 0 = vers la droite de l'écran, 90° = vers le fond.
func _sector(yaw: float) -> int:
	var h := Vector3(cos(yaw), 0, -sin(yaw))                  # cap dans le monde (yaw 90° = vers le fond)
	var rel := atan2(h.dot(cam_back), h.dot(cam_right))
	return int(round(wrapf(rad_to_deg(rel), 0.0, 360.0) / 45.0)) % 8


func _process(delta: float) -> void:
	for f in fishes:
		var to: Vector3 = f.target - f.pos
		if to.length() < 2.0:
			f.wait = randf_range(0.0, 1.5)
			f.target = _rand_point()
		if f.wait > 0.0:
			f.wait -= delta
		var want := atan2(-to.z, to.x)
		f.yaw = rotate_toward(f.yaw, want, 1.8 * delta)
		var spd: float = 0.0 if f.wait > 0.0 else f.speed
		var fwd := Vector3(cos(f.yaw), 0, -sin(f.yaw))
		f.pos += fwd * spd * delta
		f.pos.y = move_toward(f.pos.y, f.target.y, 2.0 * delta)
		f.phase += delta * (6.0 + spd * 1.5)
		var sec := _sector(f.yaw)
		var fr: Texture2D = f.frames[f.map[sec]]
		f.mat.set_shader_parameter("tex", fr)
		var side := absf(cos(deg_to_rad(sec * 45.0)))
		f.mat.set_shader_parameter("tail_dir", 1.0 if sec <= 2 or sec >= 6 else -1.0)
		f.mat.set_shader_parameter("amplitude", (1.0 + spd * 0.4) * side)
		f.mat.set_shader_parameter("phase", -f.phase)
		var depth_tint := lerpf(1.0, 0.8, (D / 2 - f.pos.z) / D)        # plus sombre au fond
		f.mat.set_shader_parameter("tint", Color(depth_tint, depth_tint, depth_tint))
		f.node.transform = Transform3D(face, f.pos)
		var g := sand_h(f.pos.x, f.pos.z)
		f.shadow.position = Vector3(f.pos.x, g + 0.05, f.pos.z)
		f.shadow.material_override.set_shader_parameter("strength", clampf(0.35 - (f.pos.y - g) * 0.01, 0.08, 0.35))
	for s in shrimps:
		var to: Vector3 = s.target - s.pos
		to.y = 0.0
		var moving := false
		if s.wait > 0.0:
			s.wait -= delta
		elif to.length() < 0.5:
			s.wait = randf_range(1.0, 5.0)
			var x := clampf(s.pos.x + randf_range(-10, 10), -W / 2 + 3, W / 2 - 3)
			var z := clampf(s.pos.z + randf_range(-6, 6), -D / 2 + 3, D / 2 - 3)
			s.target = Vector3(x, 0, z)
		else:
			moving = true
			s.yaw = atan2(-to.z, to.x)
			s.pos += to.normalized() * minf(1.6 * delta, to.length())
		s.pos.y = sand_h(s.pos.x, s.pos.z)
		s.t += delta * (10.0 if moving else 3.0)
		var sec := _sector(s.yaw)
		s.mat.set_shader_parameter("tex", walk[MALE_MAP[sec]][int(s.t) % 8])
		s.node.transform = Transform3D(face, s.pos + Vector3(0, 1.0, 0))


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var b := Button.new()
	b.text = "Retour au bac"
	b.position = Vector2(12, 12)
	b.custom_minimum_size = Vector2(160, 48)
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/tank.tscn"))
	layer.add_child(b)
	var l := Label.new()
	l.text = "Essai 3D : décor en 3D, animaux et plantes en sprites PixelLab, caméra fixe de trois-quarts."
	l.position = Vector2(190, 24)
	layer.add_child(l)
