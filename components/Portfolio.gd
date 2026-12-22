class_name Portfolio
extends Node

## A collection of stocks, etc. (not cash)

## When trading JINH, what's the chance that
## you're investigated for insider trading?
const INSIDER_TRADING_CHANCE_PERCENT: float = 0.05
const JINH_INSIDER_TRADING_EVENT: String = "res://events/cm_jinh_insider_trading.txt"


## Dictionary[String, int]
## Can't type it due to issues during deserialization
var _portfolio: Dictionary = {}

## maps ticker symbol to array of [quantity, total value] arrays for each lot.
## example format: {"JINH": [[10, 100.0], 
## Dictionary[String, Array]
## Can't type it due to issues during deserialization
var _lots: Dictionary = {}


func buy(stock: String, quantity: int) -> void:
    if quantity < 0:
        print("shorting by " + str(-1 * quantity) + " shares")
    if stock not in _portfolio:
        _portfolio[stock] = 0
    _portfolio[stock] += quantity
    _update_lots(stock, quantity)
    if stock == "JINH" and randf() <= INSIDER_TRADING_CHANCE_PERCENT:
        ChatEventParser.load_chatevent_from_file(JINH_INSIDER_TRADING_EVENT).fire()


func sell(stock: String, quantity: int) -> void:
    if GameState.Features.SHORT not in GameState.features_enabled:
        assert(stock in _portfolio, "tried to sell a stock not in the portfolio!")
        assert(_portfolio.get(stock, 0) >= quantity)

    _portfolio[stock] = (
        _portfolio.get(stock, 0) - quantity
    )

    _update_lots(stock, -quantity)

    if _portfolio[stock] == 0:
        _portfolio.erase(stock)


## Updates lots via the FIFO method; due to shorting,
## applies to both buying and selling
func _update_lots(stock: String, quantity_delta: int) -> void:
    if quantity_delta == 0:
        return
    if stock not in _lots:
        _lots[stock] = []

    var lots: Array = _lots[stock]
    var quantity_to_process: int = quantity_delta
    var transaction_price: float = (
        GameState.stock_market.get_stock(stock).current_value
    )

    # Close existing positions before opening new ones
    while quantity_to_process != 0 and not lots.is_empty():
        var current_lot: Array = lots[0]
        var lot_quantity: int = current_lot[0]

        # same direction = no more positions to close
        if sign(lot_quantity) == sign(quantity_to_process):
            break

        # Determine how many shares to close
        var quantity_to_close: int = min(
            abs(lot_quantity),
            abs(quantity_to_process)
        )

        # Preserve the original cost basis per share
        var basis_per_share: float = (
            current_lot[1] / lot_quantity
        )

        # Remove the closed shares from the lot
        current_lot[0] -= sign(lot_quantity) * quantity_to_close
        current_lot[1] -= (
            basis_per_share
            * sign(lot_quantity)
            * quantity_to_close
        )
        quantity_to_process -= (
            sign(quantity_to_process) * quantity_to_close
        )
        if current_lot[0] == 0:
            lots.pop_front()

    # Any remaining quantity opens a new position
    if quantity_to_process != 0:
        lots.append([
            quantity_to_process,
            transaction_price * quantity_to_process
        ])
    if lots.is_empty():
        _lots.erase(stock)


func clear() -> void:
    _portfolio.clear()
    _lots.clear()


func how_many_shares(stock: String) -> int:
    if stock not in _portfolio:
        return 0
    return _portfolio[stock]


func value_of_shares(stock: String) -> float:
    return (
        GameState.stock_market.get_stock(stock).current_value
        * how_many_shares(stock)
    )


func total_delta(stock: String) -> float:
    var total_basis: float = 0.0
    if stock not in _portfolio:
        return 0.0
    if stock not in _lots:
        return 0.0
    for _lot in _lots[stock]:
        total_basis += _lot[1]  # (basis)
    return (
        GameState.stock_market.get_stock(stock).current_value
        * _portfolio[stock]
    ) - total_basis


func total_delta_percent(stock: String) -> float:
    var _total_basis: float = 0.0
    var _total_delta = total_delta(stock)

    if _total_delta == 0:
        return 0.0
    for _lot in _lots[stock]:
        _total_basis += _lot[1]  # (basis)
    if _total_basis == 0.0:
        return 100.0

    return (_total_delta / _total_basis) * 100


func value() -> float:
    var _value = 0.0

    for _stock in _portfolio:
        _value += (
            _portfolio[_stock]
            * GameState.stock_market.get_stock(_stock).current_value
        )
    return _value


func serialize() -> String:
    return JSON.stringify({
        "portfolio": JSON.stringify(_portfolio),
        "lots": JSON.stringify(_lots)
    })


static func deserialize(json: String) -> Portfolio:
    var _data_obj = JSON.parse_string(json)
    var __portfolio: Portfolio = Portfolio.new()
    __portfolio._portfolio = JSON.parse_string(_data_obj.portfolio)
    __portfolio._lots = JSON.parse_string(_data_obj.lots)
    
    return __portfolio
