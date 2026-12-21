class_name BuySellModal
extends Modal

enum Mode {
    BUY,
    SELL
}

var stock: Stock
var ticker: String = ""
var action: Mode = Mode.BUY

# "Jinhai Holdings (JINH)"
@onready var TickerLabel: Label = $ModalWindow/InfoContainer/TickerLabel

# "100.24"
@onready var ValueLabel: Label = $ModalWindow/InfoContainer/ValueContainer/ValueLabel

# (up or down symbol)
@onready var UpDownLabel: Label = $ModalWindow/InfoContainer/ValueContainer/UpDownLabel

# "1.64"
@onready var NetChangeValueLabel: Label = $ModalWindow/InfoContainer/ValueContainer/NetChangeValueLabel

# "(+2.64%)"
@onready var NetChangePercentLabel: Label = $ModalWindow/InfoContainer/ValueContainer/NetChangePercentLabel

# Buy/Sell button group
@onready var BuyButton: TextureButton = $ModalWindow/InfoContainer/BuySellButtonGroup/BuyButton
@onready var SellButton: TextureButton = $ModalWindow/InfoContainer/BuySellButtonGroup/SellButton

# Buy/Sell quantity group
@onready var QuantityEdit: LineEdit = $ModalWindow/InfoContainer/QuantitySelector/QuantityEdit
@onready var TickerEdit: LineEdit = %TickerEdit

@onready var ForATotalValueOfLabel: Label = $ModalWindow/InfoContainer/TotalInfo/ForATotalValueOfLabel
# "$12,345.00"
@onready var TransactionValueLabel: Label = $ModalWindow/InfoContainer/TotalInfo/TransactionValueLabel
@onready var doit_button: TextureButton = $ModalWindow/InfoContainer/ConfirmButtonContainer/DoitButton

func _ready() -> void:
    # Data bus format:
    # "<ticker>;<action>"
    # e.g. "JINH;BUY"

    super._ready()
    assert(len(GameState.switch_page_data_bus.split(';')) >= 2)
    ticker = GameState.switch_page_data_bus.split(';')[0].to_upper()
    action = Mode[GameState.switch_page_data_bus.split(';')[1].to_upper()]
    
    var _quantity = (
        int(GameState.switch_page_data_bus.split(';')[2])
        if GameState.switch_page_data_bus.split(';').size() == 3
        else 0
    )
    
    if _quantity > 0:
        QuantityEdit.text = str(_quantity)
        _on_quantity_edit_text_changed(QuantityEdit.text)

    QuantityEdit.grab_focus()
    doit_button.disabled = true
    _disable_value_calculation_field()
    _update_stock_info()


func _update_stock_info() -> void:
    stock = GameState.stock_market.get_stock(ticker)
    TickerLabel.text = "%s (%s)" % [stock.company_name, stock.ticker_symbol]
    TickerEdit.text = stock.ticker_symbol
    ValueLabel.text = "%.2f" % stock.current_value
    UpDownLabel.text = (
        SharedConstants.UP_SYMBOL if stock.last_delta >= 0 
        else SharedConstants.DOWN_SYMBOL
    )
    UpDownLabel.add_theme_color_override("font_color", Color(
        SharedConstants.POSITIVE_COLOR_CODE if stock.last_delta >= 0
        else SharedConstants.NEGATIVE_COLOR_CODE
    ))
    
    NetChangeValueLabel.text = "%.2f" % stock.last_delta
    NetChangeValueLabel.add_theme_color_override("font_color", Color(
        SharedConstants.POSITIVE_COLOR_CODE if stock.last_delta >= 0
        else SharedConstants.NEGATIVE_COLOR_CODE
    ))
    NetChangePercentLabel.text = (
        "("
        + ("+" if stock.last_delta >= 0 else "")
        + ("%.2f" % stock.last_delta_pct)
        + "%)"
    )
    NetChangePercentLabel.add_theme_color_override("font_color", Color(
        SharedConstants.POSITIVE_COLOR_CODE if stock.last_delta >= 0
        else SharedConstants.NEGATIVE_COLOR_CODE
    ))
    BuyButton.disabled = action != Mode.BUY
    BuyButton.button_pressed = action == Mode.BUY
    SellButton.disabled = action != Mode.SELL
    SellButton.button_pressed = action == Mode.SELL

    _on_quantity_edit_text_changed(QuantityEdit.text)


func _disable_value_calculation_field() -> void:
    TransactionValueLabel.visible = false
    ForATotalValueOfLabel.visible = false

func _display_and_update_value_calculation_field(quantity: int) -> void:
    if !stock:
        stock = GameState.stock_market.get_stock(ticker)
    
    TransactionValueLabel.text = Helpers.currencyify(quantity * stock.current_value)
    TransactionValueLabel.visible = true
    ForATotalValueOfLabel.visible = true


func _validate_transaction() -> bool:
    var shares_owned: int = GameState.portfolio.how_many_shares(stock.ticker_symbol)
    var quantity: int = int(QuantityEdit.text)
    var value: float = stock.current_value

    if action == Mode.BUY and GameState.cash < (quantity * value):
        return false
    if (
        action == Mode.SELL 
        and GameState.Features.SHORT not in GameState.features_enabled 
        and shares_owned < quantity
    ):
        return false
    if quantity <= 0:
        return false
    return true


func _execute_transaction() -> void:
    if (GameState.current_day.phase != Day.Phase.MARKETOPEN and !GameState.is_onboarding):
        print("Ignoring _execute_transaction, incompatible phase")
        return

    var quantity: int = int(QuantityEdit.text)
    var value: float = stock.current_value

    if action == Mode.BUY:
        GameState.portfolio.buy(stock.ticker_symbol, quantity)
        GameState.cash -= (quantity * value)
        print(
            "bought %s shares of %s for a value of %s" \
            % [quantity, stock.ticker_symbol, (quantity * value)]
        )
    elif action == Mode.SELL:
        GameState.portfolio.sell(stock.ticker_symbol, quantity)
        GameState.cash += (quantity * value)
        print(
            "sold %s shares of %s for a value of %s" \
            % [quantity, stock.ticker_symbol, (quantity * value)]
        )

    GameState.cash_changed.emit()
    GameState.recalculate_net_worth()
    GameState.current_day.take_action()
    _update_stock_info()
    GameState.force_refresh()


func _on_quantity_edit_text_changed(new_text: String) -> void:
    if !new_text.is_valid_int():
        _disable_value_calculation_field()
        return

    _display_and_update_value_calculation_field(
        new_text.to_int()
    )

    doit_button.disabled = !_validate_transaction()


func _on_doit_button_pressed() -> void:
    if !_validate_transaction():
        return

    # OK, transaction is valid! Do it!
    AudioEngine.play_sfx(AudioEngine.SFX_BUYSELL)
    _execute_transaction()
    ModalWindow.close_requested.emit()


func _on_quantity_edit_text_submitted(_new_text: String) -> void:
    _on_doit_button_pressed()
