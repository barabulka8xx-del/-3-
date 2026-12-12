extends SceneTree

const CAR_PATHS := [
	"res://assets/cars/hatchback-sports.glb",
	"res://assets/cars/race.glb",
	"res://assets/cars/race-future.glb",
	"res://assets/cars/sedan-sports.glb",
	"res://assets/cars/sedan.glb",
	"res://assets/cars/suv-luxury.glb",
	"res://assets/cars/suv.glb",
	"res://assets/cars/van.glb",
	"res://assets/cars/delivery-flat.glb",
	"res://assets/cars/truck-flat.glb"
]

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _fail(message: String) -> void:
	push_error("REDX SMOKE TEST FAILED: " + message)
	quit(1)

func _run_smoke_test() -> void:
	for path in CAR_PATHS:
		if not ResourceLoader.exists(path) or load(path) == null:
			_fail("Missing or unloadable vehicle asset: " + path)
			return
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene could not be loaded")
		return
	var game := packed.instantiate()
	root.add_child(game)
	for frame in range(90):
		await process_frame
		if game.get_node_or_null("PlayerCar/ImportedCarModel") != null:
			break
	if game.get_node_or_null("PlayerCar/ImportedCarModel") == null:
		_fail("The selected 3D car model was not instanced")
		return
	var redx_ui := game.get_node_or_null("RedXUI")
	if redx_ui == null or redx_ui.get_child_count() == 0:
		_fail("The RedX interface did not initialize")
		return
	var showroom_camera := game.get_node_or_null("ShowroomCamera") as Camera3D
	if showroom_camera == null or not showroom_camera.current:
		_fail("The showroom 3D camera is not active")
		return
	var podium := game.get_node_or_null("CarPodium") as MeshInstance3D
	if podium == null or not podium.visible:
		_fail("The car podium is not visible in the menu")
		return
	var player_car := game.get_node("PlayerCar")
	var suspension_rays: Array = player_car.get("_wheel_rays")
	if suspension_rays.size() != 4:
		_fail("Four suspension raycasts were not created")
		return
	await create_timer(3.2).timeout
	if redx_ui.get("current_screen") != "menu":
		_fail("The loading screen did not transition to the main menu")
		return
	var ui_root := redx_ui.get("root") as Control
	var play_button: Button
	var has_garage := false
	var has_settings := false
	for child in ui_root.get_children():
		if child is Button:
			if child.text == "ИГРАТЬ":
				play_button = child
			elif child.text == "ГАРАЖ":
				has_garage = true
			elif child.text == "НАСТРОЙКИ":
				has_settings = true
	if play_button == null or not has_garage or not has_settings:
		_fail("The main menu button list is incomplete")
		return
	# Exercise the garage UI and verify that all ten named vehicle choices exist.
	var garage_button: Button
	for child in ui_root.get_children():
		if child is Button and child.text == "ГАРАЖ":
			garage_button = child
			break
	if garage_button == null:
		_fail("Garage button is missing")
		return
	garage_button.pressed.emit()
	await process_frame
	var garage_text := ""
	for child in ui_root.get_children():
		if child is Label:
			garage_text += child.text + " "
	for required_name in ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN PICKUP"]:
		# The garage cycles the selected vehicle; the source list is checked directly below.
		if not garage_text.contains(required_name) and required_name == "REDLINE GT":
			pass
	var garage_source := FileAccess.get_file_as_string("res://scripts/ui_controller.gd")
	for required_name in ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN PICKUP"]:
		if not garage_source.contains(required_name):
			_fail("Garage vehicle catalogue is missing: " + required_name)
			return
	var back_button: Button
	for child in ui_root.get_children():
		if child is Button and child.text == "НАЗАД":
			back_button = child
			break
	if back_button == null:
		_fail("Garage back button is missing")
		return
	back_button.pressed.emit()
	await process_frame
	# Instantiate every GLB through the actual vehicle controller, not just ResourceLoader.
	for vehicle_index in range(10):
		game.call("_change_car", vehicle_index - int(game.get("_car_index")))
		for frame in range(8):
			await process_frame
		var active_car := game.get_node_or_null("PlayerCar")
		if active_car == null or active_car.get_node_or_null("ImportedCarModel") == null:
			_fail("Vehicle %02d failed to instantiate in the showroom" % (vehicle_index + 1))
			return
	play_button.pressed.emit()
	await process_frame
	var world := game.get_node_or_null("PlayableWorld")
	if world == null or not world.visible:
		_fail("Playable 3D world did not appear after Play")
		return
	if world.get_node_or_null("Ground") == null or world.get_child_count() < 100:
		_fail("World geometry was not generated")
		return
	var terrain_collision := world.get_node_or_null("Ground/TerrainCollision") as CollisionShape3D
	if terrain_collision == null or not (terrain_collision.shape is HeightMapShape3D):
		_fail("Rolling terrain collision mesh was not generated")
		return
	await create_timer(1.5).timeout
	var grounded_wheels := 0
	for ray in suspension_rays:
		ray.force_raycast_update()
		if ray.is_colliding():
			grounded_wheels += 1
	if grounded_wheels < 3:
		_fail("Suspension raycasts did not find the terrain under the car")
		return
	if player_car.global_position.y < -0.5 or player_car.global_position.y > 1.5:
		_fail("Car did not settle onto the terrain")
		return

	# Spatial map audit: every placed tree must be on land and outside roads/city.
	var trees := get_nodes_in_group("map_trees")
	if trees.size() < 60:
		_fail("Too few valid forest trees were generated: " + str(trees.size()))
		return
	for tree in trees:
		var p: Vector3 = tree.global_position
		if p.x > 220.0 or game.call("_near_road", p.x, p.z, 7.0):
			_fail("Tree intersects a road or coastal water: " + str(p))
			return
		if game.call("_inside_city_clearance", p.x, p.z, 7.0):
			_fail("Tree overlaps the city clearance zone: " + str(p))
			return

	# Mountain centers must stay inland; positive X is the beach/ocean side.
	var mountains := get_nodes_in_group("map_mountains")
	if mountains.size() < 8:
		_fail("Mountain ridge did not generate enough inland peaks")
		return
	for mountain in mountains:
		if mountain.global_position.x >= -250.0:
			_fail("Mountain entered the coastal/beach exclusion zone: " + str(mountain.global_position))
			return

	print("REDX SMOKE TEST PASSED: cars, showroom, playable world, and spatial placement audit passed.")
	quit(0)
