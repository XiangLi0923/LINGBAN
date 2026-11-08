extends Node3D
signal touched

var pet: Node3D
var body: MeshInstance3D
var decoration: Node3D
var eyes: Array = []
var elapsed = 0.0
var bounce = 0.0
var travelling = false
var preview_form = ""
var current_data: Dictionary = {}
var font: SystemFont
var soft_shader: Shader

func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei"])
	var environment = WorldEnvironment.new()
	var settings = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("eef3ed")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("f5f4e4")
	settings.ambient_light_energy = 0.45
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = settings
	add_child(environment)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -24, 0)
	sun.light_color = Color("fff1d2")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 16.0
	add_child(sun)
	var camera = Camera3D.new()
	camera.position = Vector3(0, 5.4, 10)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.2
	add_child(camera)
	camera.look_at(Vector3(0, 0.9, 0))
	camera.current = true
	var island = CylinderMesh.new()
	island.top_radius = 3.65
	island.bottom_radius = 3.25
	island.height = 0.55
	mesh(self, island, Vector3(0, -0.42, 0), Vector3.ONE, Color("bdd4b8"))
	var top = CylinderMesh.new()
	top.top_radius = 3.64
	top.bottom_radius = 3.64
	top.height = 0.08
	mesh(self, top, Vector3(0, -0.1, 0), Vector3.ONE, Color("d8e5c7"))
	for i in range(10):
		var angle = float(i) * TAU / 10.0
		var position_on_ring = Vector3(cos(angle) * 2.75, 0, sin(angle) * 2.25)
		if position_on_ring.z < 0.5:
			flower(position_on_ring, i)
	for i in range(4):
		var pebble = sphere(self, Vector3(-0.7 + i * 0.48, 0.02, 1.75), Vector3(0.35, 0.08, 0.24), Color("f8f5e6"))
		pebble.rotation.y = i * 0.3
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.09
	trunk.bottom_radius = 0.12
	trunk.height = 0.9
	mesh(self, trunk, Vector3(-2.5, 0.42, -1.15), Vector3.ONE, Color("b8a17d"))
	sphere(self, Vector3(-2.5, 1.1, -1.15), Vector3(0.75, 0.9, 0.7), Color("a4c9ad"))
	sphere(self, Vector3(-2.2, 1.25, -1.15), Vector3(0.55, 0.65, 0.55), Color("b5d7ad"))
	var house = BoxMesh.new()
	house.size = Vector3(0.95, 0.65, 0.7)
	mesh(self, house, Vector3(2.25, 0.28, -1.2), Vector3.ONE, Color("ead8ba"))
	var roof = PrismMesh.new()
	roof.size = Vector3(1.18, 0.65, 0.9)
	mesh(self, roof, Vector3(2.25, 0.88, -1.2), Vector3.ONE, Color("c5b5aa"))
	pet = make_pet(Vector3(0, 1.05, 0), Color("8ac9db"), 1.0, true)
	decoration = Node3D.new()
	pet.add_child(decoration)
	var grey = make_pet(Vector3(-1.7, 0.48, -0.9), Color("c8c6d8"), 0.46, false)
	var blue = make_pet(Vector3(1.55, 0.48, -1.05), Color("a6d8cf"), 0.43, false)
	nametag(grey, "小灰 · 系统居民")
	nametag(blue, "小蓝 · 系统居民")

func material(color: Color) -> ShaderMaterial:
	if soft_shader == null:
		soft_shader = Shader.new()
		soft_shader.code = "shader_type spatial; render_mode unshaded; uniform vec4 tint : source_color; void fragment() { float light = 0.62 + 0.32 * max(dot(normalize(NORMAL), normalize(vec3(-0.4,0.8,1.0))), 0.0); ALBEDO = tint.rgb * light; }"
	var result = ShaderMaterial.new()
	result.shader = soft_shader
	result.set_shader_parameter("tint", color)
	return result

