import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => TradingEngine(),
      child: const GrildenApp(),
    ),
  );
}

class GrildenApp extends StatelessWidget {
  const GrildenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Grilden Pro Terminal',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060606),
        primaryColor: Colors.orange,
      ),
      home: const LoginPage(),
    );
  }
}

// --- 1. HISTORICAL + LIVE DATA OBJECT ---
class Candle {
  final double open;
  final double high;
  final double low;
  final double close;
  final DateTime time;

  Candle({
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.time,
  });

  Candle copyWith({double? open, double? high, double? low, double? close}) {
    return Candle(
      open: open ?? this.open,
      high: high ?? this.high,
      low: low ?? this.low,
      close: close ?? this.close,
      time: this.time,
    );
  }
}

class Position {
  final String symbol;
  final String side;
  final double entryPrice;
  final double investedAmount;
  final double leverage;

  Position({
    required this.symbol,
    required this.side,
    required this.entryPrice,
    required this.investedAmount,
    required this.leverage,
  });
}

// --- 2. ADVANCED FOREX ENGINE MODEL ---
class TradingEngine with ChangeNotifier {
  double cashBalance = 10000.00;
  double selectedLeverage = 100.0;
  double tradeCashInput = 100.0;

  String selectedSymbol = "BTCUSDT";
  String selectedAssetName = "Bitcoin";
  double currentPrice = 0.0;

  List<Candle> historyCandles = [];
  bool isHistoryLoading = true;

  WebSocketChannel? _wsChannel;

  void selectAsset(String symbol, String name) {
    selectedSymbol = symbol;
    selectedAssetName = name;
    currentPrice = 0.0;
    fetchHistoryAndConnectLive();
    notifyListeners();
  }

  Future<void> fetchHistoryAndConnectLive() async {
    isHistoryLoading = true;
    historyCandles.clear();
    _wsChannel?.sink.close();
    notifyListeners();

    // STEP 1: Fetch 60 historical candlesticks immediately via REST API
    final String restUrl = "https://api.binance.com/api/v3/klines?symbol=$selectedSymbol&interval=1m&limit=60";
    try {
      final response = await http.get(Uri.parse(restUrl));
      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        for (var item in jsonList) {
          historyCandles.add(Candle(
            open: double.parse(item[1]),
            high: double.parse(item[2]),
            low: double.parse(item[3]),
            close: double.parse(item[4]),
            time: DateTime.fromMillisecondsSinceEpoch(item[0]),
          ));
        }
        currentPrice = historyCandles.last.close;
        isHistoryLoading = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error loading history: $e");
      isHistoryLoading = false;
    }

    // STEP 2: Bind live WebSocket stream to update the active candlestick tail
    final String wsUrl = 'wss://stream.binance.com:9443/ws/${selectedSymbol.toLowerCase()}@kline_1m';
    _wsChannel = WebSocketChannel.connect(Uri.parse(wsUrl));

    _wsChannel!.stream.listen((message) {
      final rawData = json.decode(message);
      final kline = rawData['k'];
      if (kline != null) {
        double liveClose = double.parse(kline['c']);
        double liveHigh = double.parse(kline['h']);
        double liveLow = double.parse(kline['l']);
        double liveOpen = double.parse(kline['o']);
        bool isFinal = kline['x'] ?? false;

        currentPrice = liveClose;

        if (historyCandles.isNotEmpty) {
          if (isFinal) {
            // Commit complete candle block and push to stack
            historyCandles.last = Candle(open: liveOpen, high: liveHigh, low: liveLow, close: liveClose, time: DateTime.now());
            historyCandles.add(Candle(open: liveClose, high: liveClose, low: liveClose, close: liveClose, time: DateTime.now()));
            if (historyCandles.length > 80) historyCandles.removeAt(0);
          } else {
            // Update current forming candle in real-time
            historyCandles.last = historyCandles.last.copyWith(
              close: liveClose,
              high: liveHigh > historyCandles.last.high ? liveHigh : historyCandles.last.high,
              low: liveLow < historyCandles.last.low ? liveLow : historyCandles.last.low,
            );
          }
        }
        notifyListeners();
      }
    });
  }

  void setLeverage(double val) { selectedLeverage = val; notifyListeners(); }
  void setTradeAmount(double val) { tradeCashInput = val; notifyListeners(); }

