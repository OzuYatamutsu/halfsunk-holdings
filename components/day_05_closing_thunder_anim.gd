extends PhaseTransitionAnim

func _init() -> void:
    days_arbitrary_text = ""


func _ready() -> void:
    GameState.is_in_phase_transition = true
    AudioEngine.pause_bgm()
    AudioEngine.play_sfx(AudioEngine.SFX_FLOODING)
    GameState.game_window.marquee.make_invisible()
    animation_player.play("on_load")


func transition():
    GameState.is_in_phase_transition = false
    animation_complete.emit()

    # Load post-power loss event
    AudioEngine.force_bgm1_outtro()
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day5_outtro01.txt"
    ).fire()

    # UI should not reload again
    GameState.game_window.visible = false

    queue_free()
