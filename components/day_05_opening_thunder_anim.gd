extends PhaseTransitionAnim

func _init() -> void:
    days_arbitrary_text = ""


func _ready() -> void:
    GameState.is_in_phase_transition = true
    animation_player.play("on_load")
    AudioEngine.pause_bgm()
    GameState.game_window.marquee.make_invisible()
    await get_tree().create_timer(1.0).timeout
    AudioEngine.play_sfx(AudioEngine.SFX_THUNDER)


func transition():
    GameState.is_in_phase_transition = false
    animation_complete.emit()

    # Load post-power loss event
    AudioEngine.resume_bgm()
    GameState.game_window.marquee.make_visible()
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day5_intro01.txt"
    ).fire()

    queue_free()
