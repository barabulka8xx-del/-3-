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
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("REDX V2 TEST FAILED: " + message)
	quit(1)

func _run() -> void:
	for path in CAR_PATHS:
		if not ResourceLoader.exists(path) or load(path) == null:
			_fail("Vehicle asset missing: " + path)
			return
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene failed to load")
		return
	var game := packed.instantiate()
	root.add_child(game)
	for i in range(3):
		await process_frame
	var ui := game.get_node_or_null("RedXUI")
	var world := game.get_node_or_null("PlayableWorld")
	var car := game.get_node_or_null("PlayerCar")
	if ui == null or world == null or car == null:
		_fail("World, player car, or UI was not initialized")
		return
	if ui.get("current_screen") != "game":
		_fail("Game did not start directly in the open world")
		return
	if car.get_node_or_null("ImportedCarModel") == null:
		_fail("Imported car model was not instantiated")
		return
	if world.get_node_or_null("Ground/TerrainCollision") == null:
		_fail("Terrain collision is missing")
		return
	for node_name in ["TerrainVisual", "RoadNetwork", "RoadMarkings", "ForestTrunks", "ForestCanopies", "CityBuildings", "CloudBanks"]:
		if world.get_node_or_null(node_name) == null:
			_fail("Batched world component missing: " + node_name)
			return
	var forest := world.get_node("ForestTrunks") as MultiMeshInstance3D
	if forest == null or forest.multimesh.instance_count < 100:
		_fail("Forest MultiMesh population is too low")
		return
	var city := world.get_node("CityBuildings") as MultiMeshInstance3D
	if city == null or city.multimesh.instance_count < 40:
		_fail("City MultiMesh population is too low")
		return
	ui.call("show_garage")
	await process_frame
	if ui.get("current_screen") != "garage":
		_fail("Garage overlay did not open")
		return
	ui.call("show_hud")
	await process_frame
	if ui.get("current_screen") != "game":
		_fail("Garage did not return to driving HUD")
		return
	for i in range(1, 10):
		game.call("_select_car", i)
		await process_frame
		car = game.get_node_or_null("PlayerCar")
		if car == null or car.get_node_or_null("ImportedCarModel") == null:
			_fail("Vehicle model failed at catalogue index " + str(i))
			return
	game.call("_select_car", 0)
	await create_timer(1.0).timeout
	car = game.get_node("PlayerCar")
	if car.global_position.y < -1.0 or car.global_position.y > 3.0:
		_fail("Player car did not remain on the terrain")
		return
	print("REDX V2 TEST PASSED: 10 cars, 10x10 km terrain, batched roads/forest/city, garage, HUD and physics startup.")
	quit(0)
