class_name CommandPrompt
extends Control

signal command_fired(command)

## To add a command handler to the list,
var COMMAND_LIST: Dictionary[String, Callable] = {
    "NOOP": _handle_noop,
    "START": _handle_start,
    "INFO": _handle_info,
    "BUY": _handle_buy,
    "SELL": _handle_sell,
    "_DEBUG_ENDDAY": _handle_debug_endday,
    "_DEBUG_LOADDAY": _handle_debug_loadday
}

@export var IsEnabled: bool = true

@onready var PromptEdit: LineEdit = $PromptEdit
@onready var NotFoundStatusText: Label = %NotFoundStatusText
@onready var StatusText: Label = %StatusText
@onready var DisabledFg: ColorRect = %DisabledFg


func _ready() -> void:
    NotFoundStatusText.visible = false
    StatusText.visible = false


func clear() -> void:
    PromptEdit.clear()


func disable() -> void:
    IsEnabled = false
    PromptEdit.editable = false
    DisabledFg.visible = true


func enable() -> void:
    IsEnabled = true
    PromptEdit.editable = true
    DisabledFg.visible = false


func focus():
    PromptEdit.call_deferred("grab_focus")


func _on_prompt_edit_text_submitted(new_text: String) -> void:
    if new_text.length() == 0:
        return
    if GameState.is_in_phase_transition:
        return

    new_text = new_text.strip_edges()
    var command = new_text.to_upper().split(" ")[0]
    var command_args = new_text.to_upper().split(" ")
    command_args.remove_at(0)

    if !(command in COMMAND_LIST):
        _handle_command_not_found()
    elif (
        GameState.is_onboarding
        and !command.begins_with("_DEBUG")
        and new_text.to_upper() != GameState.current_day.NEXT_EXPECTED_COMMAND[0]
    ):
        print("enforcing tutorial flow, ignoring command")
    else:
        COMMAND_LIST[command].call(command_args)
        command_fired.emit(command)
    PromptEdit.clear()


## Flash not found text for a tiny amount of time
func _handle_command_not_found() -> void:
    NotFoundStatusText.visible = true
    var status_flash = create_tween()
    status_flash.tween_interval(1.0)
    status_flash.tween_callback(func():
        NotFoundStatusText.visible = false
    )


## Flash status text for a tiny amount of time
func _flash_status_text(text: String) -> void:
    StatusText.text = text
    StatusText.visible = true
    var status_flash = create_tween()
    status_flash.tween_interval(1.0)
    status_flash.tween_callback(func():
        StatusText.visible = false
    )


## This command does nothing
func _handle_noop(_args: Array[String]) -> void:
    pass


## This command returns to the start screen
func _handle_start(_args: Array[String]) -> void:
    GameState.game_window.browser.load_page("res://pages/StartPage.tscn")


## This command loads the Stock Screener (if the ticker exists)
func _handle_info(args: Array[String]) -> void:
    # Check if the command is malformed
    if (len(args) != 1):
        _flash_status_text("Syntax: INFO <stock-ticker>")
        return

    # Check if the stock actually exists in the stock market
    var stock = GameState.stock_market.get_stock(args[0])
    if (!stock):
        _flash_status_text("Stock not found!")
        return

    # If so, trigger a load of the Stock Screener
    GameState.switch_page_data_bus = args[0]
    GameState.game_window.browser.load_page("res://pages/StockScreener.tscn")


## This command loads the buy modal for the given ticker
func _handle_buy(args: Array[String]) -> void:
    # Check if the command is malformed
    if (len(args) < 1):
        _flash_status_text("Syntax: BUY <stock-ticker> [quantity]")
        return

    # Check if the stock actually exists in the stock market
    var stock = GameState.stock_market.get_stock(args[0])
    if (!stock):
        _flash_status_text("Stock not found!")
        return

    # Parse optional arg
    var quantity = args[1] if args.size() == 2 else "0"

    GameState.switch_page_data_bus = "%s;%s;%s" % [args[0], "BUY", quantity]
    var buy_sell_modal = load("res://components/BuySellModal.tscn").instantiate()
    get_tree().current_scene.add_child(buy_sell_modal)


## This command loads the sell modal for the given ticker
func _handle_sell(args: Array[String]) -> void:
    # Check if the command is malformed
    if (len(args) < 1):
        _flash_status_text("Syntax: SELL <stock-ticker> [quantity]")
        return

    # Check if the stock actually exists in the stock market
    var stock = GameState.stock_market.get_stock(args[0])
    if (!stock):
        _flash_status_text("Stock not found!")
        return

    # Parse optional arg
    var quantity = args[1] if args.size() == 2 else "0"

    GameState.switch_page_data_bus = "%s;%s;%s" % [args[0], "SELL", quantity]
    var buy_sell_modal = load("res://components/BuySellModal.tscn").instantiate()
    get_tree().current_scene.add_child(buy_sell_modal)


## debug command: this command immediately skips to the next phase.
func _handle_debug_endday(_args: Array[String]) -> void:
    print("debug command: force skipping to next phase immediately!!")
    GameState.is_onboarding = false
    GameState.current_day.start_next_phase()


## debug command: this command immediately skips to the given day.
func _handle_debug_loadday(args: Array[String]) -> void:
    var day = args[0]
    print("debug command: force skipping to day " + str(day) + " immediately!!")
    GameState.is_onboarding = false
    GameState.load_day("res://days/day000" + day + ".gd")
