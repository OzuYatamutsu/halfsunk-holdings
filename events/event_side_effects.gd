# EventSideEffects
extends Node

# Handles side effects associated with a ChatEvent.

static var GoldEventPass = PriceChangeEvent.new(
    {"XMAU": 1.40}, "Gold miners [XMAU] rejoice after discovery of new gold site in some guy's backyard!"
)

static var GoldEventFail = PriceChangeEvent.new(
    {"CAT": 0.85}, "Feline Mega Capital [CAT] shares tumble today after star trader digs around in his backyard and accidentally discovers oil, soiling his expensive suit"
)

static var OptionsEventPass = PriceChangeEvent.new(
    {"CAT": 2.00}, "Star trader from Feline Mega Capital [CAT] discovers options trading and becomes fabulously rich!!"
)

static var OptionsEventFail = PriceChangeEvent.new(
    {"CAT": 0.50}, "Feline Mega Capital [CAT] shares collapse after trader discovers options trading, proceeds to lose half of the company's money"
)

static var JinhInsiderTradingEvent = PriceChangeEvent.new(
    {}, "Star trader at Jinhai Holdings [JINH] fined for insider trading"
)


func _init() -> void:
    GameState.chat_message_signal.connect(_handle_event_trigger)


func _handle_event_trigger(args: String) -> void:
    if args == "cm_random_coffee_yes":
        __cm_random_coffee_yes()
    elif args == "cm_random_gold_roll":
        __cm_random_gold_roll()
    elif args == "cm_random_options_roll":
        __cm_random_options_roll()
    elif args == "cm_jinh_insider_trading":
        __cm_jinh_insider_trading()
    elif args == "intro_day0302":
        __cm_intro_day0302()
    elif args == "intro_day0303":
        __cm_intro_day0303()
    elif args == "intro_day03_end":
        __cm_intro_day03_end()
    elif args == "intro_day04_01":
        __cm_intro_day04_01()
    elif args == "intro_day04_02":
        __cm_intro_day04_02()
    elif args == "intro_day05_01":
        __cm_intro_day05_01()
    elif args == "intro_day05_02":
        __cm_intro_day05_02()
    elif args == "intro_day05_03":
        __cm_intro_day05_03()
    elif args == "intro_day05_04":
        __cm_intro_day05_04()
    elif args == "outtro_day05_pass":
        __cm_outtro_day05_pass()
    elif args == "outtro_day05_fail":
        __cm_outtro_day05_fail()
    elif args == "cm_story_advance":
        __cm_story_advance()


func __cm_random_coffee_yes() -> void:
    GameState.cash -= 100
    if GameState.cash < 0:
        GameState.cash = 0
    GameState.cash_changed.emit()
    GameState.recalculate_net_worth()
    GameState.force_refresh()


func __cm_random_gold_roll() -> void:
    if (randf() <= 0.2):
        GameState.current_day.events_to_fire.append(GoldEventPass)
    else:
        GameState.current_day.events_to_fire.append(GoldEventFail)


func __cm_random_options_roll() -> void:
    if (randf() <= 0.1):
        GameState.current_day.events_to_fire.append(OptionsEventPass)
    else:
        GameState.current_day.events_to_fire.append(OptionsEventFail)


func __cm_jinh_insider_trading() -> void:
    JinhInsiderTradingEvent.fire()

    GameState.cash *= 0.75
    GameState.cash_changed.emit()
    GameState.recalculate_net_worth()
    GameState.force_refresh()


func __cm_intro_day0302() -> void:
    GameState.game_window.browser.load_page("res://pages/StartPage.tscn")
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day3_intro02.txt"
    ).fire()


func __cm_intro_day0303() -> void:
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day3_intro03.txt"
    ).fire()


func __cm_intro_day03_end() -> void:
    GameState.current_day.start_next_phase()


func __cm_intro_day04_01() -> void:
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day4_intro02.txt"
    ).fire()


func __cm_intro_day04_02() -> void:
    GameState.current_day.start_next_phase()


func __cm_intro_day05_01() -> void:
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day5_intro02.txt"
    ).fire()


func __cm_intro_day05_02() -> void:
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day5_intro03.txt"
    ).fire()


func __cm_intro_day05_03() -> void:
    ChatEventParser.load_chatevent_from_file(
        "res://events/cm_day5_intro04.txt"
    ).fire()


func __cm_intro_day05_04() -> void:
    GameState.current_day.start_next_phase()


func __cm_outtro_day05_pass() -> void:
    GameState.current_day.start_next_phase()


func __cm_outtro_day05_fail() -> void:
    GameState.current_day.start_next_phase()


func __cm_story_advance() -> void:
    GameState.current_day.start_next_phase()
