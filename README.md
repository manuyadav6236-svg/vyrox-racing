# VYROX RACING — BEYOND THE LIMITS

Open-source 3D mobile arcade-sim racing game built with **Godot 4.x (GDScript)** targeting **Android (arm64-v8a)**.

## Project Structure

- `autoload/` — Global singletons (`GameManager`, `SaveManager`, `AudioManager`)
- `scenes/` — Scene files grouped by `ui/`, `vehicles/`, `tracks/`, and `race/`
- `scripts/` — Modular GDScript code (`core/`, `vehicle/`, `ai/`, `camera/`, `audio/`, `ui/`, `race/`)
- `resources/` — Data resources (`vehicles/`, `tracks/`, `career/`)
- `assets/` — Shaders, textures, materials, 3D models, audio, and fonts
- `tests/` — Headless verification scripts

## Milestone Roadmap

1. **Milestone 1 (Completed)**: Environment audit, clean Godot 4 project skeleton, Android export preset, core data schemas & autoloads.
2. **Milestone 2**: 3D Vehicle physics (sports cars, supercars, racing bike), nitro/drifting, procedural audio, chase/hood/cinematic cameras, mobile touch controls.
3. **Milestone 3**: 3D racing circuit (barriers, grandstands, lighting, sky, speed particles), 7 AI opponents with path following, overtaking, and collision avoidance, 3-lap race loop (countdown, live 1st–8th ranking, finish/results).
4. **Milestone 4**: UI/UX suite (cinematic intro, main menu, 3D garage & customization, track select, career mode, settings), Android profiling & APK export verification.
