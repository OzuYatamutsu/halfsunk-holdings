extends Control

const _build_info_label_format = "Version {version}      | Build {build}"

@onready var BuildInfoLabel: Label = $VBoxContainer/HBoxContainer/LogoItems/BuildInfoLabel
@onready var EndlessModeButton: Button = $VBoxContainer/HBoxContainer/MarginContainer/MenuItems/EndlessModeButton


func _ready() -> void:
    populate_version()
    if GameState.Features.ENDLESS_MODE not in GameState.features_enabled:
        EndlessModeButton.visible = false


func populate_version() -> void:
    BuildInfoLabel.text = _build_info_label_format.format({
        "version": GameState.VERSION_STRING,
        "build": GameState.BUILD_DATE
    })


func _on_new_game_button_pressed() -> void:
    AudioEngine.play_sfx(AudioEngine.SFX_CLICK)
    GameState.load_day("res://days/day0001.gd")


func _on_load_game_button_pressed() -> void:
    AudioEngine.play_sfx(AudioEngine.SFX_CLICK)
    get_tree().change_scene_to_file("res://scenes/LoadGameMenu.tscn")


func _on_settings_button_pressed() -> void:
    AudioEngine.play_sfx(AudioEngine.SFX_CLICK)
    get_tree().change_scene_to_file("res://scenes/SettingsMenu.tscn")


func _on_quit_button_pressed() -> void:
    AudioEngine.play_sfx(AudioEngine.SFX_CLICK)
    get_tree().quit()


func _on_endless_mode_button_pressed() -> void:
    if GameState.Features.ENDLESS_MODE not in GameState.features_enabled:
        print("ignoring endless mode request, feature not active")
        return
    GameState.load_day("res://days/day_infinite.gd")
