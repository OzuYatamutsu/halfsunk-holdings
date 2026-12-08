extends PhaseTransitionAnim

func _init() -> void:
    days_arbitrary_text = ""


func _ready() -> void:
    GameState.is_in_phase_transition = true
    AudioEngine.play_sfx(AudioEngine.SFX_THUNDER)


func transition():
    GameState.is_in_phase_transition = false
    animation_complete.emit()
    queue_free()
