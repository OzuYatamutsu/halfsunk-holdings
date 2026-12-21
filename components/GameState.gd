# class_name GameState
extends Node

signal cash_changed
signal net_worth_changed
signal end_of_week_calc_done
signal chat_message_signal(args)

enum Features {
    SHORT,
    ENDLESS_MODE
}

const BUILD_DATE: String = "20261221"
const VERSION_STRING: String = "0.10.4"
const SAVE_GAME_PATH_ROOT: String = "user://"
const SAVE_GAME_PATH_FOLDER: String = "savegames"
const SAVE_GAME_PATH: String = SAVE_GAME_PATH_ROOT + SAVE_GAME_PATH_FOLDER
const SAVE_GAME_PREFIX: String = "save"

const STARTING_CASH: float = 1000.0
const STARTING_NET_WORTH: float = 1000.0
const STARTING_DAY: int = 1

## How much should the weekly goal increase
## at the start of the week?
const GOAL_INCREASE_MULTIPLIER: float = 1.25

## How much net worth history should we keep?
const MAX_NET_WORTH_HISTORY_ITEMS: int = 5

var save_slot: int = 0
var cash: float = 0.0
var portfolio: Portfolio = Portfolio.new()
var net_worth: float = 0.0
var timestamp: int = 0
# Collection of [timestamp, value] tuples
var net_worth_history: Array = []
var total_score: float = 0.0
var target: float = 0.0
var _old_target: float = 0.0
var current_day: Day
var day_of_week: Day.DayOfWeek
var day_count: int = 1
var week_count: int = 1
var is_in_phase_transition: bool = false
var is_onboarding: bool = false
var features_enabled = []

var _path_to_day_gd: String = ""
var _tutorial_premarket_actions = 0

var game_window: GameWindow
var stock_market: StockMarket

## Use this to pass data between pages.
var switch_page_data_bus: Variant


func _init() -> void:
    _ensure_savegame_dir()
    if has_persisted_endless_mode_feature():
        print("restoring endless mode")
        features_enabled = [
            Features.SHORT,
            Features.ENDLESS_MODE
        ]


func clear_state() -> void:
    if stock_market:
        stock_market.queue_free()
    stock_market = StockMarket.new()
    cash = STARTING_CASH
    portfolio.clear()
    net_worth = STARTING_NET_WORTH
    net_worth_history = []
    day_count = STARTING_DAY
    total_score = 0.0
    target = 0.0
    switch_page_data_bus = ""

    PriceMovementsRandom.repopulateEvents()
    RandomEventsEmitter.repopulateEvents()


func load_day(path_to_day_gd: String) -> void:
    var new_scene: Node = load("res://days/day_layout.tscn").instantiate()
    new_scene.set_script(load(path_to_day_gd))

    _path_to_day_gd = path_to_day_gd
    new_scene.scene_path = _path_to_day_gd

    # Manual load
    get_tree().current_scene.queue_free()
    await get_tree().process_frame
    get_tree().root.add_child(new_scene)
    get_tree().current_scene = new_scene
    if current_day:
        current_day.scene_path = path_to_day_gd
    else:
        print("WARNING: failed to write current_day.scene_path!!")


func start_day() -> void:
    if _path_to_day_gd:
        current_day.scene_path = _path_to_day_gd
    switch_page_data_bus = ""
    cash_changed.emit()
    net_worth_changed.emit()
    game_window.hud_status.update()
    if !GameState.is_onboarding:
        save_game()
    else:
        print("not saving game, in onboarding")


func end_day() -> void:
    pass


func recalculate_net_worth() -> void:
    net_worth = cash + portfolio.value()

    # Save net worth history
    if net_worth_history.is_empty() or net_worth_history[-1][0] != get_current_timestamp():
        net_worth_history.append([get_current_timestamp(), net_worth])
    if len(net_worth_history) > MAX_NET_WORTH_HISTORY_ITEMS:
        net_worth_history.remove_at(0)

    print("net_worth_history: " + str(net_worth_history))
    net_worth_changed.emit()


func get_time() -> String:
    if (!current_day):
        return "08:00"
    if (current_day.phase == Day.Phase.PREMARKET):
        return "08:30"
    elif (current_day.phase == Day.Phase.MARKETOPEN):
        return "%s:00" % [str(
            Day.MARKETOPEN_START_HOUR + current_day.action_count
        ).pad_zeros(2)]
    elif (current_day.phase == Day.Phase.AFTERMARKET):
        return "17:00"
    else:  # Day.Phase.CLOSE
        return "18:00"


func increment_timestamp() -> void:
    timestamp += 1
    print("[GameState] Time is now: " + str(timestamp))


func get_current_timestamp() -> int:
    return timestamp


## "Monday, 12:00"
func get_current_timestamp_humanized() -> String:
    if (current_day):    
        return "%s, %s" % [Day.DayOfWeek.keys()[current_day.day], get_time()]
    else:
        return "Day %s, %s" % [day_count, get_time()]


