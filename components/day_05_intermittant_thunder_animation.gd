extends PhaseTransitionAnim

func _init() -> void:
    days_arbitrary_text = ""


func _ready() -> void:
    GameState.is_in_phase_transition = true
    animation_player.play("on_load")
    AudioEngine.play_sfx(AudioEngine.SFX_THUNDER)
    AudioEngine.pause_bgm()


func transition():
    GameState.is_in_phase_transition = false
    animation_complete.emit()
    AudioEngine.resume_bgm()
    queue_free()
