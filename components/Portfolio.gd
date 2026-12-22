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
        _lots[stock] = []
    _portfolio[stock] += quantity
    _lots[stock].append([
        quantity,
        GameState.stock_market.get_stock(stock).current_value * quantity
    ])
    
    if stock == "JINH" and randf() <= INSIDER_TRADING_CHANCE_PERCENT:
        ChatEventParser.load_chatevent_from_file(JINH_INSIDER_TRADING_EVENT).fire()


func sell(stock: String, quantity: int) -> void:
    if GameState.Features.SHORT not in GameState.features_enabled:
        assert(stock in _portfolio, "tried to sell a stock not in the portfolio!")
        assert(_portfolio.get(stock, 0) >= quantity)

    var sold_to_open = (
        0 if quantity <= _portfolio.get(stock, 0)
        else abs(_portfolio.get(stock, 0) - quantity)
    )

    _portfolio[stock] = (
        _portfolio.get(stock, 0) - quantity
    )

    # update lots via FIFO
    var quantity_to_process = quantity
    while quantity_to_process > 0 and stock in _lots:
        var _current_lot = _lots[stock].pop_front()
        quantity_to_process -= _current_lot[0]

        if quantity_to_process < 0:
            _current_lot[1] = (
                (_current_lot[1] / _current_lot[0])
                * abs(quantity_to_process)
            )
            _current_lot[0] = abs(quantity_to_process)
            _lots[stock].push_front(_current_lot)
            quantity_to_process = 0
            break
        elif quantity_to_process >= 0:
            continue

    if _portfolio.get(stock, 0) < 0:
        # Shorting a stock.
        # Lots/portfolio counters will be properly updated
        # in buy method
        _portfolio[stock] = 0
        if stock not in _lots:
            _lots[stock] = []
        buy(stock, -sold_to_open)
    elif _portfolio.get(stock, 0) == 0:
        _portfolio.erase(stock)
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
