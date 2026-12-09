extends Control
## Milestone 3 entry screen (will be superseded by Cinematic Intro -> Main Menu in Milestone 4).

@onready var status_label: Label = $CenterContainer/VBoxContainer/StatusLabel
@onready var race_button: Button = $CenterContainer/VBoxContainer/Buttons/RaceButton
@onready var drive_button: Button = $CenterContainer/VBoxContainer/Buttons/DriveButton

func _ready() -> void:
	status_label.text = "MILESTONE 3 READY — 8-RACER 3-LAP GRAND PRIX"
	race_button.pressed.connect(_on_race_pressed)
	drive_button.pressed.connect(_on_drive_pressed)

func _on_race_pressed() -> void:
	GameManager.change_scene("res://scenes/tracks/neon_apex_circuit.tscn")

func _on_drive_pressed() -> void:
	GameManager.change_scene("res://scenes/tracks/proving_ground_m2.tscn")
