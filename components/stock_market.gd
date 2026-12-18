class_name StockMarket
extends Node

## The StockMarket contains info on all Stock objects.

## {ticker: [name, value, category, description]}
const _MARKET_DATA: Dictionary[String, Array] = {
    "JINH": ["Jinhai Holdings", 100.00, "Financial", "Jinhai Holdings is a multinational trading firm headquartered in an unincorporated series of islands somewhere in the Pacific Ocean.\n\nIts core product, the Jinhaifund™, is a tax shelter marketed towards disgruntled information technology workers interested in changing careers to the agricultural industry."],
    "CAT": ["Feline Mega Capital", 51.00, "Financial", "Feline Mega Capital is a publicly owned investment manager, primarily providing services to rich institutional investors.\n\nIt spends 5% of its annual budget on cigars, caviar, and lasagna."],
    "DOG": ["Canine Energy", 26.00, "Energy", "Canine engages in the exploration and exploitation of crude oil, natural gas, and aromatics.\n\nStandard equipment for its prospectors include big boots and a giant hat."],
    "BIRD": ["Avian Express", 88.00, "Logistics", "Avian Express provides transportation, shipping, and business services through its network of 20,000 logistics centers.\n\nAvailable shipping options (in order of descending cost) include Bulky, Turbo, Standard, and \"Whatever's Cheapest\"."],
    "LZRD": ["TopScale Home Goods", 14.00, "Retail", "TopScale operates as a home improvement retailer, selling building materials, home improvement products, and roof shingles.\n\nIt previously offered general contracting services, but this was swiftly discontinued following the Great Swampening of 2007."],
    "TIGR": ["Tiger Electronics", 67.00, "Consumer Goods", "Tiger Electronics is the world's leading provider of rice cookers that sing to you.\n\nThat's all they make."],
    "EZBV": ["Easy InBev", 75.00, "Consumer Goods", "Easy InBev BE/ER is a leading producer of alcoholic beverages you can find on the bottom shelf of your local grocery store."],
    "EZBD": ["Easy InBed", 69.00, "Consumer Goods", "Easy InBed (not to be confused with EZBV:Easy InBev) is a direct-to-consumer mattress outlet, and the likely outcome of consuming too much Easy InBed products.\n\nPrimary supplier of love hotels."],
    "CBLT": ["Cobalt Biotech", 28.00, "Healthcare", "Cobalt Biotech engages in the research and development of pharmaceuticals and augments that help you become your fursona irl."],
    "MSTR": ["Gila Monster Speculatives", 1.00, "Financial", "WARNING: LATE FILING\nWARNING: CAVEAT EMPTOR\n\nGila Monster Speculatives engages in speculative, high-frequency \"investments\" in digital currencies, digital tokens, and digitally generated animal JPEGs."],
    "CRW": ["Corvid Auto Group", 249.00, "Leasing Services", "Corvid Auto Group provides car, truck, air services, and ancillaries you can't afford...\n\nMake sure to fill up your tank before returning your hot air balloon!"],
    "SNEK": ["Snake Biolabs", 12.00, "Healthcare", "Snake Biolabs, a biotechnology company, distributes vaccination kits for the prevention and management of the B Virus.\n\nThe B Virus makes you into baby (terminal)"],
    "XMAU": ["Feline Misdirexion 3x Gold Miner ETN", 33.00, "Commodities", "'Tracks' the daily performance of the current floating rate of company scrip at the quarry store."]
}

## If not influenced by weight, how much should the stock randomly
## move on each tick?
const RANDOM_RANGE_PCTS = [-0.02, 0.02]

var _market: Dictionary[String, Stock] = {}

func _init() -> void:
    print("stock_market: initing (" + str(len(_MARKET_DATA)) + " stocks in market)")

    # TODO: load from previous data
    # TODO: for now just seed previous data

    for _ticker in _MARKET_DATA:
        print("stock_market: inserting " + _ticker)

        _market[_ticker] = Stock.new(
            _ticker,
            _MARKET_DATA[_ticker][0],
            _MARKET_DATA[_ticker][1],
            _MARKET_DATA[_ticker][2],
            _MARKET_DATA[_ticker][3]
        )


func clear_and_reset() -> void:
    for stock: Stock in _market.values():
        stock.last_update_timestamp = 0
        stock.last_values = []
        stock.free()
    _market.clear()

    for _ticker in _MARKET_DATA:
        print("stock_market: inserting " + _ticker)

        _market[_ticker] = Stock.new(
            _ticker,
            _MARKET_DATA[_ticker][0],
            _MARKET_DATA[_ticker][1],
            _MARKET_DATA[_ticker][2],
            _MARKET_DATA[_ticker][3]
        )


## Returns null if stock wasn't found
func get_stock(ticker: String) -> Stock:
    return _market.get(ticker, null)


## Insert or update
func update_stock(stock: Stock) -> void:
    if stock.last_update_timestamp >= GameState.get_current_timestamp():
        GameState.increment_timestamp()
    _market.erase(stock.ticker_symbol)
    _market[stock.ticker_symbol] = stock


## Periodically shift values of all stocks in the market.
func market_random_shift() -> void:
    for stock: Stock in _market.values():
        var target_value = Helpers.money_round(
            stock.current_value * (
                1.0 + randf_range(RANDOM_RANGE_PCTS[0], RANDOM_RANGE_PCTS[1])
            )
        )

        stock.update_price(target_value)
        update_stock(stock)


func get_all_to_string() -> Array[String]:
    var stock_data: Array[String] = []
    for _stock in _market.values():
        stock_data.append(_stock._to_string())
    return stock_data


func on_action_taken() -> void:
    market_random_shift()


func serialize() -> String:
    var _data = {"market": {}}

    for _ticker in _market:
        _data["market"][_ticker] = _market[_ticker].serialize()

    return JSON.stringify(_data)


static func deserialize(json: String) -> StockMarket:
    var _data_obj = JSON.parse_string(json)
    var _stock_market = StockMarket.new()

    for _ticker in _data_obj.market:
        _stock_market._market[_ticker] = Stock.deserialize(_data_obj.market[_ticker])

    return _stock_market