func mesh(parent: Node3D, shape: Mesh, position_value: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance = MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material(color)
	instance.position = position_value
	instance.scale = size
	parent.add_child(instance)
	return instance

func sphere(parent: Node3D, position_value: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape = SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 32
	shape.rings = 16
	return mesh(parent, shape, position_value, size, color)

func make_pet(position_value: Vector3, color: Color, size: float, interactive: bool) -> Node3D:
	var root = Node3D.new()
	root.position = position_value
	root.scale = Vector3.ONE * size
	add_child(root)
	var pet_body = sphere(root, Vector3.ZERO, Vector3(0.91, 0.91, 0.84), color)
	if interactive:
		body = pet_body
	for side in [-1, 1]:
		sphere(root, Vector3(side * 0.32, 0.21, 0.71), Vector3(0.26, 0.3, 0.16), Color("fffdf1"))
		var pupil = sphere(root, Vector3(side * 0.32, 0.22, 0.855), Vector3(0.113, 0.16, 0.065), Color("28434c"))
		sphere(root, Vector3(side * 0.32 - 0.025, 0.27, 0.91), Vector3.ONE * 0.035, Color.WHITE)
		sphere(root, Vector3(side * 0.48, -0.09, 0.75), Vector3(0.13, 0.065, 0.035), Color("e5b8af"))
		if interactive:
			eyes.append(pupil)
	sphere(root, Vector3(0, -0.16, 0.825), Vector3(0.08, 0.035, 0.025), Color("486674"))
	if interactive:
		var area = Area3D.new()
		var collision = CollisionShape3D.new()
		var shape = SphereShape3D.new()
		shape.radius = 1.05
		collision.shape = shape
		area.add_child(collision)
		root.add_child(area)
		area.input_event.connect(func(_camera, event, _position, _normal, _index):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				touched.emit())
	return root

func flower(position_value: Vector3, index: int) -> void:
	sphere(self, position_value + Vector3(0, 0.12, 0), Vector3(0.028, 0.17, 0.028), Color("92ae8c"))
	for i in range(5):
		var angle = i * TAU / 5
		sphere(self, position_value + Vector3(cos(angle) * 0.09, 0.29, sin(angle) * 0.09), Vector3(0.075, 0.03, 0.075), Color("f5dcba") if index % 2 else Color("eacbc8"))
	sphere(self, position_value + Vector3(0, 0.31, 0), Vector3(0.045, 0.03, 0.045), Color("e2b75a"))

func nametag(parent: Node3D, text: String) -> void:
	var label = Label3D.new()
	label.text = text
	label.font = font
	label.font_size = 44
	label.pixel_size = 0.007
	label.position = Vector3(0, 1.55, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("405852")
	label.outline_size = 6
	parent.add_child(label)

func update_pet(value: Dictionary, form_override: String = "") -> void:
	current_data = value
	travelling = not value.trip.is_empty()
	body.material_override.set_shader_parameter("tint", Color.from_string(value.color, Color.SKY_BLUE))
	for child in decoration.get_children():
		decoration.remove_child(child)
		child.queue_free()
	var form = form_override if not form_override.is_empty() else str(value.form)
	if form == "leaf":
		var leaf = sphere(decoration, Vector3(0.1, 1.02, 0), Vector3(0.14, 0.38, 0.08), Color("81b895"))
		leaf.rotation.z = -0.5
		sphere(decoration, Vector3(-0.12, 0.95, 0.03), Vector3(0.19, 0.11, 0.08), Color("a3c9a0"))
	elif form == "star":
		var star = sphere(decoration, Vector3(0, 1.02, 0), Vector3(0.2, 0.14, 0.13), Color("edc473"))
		star.rotation.z = 0.7
		for side in [-1, 1]:
			sphere(decoration, Vector3(side * 0.15, 0.93, 0), Vector3(0.1, 0.18, 0.08), Color("edc473"))

func react() -> void:
	bounce = 0.48

func _process(delta: float) -> void:
	if pet == null:
		return
	elapsed += delta
	bounce = move_toward(bounce, 0.0, delta * 0.85)
	var growth = minf(float(current_data.get("care", 0)), 12.0) * 0.003
	pet.position.y = 1.03 + sin(elapsed * 1.7) * 0.045 + abs(sin(bounce * 12)) * bounce
	pet.position.x = lerpf(pet.position.x, 0.7 if travelling else 0.0, minf(delta * 2, 1))
	pet.rotation.y = sin(elapsed * 0.8) * 0.10 + (0.25 if travelling else 0.0)
	pet.scale = Vector3(1 + growth + sin(elapsed * 1.7) * 0.015, 1 + growth - sin(elapsed * 1.7) * 0.012, 1 + growth)
	for i in range(eyes.size()):
		eyes[i].scale.y = 0.16 * (0.15 if fmod(elapsed + 1, 5.5) < 0.12 else 1.0)