  double get totalEquity {
    double floatingPL = 0;
    for (var pos in openPositions) {
      if (pos.symbol == selectedSymbol) {
        double diff = currentPrice - pos.entryPrice;
        double movePct = diff / pos.entryPrice;
        if (pos.side == "SELL") movePct = -movePct;
        floatingPL += (pos.investedAmount * movePct * pos.leverage);
      }
    }
    return cashBalance + floatingPL;
  }

  void executeTrade(String side) {
    if (currentPrice == 0.0 || tradeCashInput > cashBalance) return;
    openPositions.add(Position(
      symbol: selectedSymbol,
      side: side,
      entryPrice: currentPrice,
      investedAmount: tradeCashInput,
      leverage: selectedLeverage,
    ));
    notifyListeners();
  }

  void closePosition(int index, double finalPnl) {
    cashBalance += finalPnl;
    openPositions.removeAt(index);
    notifyListeners();
  }

  List<Position> openPositions = [];
}

// --- 3. AUTH PAGE WITH TRADING VIEW REBRAND ---
enum AuthMode { login, register }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  AuthMode _authMode = AuthMode.login;

  final _emailController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  String? errorText;

  void _verifyAndAccess() {
    setState(() => errorText = null);

    String email = _emailController.text.trim();
    String securePin = _pinController.text.trim();
    String confirmPin = _confirmPinController.text.trim();

    if (email.isEmpty) {
      setState(() => errorText = "Network Identifier cannot be empty.");
      return;
    }

    if (securePin.length != 6 || int.tryParse(securePin) == null) {
      setState(() => errorText = "Security Access Refused: PIN code must be exactly 6 digits.");
      return;
    }

    if (_authMode == AuthMode.register) {
      if (securePin != confirmPin) {
        setState(() => errorText = "Security Error: Token confirmation does not match original PIN.");
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account registered successfully! You can now log in."),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        _authMode = AuthMode.login;
        _pinController.clear();
        _confirmPinController.clear();
      });
      return;
    }

    Provider.of<TradingEngine>(context, listen: false).fetchHistoryAndConnectLive();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const TradingDashboard()));
  }

  void _toggleAuthMode() {
    setState(() {
      errorText = null;
      _pinController.clear();
      _confirmPinController.clear();
      _authMode = _authMode == AuthMode.login ? AuthMode.register : AuthMode.login;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isLogin = _authMode == AuthMode.login;

    return Scaffold(
      body: Row(
        children: [
          // Graphic Branding Side panel
          Expanded(
            child: Container(
              color: const Color(0xFF0F0F13),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // New High-Tech Trading/Market Themed Vector Logo
                    CustomPaint(
                      size: const Size(130, 100),
                      painter: TechGridLogoPainter(),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                        "GRILDEN PRO",
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white)
                    ),
                    const SizedBox(height: 4),
                    const Text(
                        "FXTRADER TRADING WEB",
                        style: TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 2)
                    ),
                    const SizedBox(height: 8),
                    Text(
                        "Institutional Liquidity Network",
                        style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11, letterSpacing: 0.5)
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Form Box Area Panel
          Container(
            width: 440,
            padding: const EdgeInsets.symmetric(horizontal: 45),
            color: const Color(0xFF0A0A0C),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    isLogin ? "Clear Security Gate" : "Create Security Node",
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 0.5)
                ),
                Text(
                    isLogin ? "Provide encrypted credentials to synchronize keys." : "Provision terminal node details to register keys.",
                    style: const TextStyle(color: Colors.grey, fontSize: 12)
                ),
                const SizedBox(height: 35),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: "Network Identifier (Email)", prefixIcon: Icon(Icons.shield_outlined, color: Colors.orange, size: 20)),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  decoration: InputDecoration(
                      labelText: isLogin ? "6-Digit Security Token PIN" : "Create 6-Digit Security PIN",
                      prefixIcon: const Icon(Icons.key_sharp, color: Colors.orange, size: 20),
                      hintText: "******"
                  ),
                ),
                if (!isLogin) ...[
                  const SizedBox(height: 18),
                  TextField(
                    controller: _confirmPinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: const InputDecoration(
                        labelText: "Confirm 6-Digit Security PIN",
                        prefixIcon: Icon(Icons.lock_reset_sharp, color: Colors.orange, size: 20),
                        hintText: "******"
                    ),
                  ),
                ],
                if (errorText != null) ...[
                  const SizedBox(height: 15),
                  Text(errorText!, style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
                const SizedBox(height: 35),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                    onPressed: _verifyAndAccess,
                    child: Text(
                        isLogin ? "INITIALIZE TERMINAL SECURELY" : "PROVISION ACCOUNT NODE",
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1)
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isLogin ? "Don't have an account? " : "Already verified? ",
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    TextButton(
                      onPressed: _toggleAuthMode,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: Text(
                        isLogin ? "Register Node" : "Access Terminal",
                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

// --- 4. MAIN TRADING TERMINAL DASHBOARD ---
class TradingDashboard extends StatelessWidget {
  const TradingDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final engine = Provider.of<TradingEngine>(context);

    final List<Map<String, String>> assets = [
      {'symbol': 'BTCUSDT', 'name': 'Bitcoin (Crypto)'},
      {'symbol': 'ETHUSDT', 'name': 'Ethereum (Crypto)'},
      {'symbol': 'PAXGUSDT', 'name': 'Gold Spot (Commodity)'},
      {'symbol': 'EURUSDT', 'name': 'EUR/USD (Forex)'},
      {'symbol': 'GBPUSDT', 'name': 'GBP/USD (Forex)'},
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F12),
        elevation: 0,
        title: Row(
          children: [
            const Text("GRILDEN PRO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.orange, letterSpacing: 1)),
            const SizedBox(width: 40),
            _topStat("AVAILABLE MARGIN", "\$${engine.cashBalance.toStringAsFixed(2)}", Colors.white),
            const SizedBox(width: 30),
            _topStat("PORTFOLIO EQUITY", "\$${engine.totalEquity.toStringAsFixed(2)}", Colors.greenAccent),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                // Asset Selection Menu Drawer
                Container(
                  width: 220,
                  decoration: const BoxDecoration(color: Color(0xFF0A0A0D), border: Border(right: BorderSide(color: Colors.white10))),
                  child: ListView.builder(
                    itemCount: assets.length,
                    itemBuilder: (context, i) {
                      bool isSelected = engine.selectedSymbol == assets[i]['symbol'];
                      return ListTile(
                        selected: isSelected,
                        selectedTileColor: Colors.white10,
                        title: Text(assets[i]['name']!, style: TextStyle(color: isSelected ? Colors.orange : Colors.white, fontSize: 12.5, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                        onTap: () => engine.selectAsset(assets[i]['symbol']!, assets[i]['name']!),
                      );
                    },
                  ),
                ),
                // Core Candlestick Chart Window View
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("${engine.selectedAssetName}  [1M]", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                            Text(
                              engine.currentPrice == 0.0 ? "Connecting Core Data Feed..." : "\$${engine.currentPrice.toStringAsFixed(4)}",
                              style: const TextStyle(fontSize: 22, color: Colors.greenAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Expanded(
                          child: engine.isHistoryLoading
                              ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                              : Container(
                            padding: const EdgeInsets.only(bottom: 25, top: 10, right: 60),
                            color: const Color(0xFF0B0B0E),
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: RealCandlestickPainter(engine.historyCandles),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Margin Controls Order Window Panel
                Container(
                  width: 280,
                  decoration: const BoxDecoration(color: Color(0xFF0A0A0D), border: Border(left: BorderSide(color: Colors.white10))),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("ACCOUNT LEVERAGE", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      DropdownButton<double>(
                        isExpanded: true,
                        value: engine.selectedLeverage,
                        dropdownColor: const Color(0xFF141419),
                        items: [1.0, 10.0, 50.0, 100.0, 500.0].map((v) => DropdownMenuItem(value: v, child: Text("1:${v.toInt()}"))).toList(),
                        onChanged: (val) => engine.setLeverage(val!),
                      ),
                      const SizedBox(height: 25),
                      const Text("ORDER VALUE (USD CASH)", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      TextField(
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.attach_money, size: 16, color: Colors.orange),
                          hintText: "100.00",
                          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                          focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                        ),
                        onChanged: (v) => engine.setTradeAmount(double.tryParse(v) ?? 100.0),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E7A53), minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                        onPressed: () => engine.executeTrade("BUY"),
                        child: const Text("BUY / LONG", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA62B2B), minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                        onPressed: () => engine.executeTrade("SELL"),
                        child: const Text("SELL / SHORT", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          _buildPortfolioTable(engine),
        ],
      ),
    );
  }

  Widget _topStat(String label, String val, Color col) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
      Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: col, fontFamily: 'monospace')),
    ],
  );

  Widget _buildPortfolioTable(TradingEngine engine) {
    return Container(
      height: 180,
      width: double.infinity,
      color: const Color(0xFF040405),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: const Color(0xFF0A0A0D),
            child: const Row(
              children: [
                Expanded(child: Text("ASSET NAME", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))),
                Expanded(child: Text("ORDER SIDE", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))),
                Expanded(child: Text("EXECUTION BASE", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))),
                Expanded(child: Text("FLOATING P&L", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))),
                Expanded(child: Text("INCOME EXP %", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold))),
                SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: engine.openPositions.isEmpty
                ? const Center(child: Text("No live active trade metrics currently exposed.", style: TextStyle(color: Colors.white24, fontSize: 11)))
                : ListView.builder(
              itemCount: engine.openPositions.length,
              itemBuilder: (context, i) {
                final pos = engine.openPositions[i];
                double diff = engine.currentPrice - pos.entryPrice;
                double movePct = (diff / pos.entryPrice);
                if (pos.side == "SELL") movePct = -movePct;

                double pnl = pos.investedAmount * movePct * pos.leverage;
                double incomeReturn = (pnl / pos.investedAmount) * 100;
                Color stateColor = pnl >= 0 ? Colors.greenAccent : Colors.redAccent;

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
                  child: Row(
                    children: [
                      Expanded(child: Text(pos.symbol, style: const TextStyle(fontWeight: FontWeight.bold))),
                      Expanded(child: Text(pos.side, style: TextStyle(color: pos.side == "BUY" ? Colors.green : Colors.red, fontWeight: FontWeight.bold))),
                      Expanded(child: Text("\$${pos.entryPrice.toStringAsFixed(4)}", style: const TextStyle(fontFamily: 'monospace'))),
                      Expanded(child: Text("\$${pnl.toStringAsFixed(2)}", style: TextStyle(color: stateColor, fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                      Expanded(child: Text("${incomeReturn >= 0 ? '+' : ''}${incomeReturn.toStringAsFixed(2)}%", style: TextStyle(color: stateColor, fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white30, size: 16),
                        onPressed: () => engine.closePosition(i, pnl),
                      )
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

// --- 5. GRAPHICS PAINTER: JAPANESE CANDLESTICKS WITH REAL TIME LABELS ---
class RealCandlestickPainter extends CustomPainter {
  final List<Candle> candles;
  RealCandlestickPainter(this.candles);

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    double maxPrice = candles.map((c) => c.high).reduce((a, b) => a > b ? a : b);
    double minPrice = candles.map((c) => c.low).reduce((a, b) => a < b ? a : b);

    if (maxPrice == minPrice) {
      maxPrice += 1.0;
      minPrice -= 1.0;
    }
    double priceRange = maxPrice - minPrice;

    double maxVisibleBars = 60.0;
    double columnWidth = size.width / maxVisibleBars;
    double candleWidth = columnWidth * 0.72;

    final Paint wickPaint = Paint()..strokeWidth = 1.2;
    final Paint bodyPaint = Paint()..style = PaintingStyle.fill;

    final gridPaint = Paint()..color = Colors.white.withOpacity(0.03)..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      double fractionalY = (size.height / 4) * i;
      canvas.drawLine(Offset(0, fractionalY), Offset(size.width, fractionalY), gridPaint);

      double priceValue = maxPrice - ((i / 4) * priceRange);
      _drawText(canvas, Offset(size.width + 8, fractionalY - 6), "\$${priceValue.toStringAsFixed(2)}", Colors.white38);
    }

    for (int i = 0; i <= 4; i++) {
      double gridX = (size.width / 4) * i;
      canvas.drawLine(Offset(gridX, 0), Offset(gridX, size.height), gridPaint);
      String label = i == 4 ? "Now" : "${(4 - i) * 15}m ago";
      _drawText(canvas, Offset(gridX - 15, size.height + 6), label, Colors.white24);
    }

    for (int i = 0; i < candles.length; i++) {
      final candle = candles[i];

      int screenPositionIndex = (maxVisibleBars - candles.length + i).toInt();
      double drawCenterX = (screenPositionIndex * columnWidth) + (columnWidth / 2);

      double yOpen = size.height - (((candle.open - minPrice) / priceRange) * size.height);
      double yClose = size.height - (((candle.close - minPrice) / priceRange) * size.height);
      double yHigh = size.height - (((candle.high - minPrice) / priceRange) * size.height);
      double yLow = size.height - (((candle.low - minPrice) / priceRange) * size.height);

      Color blockColor = candle.close >= candle.open ? const Color(0xFF26A69A) : const Color(0xFFEF5350);
      wickPaint.color = blockColor;
      bodyPaint.color = blockColor;

      canvas.drawLine(Offset(drawCenterX, yHigh), Offset(drawCenterX, yLow), wickPaint);

      double topLimitY = yOpen < yClose ? yOpen : yClose;
      double bottomLimitY = yOpen > yClose ? yOpen : yClose;

      if (topLimitY == bottomLimitY) bottomLimitY += 1.0;

      Rect candleBlock = Rect.fromLTRB(drawCenterX - (candleWidth / 2), topLimitY, drawCenterX + (candleWidth / 2), bottomLimitY);
      canvas.drawRect(candleBlock, bodyPaint);
    }
  }

  void _drawText(Canvas canvas, Offset offset, String text, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant RealCandlestickPainter oldDelegate) => true;
}

// --- 6. NEW LOGO PAINTER: STYLIZED TRADING CHART SIGNALS ---
class TechGridLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint greenCandle = Paint()..color = const Color(0xFF26A69A)..style = PaintingStyle.fill;
    final Paint redCandle = Paint()..color = const Color(0xFFEF5350)..style = PaintingStyle.fill;
    final Paint wickPaint = Paint()..strokeWidth = 1.5;

    // Background chart grid indicator lines
    final Paint bgLines = Paint()..color = Colors.white.withOpacity(0.04)..strokeWidth = 1;
    canvas.drawLine(Offset(0, h * 0.3), Offset(w, h * 0.3), bgLines);
    canvas.drawLine(Offset(0, h * 0.6), Offset(w, h * 0.6), bgLines);
    canvas.drawLine(Offset(w * 0.33, 0), Offset(w * 0.33, h), bgLines);
    canvas.drawLine(Offset(w * 0.66, 0), Offset(w * 0.66, h), bgLines);

    // Hardcoded layout coordinates for 4 micro-financial candles showing an uptrend breakout
    final List<Map<String, double>> miniCandles = [
      {'x': w * 0.12, 'open': h * 0.75, 'close': h * 0.60, 'high': h * 0.50, 'low': h * 0.82, 'bull': 1},
      {'x': w * 0.36, 'open': h * 0.65, 'close': h * 0.72, 'high': h * 0.58, 'low': h * 0.78, 'bull': 0},
      {'x': w * 0.60, 'open': h * 0.55, 'close': h * 0.38, 'high': h * 0.30, 'low': h * 0.62, 'bull': 1},
      {'x': w * 0.84, 'open': h * 0.38, 'close': h * 0.18, 'high': h * 0.10, 'low': h * 0.45, 'bull': 1},
    ];

    for (var c in miniCandles) {
      bool isBull = c['bull'] == 1;
      Paint currentPaint = isBull ? greenCandle : redCandle;
      wickPaint.color = isBull ? const Color(0xFF26A69A) : const Color(0xFFEF5350);

      // Draw shadow lines
      canvas.drawLine(Offset(c['x']!, c['high']!), Offset(c['x']!, c['low']!), wickPaint);

      // Draw body boxes
      double top = c['open']! < c['close']! ? c['open']! : c['close']!;
      double bottom = c['open']! > c['close']! ? c['open']! : c['close']!;
      canvas.drawRect(Rect.fromLTRB(c['x']! - 5, top, c['x']! + 5, bottom), currentPaint);
    }

    // Overlay glowing trend line running through chart ecosystem
    final Path trendLinePath = Path()
      ..moveTo(0, h * 0.80)
      ..quadraticBezierTo(w * 0.30, h * 0.65, w * 0.55, h * 0.45)
      ..relativeLineTo(w * 0.45, -h * 0.28);

    final Paint trendPaint = Paint()
      ..color = Colors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(trendLinePath, trendPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}