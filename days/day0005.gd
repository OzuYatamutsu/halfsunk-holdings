# week 0, day 5
extends Day

const OPENING_THUNDER_ANIM: PackedScene = preload("res://components/Day05OpeningThunderAnim.tscn")
const MIDDAY_THUNDER_ANIM: PackedScene = preload("res://components/Day05IntermittantThunderAnimation.tscn")
const CLOSING_THUNDER_ANIM: PackedScene = preload("res://components/Day05ClosingThunderAnim.tscn")
const THUNDER_INTERRUPT_PCT = 0.3


func _ready() -> void:
    day = Day.DayOfWeek.FRIDAY
    events = {
        Day.Phase.PREMARKET: _event_chat_message,
        Day.Phase.AFTERMARKET: _event_chat_message
    }

    super()
    start_next_phase()
    GameState.game_window.marquee.start()


func on_premarket_start() -> void:
    super()
    AudioEngine.play_bgm(AudioEngine.BGM.BGM1)
    GameState.game_window.browser.load_page("res://pages/StartPage.tscn")


func on_marketopen_start() -> void:
    super()


func on_aftermarket_start() -> void:
    super()


func on_close_start() -> void:
    # Skip animation
    if Phase.CLOSE in events:
        events[Phase.CLOSE].call()
    # Immediately transition to ending close
    call_deferred("start_next_phase")


func on_close_end() -> void:
    super()


func on_action_taken() -> void:
    super()
    if randf() <= THUNDER_INTERRUPT_PCT:
        print("firing midday thunder event")
        # Play thunder interrupt
        var _anim: PhaseTransitionAnim = MIDDAY_THUNDER_ANIM.instantiate()
        add_child(_anim)
        await _anim.animation_complete
    else:
        print("not firing midday thunder event")


func _event_chat_message() -> void:
    if phase == Day.Phase.PREMARKET:
        # Play starting animation
        var _anim: PhaseTransitionAnim = OPENING_THUNDER_ANIM.instantiate()
        add_child(_anim)
        await _anim.animation_complete
    elif phase == Day.Phase.AFTERMARKET:
        # Play closing animation
        var _anim: PhaseTransitionAnim = CLOSING_THUNDER_ANIM.instantiate()
        add_child(_anim)
        await _anim.animation_complete
