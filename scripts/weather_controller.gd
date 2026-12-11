extends Node

enum Weather { CLEAR, RAIN, FOG }

@export var current_weather: Weather = Weather.CLEAR
var _rain_particles: GPUParticles3D
var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D

func _ready() -> void:
	_world_environment = get_parent().get_node_or_null("WorldEnvironment")
	_sun = get_parent().get_node_or_null("Sun")
	get_tree().create_timer(0.1).timeout.connect(_initialize_weather, CONNECT_ONE_SHOT)

func _initialize_weather() -> void:
	_create_rain()
	apply_weather()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			set_weather(Weather.CLEAR)
		elif event.keycode == KEY_2:
			set_weather(Weather.RAIN)
		elif event.keycode == KEY_3:
			set_weather(Weather.FOG)

func set_weather(value: Weather) -> void:
	current_weather = value
	apply_weather()

func apply_weather() -> void:
	if not is_inside_tree():
		return
	if _rain_particles:
		_rain_particles.emitting = current_weather == Weather.RAIN
	if _world_environment and _world_environment.environment:
		var env := _world_environment.environment
		env.fog_enabled = current_weather == Weather.FOG
		env.fog_density = 0.018 if current_weather == Weather.FOG else 0.0
		env.ambient_light_energy = 0.42 if current_weather == Weather.RAIN else 0.65
	if _sun:
		_sun.light_energy = 0.55 if current_weather == Weather.RAIN else 1.15

func _create_rain() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "Rain"
	_rain_particles.amount = 900
	_rain_particles.lifetime = 1.3
	_rain_particles.emitting = false
	var particle_mesh := BoxMesh.new()
	particle_mesh.size = Vector3(0.025, 0.45, 0.025)
	var particle_material := StandardMaterial3D.new()
	particle_material.albedo_color = Color(0.65, 0.76, 0.9, 0.55)
	particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle_mesh.material = particle_material
	_rain_particles.draw_pass_1 = particle_mesh
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.02, -1.0, 0.0)
	process.initial_velocity_min = 17.0
	process.initial_velocity_max = 24.0
	process.gravity = Vector3(0, -9.8, 0)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(28, 12, 28)
	_rain_particles.process_material = process
	_rain_particles.position = Vector3(0, 10, 0)
	get_parent().add_child(_rain_particles)
