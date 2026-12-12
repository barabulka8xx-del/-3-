# RedX: Open World — Mobile Rebuild

RedX is a free open-world driving prototype for Android, built with Godot 4.3 using the mobile renderer for Android.

## Rebuild goals

- Direct start in the driving world, without a separate main menu.
- Large 10 × 10 km terrain with a connected road grid, coastal beach/ocean, city blocks, forests, street furniture and distant clouds.
- Ten separate CC0 vehicle models with class-based driving tuning.
- Touch steering, accelerator, brake, camera orbit and camera modes.
- Garage overlay, pause, graphics/FPS settings, weather and time-of-day controls.
- Mobile-first rendering: batched road geometry and MultiMesh vegetation/buildings instead of thousands of individual scene nodes.

## Android build

GitHub Actions builds a debug APK on every push to `redx/**` and on pull requests to `main`. Download the `RedX-Android-APK` artifact from the successful run.

## Performance note

The world uses a single terrain mesh and heightmap collider, merged road surfaces, and MultiMesh batches for repeated props. This reduces scene-node overhead substantially. It does not prove a target frame rate on a physical phone: the APK still needs to be measured on the Samsung A34.

## Controls

- Touch: left/right, brake and gas.
- Drag in the open screen area: orbit the chase camera.
- HUD: garage, camera, weather, time and pause.
- Keyboard: W/S/A/D.

## Assets

Vehicle, tree and building assets already in this repository are retained. Their CC0 notices remain in `assets/cars/ASSET_LICENSE.txt` and `assets/environment/ASSET_LICENSE.txt`.
