extends PhaseTransitionAnim

func _init() -> void:
    days_arbitrary_text = ""


func _ready() -> void:
    GameState.is_in_phase_transition = true
    animation_player.play("on_load")
    AudioEngine.pause_bgm()
    AudioEngine.play_sfx(AudioEngine.SFX_THUNDER)
    GameState.game_window.marquee.make_invisible()


func transition():
    GameState.is_in_phase_transition = false
    animation_complete.emit()
    AudioEngine.resume_bgm()
    GameState.game_window.marquee.make_visible()
    queue_free()
