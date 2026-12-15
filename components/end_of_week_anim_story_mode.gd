extends EndOfWeekAnim

func _populate_data() -> void:
    super()
    end_of_week_days_value.text = "Endless Mode unlocked!"
    if GameState.Features.ENDLESS_MODE not in GameState.features_enabled:
        GameState.features_enabled.append(GameState.Features.ENDLESS_MODE)
        GameState.persist_endless_mode_feature()
    GameState.save_game()


func _on_continue_button_pressed() -> void:
    GameState.clear_state()
    get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