## Call this to trigger an end of week state
func end_of_week() -> void:
    print("end of week calculation start")

    # Scene with end of week animations
    var _end_of_week_anim: PhaseTransitionAnim = load("res://components/EndOfWeekAnim.tscn").instantiate()
    get_tree().current_scene.add_child(_end_of_week_anim)
    await _end_of_week_anim.animation_complete
    
    print("net worth: %.2f, target: %.2f" % [net_worth, target])
    if (net_worth < target):
        print("entering eow losing state")
    else:
        print("entering eow winning state")
        
        # Clear out all investments in prep for next week
        cash = target
        net_worth = 0.0
        _old_target = target
        target = float("%.2f" % [_old_target * (GOAL_INCREASE_MULTIPLIER + week_count)])
        print("increasing goal from %s to %s" % [_old_target, target])
        portfolio.clear()
        recalculate_net_worth()

        # Only emit this if we want to continue
        week_count += 1
        end_of_week_calc_done.emit()
        
    print("eow calculation done")


func _ensure_savegame_dir() -> void:
    var save_game_dir = DirAccess.open(GameState.SAVE_GAME_PATH)
    if save_game_dir != null:
        return

    print("Save game dir doesn't exist, creating")
    DirAccess.open(GameState.SAVE_GAME_PATH_ROOT).make_dir(GameState.SAVE_GAME_PATH_FOLDER)
    save_game_dir = DirAccess.open(GameState.SAVE_GAME_PATH)


## Games will be saved in ${SAVE_GAME_PATH}/${SAVE_PREFIX}_${save_slot}.
func save_game() -> void:
    var full_save_path = "%s/%s_%s" % [SAVE_GAME_PATH, SAVE_GAME_PREFIX, save_slot]
    var save_file = FileAccess.open(full_save_path, FileAccess.WRITE)
    print("Saving game to %s..." % [full_save_path])

    # Save data
    var _save_data_header: String = "%s %s %s" % [day_count, current_day.day, total_score]
    var _gamestate_data: String = serialize()

    save_file.store_line(_save_data_header)
    save_file.store_line(_gamestate_data)
    print("Saved.")


func load_game(save_game_path: String) -> void:
    var save_file = FileAccess.open(save_game_path, FileAccess.READ)
    print("Loading game from %s..." % [save_game_path])

    var _save_data_header: String = save_file.get_line()
    var _gamestate_data: String = save_file.get_line()

    print(
        "[load_game] day %s, dow %s, total_score %s" % [
            _save_data_header.split(" ")[0],
            _save_data_header.split(" ")[1],
            _save_data_header.split(" ")[2]
        ]
    )

    deserialize(_gamestate_data)
    print("[load_game] restored gamestate, loading level...")
    load_day(GameState.current_day.scene_path)

    # Sleep while tree updates to avoid race condition
    await get_tree().create_timer(0.01).timeout
    start_day()


func load_item_from_save_file(save_game_path: String, item_name: String) -> Variant:
    var save_file = FileAccess.open(save_game_path, FileAccess.READ)
    # Advance past the header
    save_file.get_line()
    return JSON.parse_string(save_file.get_line())[item_name]
    

func serialize() -> String:
    return JSON.stringify({
        "save_slot": save_slot,
        "cash": cash,
        "portfolio": portfolio.serialize(),
        "net_worth": net_worth,
        "timestamp": timestamp,
        "net_worth_history": net_worth_history,
        "total_score": total_score,
        "target": target,
        "current_day": current_day.serialize(),
        "day_count": day_count,
        "stock_market": stock_market.serialize(),
        "features_enabled": features_enabled
    })


func deserialize(json: String) -> void:
    var _data_obj = JSON.parse_string(json)

    save_slot = _data_obj.save_slot
    cash = _data_obj.cash
    portfolio = Portfolio.deserialize(_data_obj.portfolio)
    net_worth = _data_obj.net_worth
    timestamp = _data_obj.timestamp
    net_worth_history = _data_obj.net_worth_history
    total_score = _data_obj.total_score
    target = _data_obj.target
    current_day = Day.deserialize(_data_obj.current_day)
    day_count = _data_obj.day_count
    stock_market = StockMarket.deserialize(_data_obj.stock_market)
    features_enabled = _data_obj.features_enabled


func force_refresh() -> void:
    await get_tree().create_timer(0.05).timeout

    net_worth_changed.emit()
    current_day.delayed_action_taken.emit()
    if game_window.browser.DynamicPageContents.has_method("populate_data"):
        game_window.browser.DynamicPageContents.populate_data()
    if game_window.browser.DynamicPageContents.has_method("_populate_data"):
        game_window.browser.DynamicPageContents._populate_data()
    
    await get_tree().create_timer(0.05).timeout
    game_window.browser.reload_page()


func persist_endless_mode_feature() -> void:
    var marker_filename = "%s/%s" % [SAVE_GAME_PATH_ROOT, "_endless"]
    var endless_mode_marker = FileAccess.open(marker_filename, FileAccess.WRITE)
    print("Persisting %s..." % [marker_filename])
    endless_mode_marker.store_line("1")
    print("Persisted.")


func has_persisted_endless_mode_feature() -> bool:
    var marker_filename = "%s/%s" % [SAVE_GAME_PATH_ROOT, "_endless"]
    return FileAccess.file_exists(marker_filename)
