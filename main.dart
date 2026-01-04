import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:games_services/games_services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // REQUIRED IMPORT

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize(); // Initialize AdMob engine
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final gameState = GameState();
  await gameState.loadGameState();

  runApp(
    ChangeNotifierProvider(
      create: (context) => gameState,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  GameScreenState createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> {
  Timer? priceTimer;
  Timer? dividendTimer;
  Timer? eventTimer;

  @override
  void initState() {
    super.initState();
    final gameState = Provider.of<GameState>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      gameState.initializePriceHistory();
      gameState.signInGooglePlay();
      gameState.loadRewardedAd(); // Load the ad when screen starts
    });
    priceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      gameState.updateStockPrices();
    });
    dividendTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      gameState.payDividends();
    });
    eventTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      gameState.checkRandomEvents();
    });
  }

  @override
  void dispose() {
    priceTimer?.cancel();
    dividendTimer?.cancel();
    eventTimer?.cancel();
    super.dispose();
  }

  Widget _buildStyledButton({
    required String label,
    required Color color,
    required VoidCallback? onPressed,
    required String tooltip,
    double width = 36,
    double height = 36,
    TextStyle? textStyle,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.3),
          ),
          child: Text(
            label,
            style: textStyle ??
                const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  void _showInstructionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('How to Play'),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to the Insider Trading Simulator!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text(
                  '- Cash: Use available cash (shown at top) to buy stocks.\n'
                  '\n'
                  '- Stocks: Fluctuate every second (except stable bonds). Graphs show trends.\n'
                  '\n'
                  '- Buying/Selling: Click "+" to buy shares or "−" to sell shares.\n'
                  '\n'
                  '- Dividends: Earn every minute based on stocks you own.\n'
                  '\n'
                  '- Events: Random events (e.g., Oil Discovery, Tariffs) impact prices. You also can trigger events by controlling Congress.\n',
                ),
                Text(
                  'Buy Low, Sell High, Have Fun!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gameState, child) {
        return Scaffold(
          backgroundColor: Colors.cyan[50],
          body: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.pink[200]!),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Cash: \$${gameState.cash.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                child: _buildStyledButton(
                                  label: 'Instructions',
                                  color: Colors.blue[600]!,
                                  onPressed: () {
                                    _showInstructionsDialog(context);
                                  },
                                  tooltip: 'View game instructions',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Politicians👨🏻‍⚖️: ${gameState.politicians}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                child: _buildStyledButton(
                                  label: 'Control Congress',
                                  color: Colors.red[600]!,
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => Consumer<GameState>(
                                        builder: (context, gameState, child) => AlertDialog(
                                          title: Stack(
                                            children: [
                                              const Align(
                                                alignment: Alignment.centerLeft,
                                                child: Padding(
                                                  padding: EdgeInsets.only(top: 12.0),
                                                  child: Text('Control Congress'),
                                                ),
                                              ),
                                              Align(
                                                alignment: Alignment.topRight,
                                                child: IconButton(
                                                  icon: const Text(
                                                    'X',
                                                    style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                  onPressed: () {
                                                    Navigator.of(context).pop();
                                                  },
                                                  tooltip: 'Close',
                                                ),
                                              ),
                                            ],
                                          ),
                                          content: const SingleChildScrollView(
                                            child: Padding(
                                              padding: EdgeInsets.all(16.0),
                                              child: Text(
                                                'Spend 5 Politicians👨🏻‍⚖️ to enact policy:',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(fontSize: 16),
                                              ),
                                            ),
                                          ),
                                          actions: [
                                            Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'High Frequency Trading',
                                                        color: gameState.politicians >= 5 ? Colors.green[600]! : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 
                                                            ? () { gameState.upgradeHighFrequencyTrading(); }
                                                            : null,
                                                        tooltip: 'Increase shares per click by 1',
                                                        width: 100,
                                                        height: 50,
                                                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                                      ),
                                                      const Expanded(child: Text(" +1 Share Bought/Sold Per Click")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'Tariffs',
                                                        color: gameState.politicians >= 5 ? Colors.green[600]! : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 
                                                            ? () {
                                                                gameState.triggerTariffs();
                                                                Navigator.of(context).pop();
                                                              }
                                                            : null,
                                                        tooltip: 'Enact Tariffs',
                                                        width: 100,
                                                        height: 50,
                                                      ),
                                                      const Expanded(child: Text("Steve's Steel🏭 up 150, Ryan's Retail🛍️ down 50%")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'Free Trade',
                                                        color: gameState.politicians >= 5 ? Colors.green[600]! : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 
                                                            ? () {
                                                                gameState.triggerFreeTrade();
                                                                Navigator.of(context).pop();
                                                              }
                                                            : null,
                                                        tooltip: 'Free Trade Agreement',
                                                        width: 100,
                                                        height: 50,
                                                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                                      ),
                                                      const Expanded(child: Text("Ryan's Retail🛍️ up 50, Steve's Steel🏭 down 50%")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'Farm Subsidies',
                                                        color: gameState.politicians >= 5 && gameState.stocks["Fred's Farms🚜"]!['unlocked'] ? Colors.green[600]! : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 && gameState.stocks["Fred's Farms🚜"]!['unlocked']
                                                            ? () {
                                                                gameState.triggerFarmSubsidies();
                                                                Navigator.of(context).pop();
                                                              }
                                                            : null,
                                                        tooltip: 'Farm Subsidies',
                                                        width: 100,
                                                        height: 50,
                                                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                                      ),
                                                      const Expanded(child: Text(" 3x Fred's Farms🚜 Dividends for 5 minutes")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'Solar Subsidies',
                                                        color: gameState.politicians >= 5 && gameState.stocks["Sarah's Solar☀️"]!['unlocked'] ? Colors.green[600]! : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 && gameState.stocks["Sarah's Solar☀️"]!['unlocked']
                                                            ? () {
                                                                gameState.triggerSolarSubsidies();
                                                                Navigator.of(context).pop();
                                                              }
                                                            : null,
                                                        tooltip: 'Solar Subsidies',
                                                        width: 100,
                                                        height: 50,
                                                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                                      ),
                                                      const Expanded(child: Text(" 3x Sarah's Solar☀️ Dividends for 5 minutes")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      _buildStyledButton(
                                                        label: 'War',
                                                        color: gameState.politicians >= 5 && gameState.stocks["Walter's Weapons🔫"]!['unlocked']
                                                            ? Colors.green[600]!
                                                            : Colors.grey,
                                                        onPressed: gameState.politicians >= 5 && gameState.stocks["Walter's Weapons🔫"]!['unlocked']
                                                            ? () {
                                                                gameState.triggerWar();
                                                                Navigator.of(context).pop();
                                                              }
                                                            : null,
                                                        tooltip: 'Declare War',
                                                        width: 100,
                                                        height: 50,
                                                      ),
                                                      const Expanded(child: Text(" Walter's Weapons🔫 up 30%, Market down 30%")),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 10),
                                                  _buildStyledButton(
                                                    label: gameState.canCollectPoliticians
                                                        ? '+${3 + gameState.lobbyingLevel} politicians👨🏻‍⚖️'
                                                        : '+${3 + gameState.lobbyingLevel} politicians👨🏻‍⚖️ in ${gameState.electionCountdown}',
                                                    color: Colors.blue[600]!,
                                                    onPressed: gameState.canCollectPoliticians
                                                        ? () {
                                                            gameState.collectPoliticians();
                                                            Navigator.of(context).pop();
                                                          }
                                                        : null,
                                                    tooltip: 'Collect politicians👨🏻‍⚖️',
                                                    width: 250,
                                                    height: 50,
                                                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                                  ),
                                                  const SizedBox(height: 10),
                                                  if (gameState.stocks["Fred's Farms🚜"]!['unlocked'])
                                                  _buildStyledButton(
                                                    label: '📺 Watch ad to skip 1 hour',
                                                    color: Colors.blue[600]!,
                                                    onPressed: gameState.electionCountdown.isNotEmpty 
                                                        ? () { gameState.showRewardedAd(); }
                                                        : null,
                                                    tooltip: 'Watch an ad to skip time',
                                                    width: 250,
                                                    height: 50,
                                                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                                  ),
                                                  const SizedBox(height: 20),
                                                  if (gameState.lobbyingLevel < 3) ...[
                                                    const Divider(),
                                                    const SizedBox(height: 10),
                                                    _buildStyledButton(
                                                      label: _getUpgradeLabel(gameState),
                                                      color: _canAffordUpgrade(gameState) ? Colors.green[600]! : Colors.grey,
                                                      onPressed: _canAffordUpgrade(gameState)
                                                          ? () { gameState.upgradeLobbying(); }
                                                          : null,
                                                      tooltip: 'Upgrade lobbying',
                                                      width: 250,
                                                      height: 50,
                                                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ],
                                          titlePadding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
                                          contentPadding: EdgeInsets.zero,
                                          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12.0),
                                            side: BorderSide(color: Colors.grey[300]!, width: 1),
                                          ),
                                          backgroundColor: Colors.white,
                                        ),
                                      ),
                                    );
                                  },
                                  tooltip: 'Influence policy or manage your political power',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: gameState.stocks.entries.map((entry) {
                            String name = entry.key;
                            Map<String, dynamic> data = entry.value;
                            double totalValue = data['amount'] * data['value'];
                            double totalDividend = data['amount'] * gameState._calculateDividend(data['value'], stockName: name);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Card(
                                elevation: 4,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          name != 'Bonds📄' && (name != "Fred's Farms🚜" || data['unlocked']) && (name != "Sarah's Solar☀️" || data['unlocked']) && (name != "Walter's Weapons🔫" || data['unlocked'])
                                              ? SizedBox(
                                                  height: 30,
                                                  width: 100,
                                                  child: CustomPaint(
                                                    painter: StockPriceGraphPainter(prices: data['priceHistory'] as List<double>),
                                                  ),
                                                )
                                              : const SizedBox(
                                                  height: 30,
                                                  width: 100,
                                                ),
                                          name == "Fred's Farms🚜" && !data['unlocked']
                                              ? _buildStyledButton(
                                                  label: 'Unlock',
                                                  color: Colors.blue[600]!,
                                                  onPressed: () {
                                                    gameState.unlockFredsFarms();
                                                  },
                                                  tooltip: 'Unlock Fred\'s Farms for \$1500 & 4 Politicians👨🏻‍⚖️',
                                                  width: 80,
                                                  height: 36,
                                                )
                                              : name == "Sarah's Solar☀️" && !data['unlocked']
                                                  ? _buildStyledButton(
                                                      label: 'Unlock',
                                                      color: Colors.blue[600]!,
                                                      onPressed: () {
                                                        gameState.unlockSarahsSolar();
                                                      },
                                                      tooltip: 'Unlock Sarah\'s Solar for \$3000 & 8 Politicians👨🏻‍⚖️',
                                                      width: 80,
                                                      height: 36,
                                                    )
                                                  : name == "Walter's Weapons🔫" && !data['unlocked']
                                                      ? _buildStyledButton(
                                                          label: 'Unlock',
                                                          color: Colors.blue[600]!,
                                                          onPressed: () {
                                                            gameState.unlockWaltersWeapons();
                                                          },
                                                          tooltip: 'Unlock Walter\'s Weapons for \$10000 & 16 Politicians👨🏻‍⚖️',
                                                          width: 80,
                                                          height: 36,
                                                        )
                                                      : Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            _buildStyledButton(
                                                              label: '−',
                                                              color: Colors.red[600]!,
                                                              onPressed: () {
                                                                gameState.sellStock(name, gameState.sharesPerClick);
                                                              },
                                                              tooltip: 'Sell ${gameState.sharesPerClick} shares',
                                                            ),
                                                            Padding(
                                                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                                              child: Text(
                                                                '${data['amount']}',
                                                                style: const TextStyle(fontSize: 16),
                                                              ),
                                                            ),
                                                            _buildStyledButton(
                                                              label: '+',
                                                              color: Colors.green[600]!,
                                                              onPressed: () {
                                                                gameState.buyStock(name, gameState.sharesPerClick);
                                                              },
                                                              tooltip: 'Buy ${gameState.sharesPerClick} shares',
                                                            ),
                                                          ],
                                                        ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      name == "Fred's Farms🚜" && !data['unlocked']
                                          ? const Text(
                                              'Locked: Requires \$1500 & 4 Politicians👨🏻‍⚖️',
                                              style: TextStyle(fontSize: 14, color: Colors.grey),
                                            )
                                          : name == "Sarah's Solar☀️" && !data['unlocked']
                                              ? const Text(
                                                  'Locked: Requires \$3000 & 8 Politicians👨🏻‍⚖️',
                                                  style: TextStyle(fontSize: 14, color: Colors.grey),
                                                )
                                              : name == "Walter's Weapons🔫" && !data['unlocked']
                                                  ? const Text(
                                                      'Locked: Requires \$10000 & 16 Politicians👨🏻‍⚖️',
                                                      style: TextStyle(fontSize: 14, color: Colors.grey),
                                                    )
                                                  : Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Price: \$${data['value'].toStringAsFixed(2)}',
                                                          style: const TextStyle(fontSize: 14),
                                                        ),
                                                        Text(
                                                          'Dividend: \$${gameState._calculateDividend(data['value'], stockName: name).toStringAsFixed(2)}/min',
                                                          style: const TextStyle(fontSize: 14),
                                                        ),
                                                      ],
                                                    ),
                                      const SizedBox(height: 4),
                                      (name == "Fred's Farms🚜" || name == "Sarah's Solar☀️" || name == "Walter's Weapons🔫") && !data['unlocked']
                                          ? const SizedBox.shrink()
                                          : Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Total Value: \$${totalValue.toStringAsFixed(2)}',
                                                  style: const TextStyle(fontSize: 14),
                                                ),
                                                Text(
                                                  'Total Dividend: \$${totalDividend.toStringAsFixed(2)}/min',
                                                  style: const TextStyle(fontSize: 14),
                                                ),
                                              ],
                                            ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text('Net Worth', style: TextStyle(fontSize: 18)),
                            Text(
                              '\$${gameState.calculateNetWorth().toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Text('Minutely Dividend', style: TextStyle(fontSize: 18)),
                            Text(
                              '\$${gameState.calculateMinutelyDividend().toStringAsFixed(2)}/min',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (gameState.currentEvent.isNotEmpty)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.7),
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          '📰 ',
                          style: TextStyle(fontSize: 24),
                        ),
                        Text(
                          gameState.currentEvent,
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _getUpgradeLabel(GameState gameState) {
    if (gameState.lobbyingLevel == 0) return 'Upgrade Lobbying \$10,000';
    if (gameState.lobbyingLevel == 1) return 'Upgrade Lobbying \$100,000';
    if (gameState.lobbyingLevel == 2) return 'Upgrade Lobbying \$1,000,000';
    return 'Max Level';
  }

  bool _canAffordUpgrade(GameState gameState) {
    if (gameState.lobbyingLevel == 0) return gameState.cash >= 10000;
    if (gameState.lobbyingLevel == 1) return gameState.cash >= 100000;
    if (gameState.lobbyingLevel == 2) return gameState.cash >= 1000000;
    return false;
  }
}

class StockPriceGraphPainter extends CustomPainter {
  final List<double> prices;

  StockPriceGraphPainter({required this.prices});

  @override
  void paint(Canvas canvas, Size size) {
    if (prices.length < 2) return;

    final paint = Paint()
      ..color = prices.last > prices.first ? Colors.green : Colors.red
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    double maxPrice = prices.reduce((a, b) => a > b ? a : b);
    double minPrice = prices.reduce((a, b) => a < b ? a : b);
    double priceRange = maxPrice - minPrice;
    if (priceRange == 0) priceRange = 1;

    double xStep = size.width / (prices.length - 1);
    for (int i = 0; i < prices.length; i++) {
      double x = i * xStep;
      double y = size.height - ((prices[i] - minPrice) / priceRange) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    final axisPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), axisPaint);
  }

  @override
  bool shouldRepaint(covariant StockPriceGraphPainter oldDelegate) {
    return oldDelegate.prices != prices;
  }
}

class GameState extends ChangeNotifier {
  double cash = 500.0;
  int politicians = 10;
  int lobbyingLevel = 0;
  int sharesPerClick = 1;
  bool _hasShownReviewPrompt = false;

  // SUBSIDY STATE
  bool isFarmSubsidized = false;
  bool isSolarSubsidized = false;
  Timer? subsidyTimer;
  Timer? solarSubsidyTimer;

  final Map<String, Map<String, dynamic>> stocks = {
    'Bonds📄': {
      'amount': 5,
      'value': 100.0,
      'fluctuationRange': 0.0,
      'priceHistory': [100.0, 100.0],
      'unlocked': true,
    },
    "Oliver's Oil🛢️": {
      'amount': 0,
      'value': 100.0,
      'fluctuationRange': -5.0,
      'priceHistory': [100.0, 100.0],
      'unlocked': true,
    },
    "Ryan's Retail🛍️": {
      'amount': 0,
      'value': 100.0,
      'fluctuationRange': 10.0,
      'priceHistory': [100.0, 100.0],
      'unlocked': true,
    },
    "Steve's Steel🏭": {
      'amount': 0,
      'value': 200.0,
      'fluctuationRange': 15.0,
      'priceHistory': [200.0, 200.0],
      'unlocked': true,
    },
    "Fred's Farms🚜": {
      'amount': 0,
      'value': 300.0,
      'fluctuationRange': 20.0,
      'priceHistory': [300.0, 300.0],
      'unlocked': false,
    },
    "Sarah's Solar☀️": {
      'amount': 0,
      'value': 300.0,
      'fluctuationRange': 20.0,
      'priceHistory': [300.0, 300.0],
      'unlocked': false,
    },
    "Walter's Weapons🔫": {
      'amount': 0,
      'value': 400.0,
      'fluctuationRange': -10.0,
      'priceHistory': [400.0, 400.0],
      'unlocked': false,
    },
  };

  final Random random = Random();
  String currentEvent = '';
  Timer? eventDisplayTimer;
  DateTime? lastElectionTime;
  Timer? electionTimer;
  bool canCollectPoliticians = false;
  String electionCountdown = '';

  // ADMOB PROPERTIES
  RewardedAd? _rewardedAd;
  int adsWatchedToday = 0;
  String lastAdDate = "";
  final int maxAdsPerDay = 7;

  GameState() {
    _initializeElectionTimer();
  }

  // ADMOB METHODS
  void loadRewardedAd() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-1650268416550545/9160991877', // Real ID
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
        },
      ),
    );
  }

  void _resetAdCounterIfNewDay() {
    String today = DateTime.now().toString().split(' ')[0];
    if (lastAdDate != today) {
      adsWatchedToday = 0;
      lastAdDate = today;
      _saveGameState();
    }
  }

  void showRewardedAd() {
    _resetAdCounterIfNewDay();

    if (adsWatchedToday >= maxAdsPerDay) {
      currentEvent = 'Daily Ad Limit Reached (7/7)';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
      return;
    }

    if (_rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          loadRewardedAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          loadRewardedAd();
        },
      );
      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          adsWatchedToday++;
          reduceTimerByOneHour();
          _saveGameState();
        },
      );
      _rewardedAd = null;
    }
  }

  void reduceTimerByOneHour() {
    if (lastElectionTime != null) {
      lastElectionTime = lastElectionTime!.subtract(const Duration(hours: 1));
      _updateCountdown();
      notifyListeners();
    }
  }

  Future<void> signInGooglePlay() async {
    try {
      await GamesServices.signIn();
    } catch (_) {}
  }

  void _initializeElectionTimer() async {
    final prefs = await SharedPreferences.getInstance();
    final savedElectionTime = prefs.getInt('lastElectionTime');
    if (savedElectionTime != null) {
      lastElectionTime = DateTime.fromMillisecondsSinceEpoch(savedElectionTime);
      final timeSinceLastElection = DateTime.now().difference(lastElectionTime!);
      if (timeSinceLastElection.inSeconds >= 4 * 60 * 60) {
        canCollectPoliticians = true;
      } else {
        canCollectPoliticians = false;
        _updateCountdown();
      }
    } else {
      lastElectionTime = DateTime.now();
      canCollectPoliticians = true;
    }

    electionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final timeSinceLastElection = DateTime.now().difference(lastElectionTime!);
      if (timeSinceLastElection.inSeconds >= 4 * 60 * 60) {
        canCollectPoliticians = true;
        electionCountdown = '';
      } else {
        canCollectPoliticians = false;
        _updateCountdown();
      }
      notifyListeners();
    });
  }

  void _updateCountdown() {
    final timeSinceLastElection = DateTime.now().difference(lastElectionTime!);
    final remainingSeconds = (4 * 60 * 60) - timeSinceLastElection.inSeconds;
    if (remainingSeconds > 0) {
      final hours = (remainingSeconds ~/ 3600).toString().padLeft(2, '0');
      final minutes = ((remainingSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
      final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
      electionCountdown = '$hours:$minutes:$seconds';
    } else {
      electionCountdown = '';
    }
  }

  void collectPoliticians() {
    if (canCollectPoliticians) {
      politicians += (3 + lobbyingLevel);
      lastElectionTime = DateTime.now();
      canCollectPoliticians = false;
      _saveGameState();
      _updateCountdown();
      notifyListeners();
    }
  }

  void upgradeLobbying() {
    double cost = 0.0;
    if (lobbyingLevel == 0) cost = 10000.0;
    else if (lobbyingLevel == 1) cost = 100000.0;
    else if (lobbyingLevel == 2) cost = 1000000.0;
    else if (lobbyingLevel == 3) cost = 10000000.0;
    else if (lobbyingLevel == 4) cost = 100000000.0;
    else if (lobbyingLevel == 5) cost = 1000000000.0;

    if (cost > 0 && cash >= cost) {
      cash -= cost;
      lobbyingLevel++;
      notifyListeners();
      _saveGameState();
    }
  }

  void upgradeHighFrequencyTrading() {
    if (politicians >= 5) {
      politicians -= 5;
      sharesPerClick += 1;
      currentEvent = 'Trading Speed Increased!';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
      _saveGameState();
    }
  }

  Future<void> loadGameState() async {
    final prefs = await SharedPreferences.getInstance();
    cash = prefs.getDouble('cash') ?? cash;
    politicians = prefs.getInt('politicians') ?? politicians;
    lobbyingLevel = prefs.getInt('lobbyingLevel') ?? 0;
    sharesPerClick = prefs.getInt('sharesPerClick') ?? 1;
    _hasShownReviewPrompt = prefs.getBool('hasShownReviewPrompt') ?? false;
    
    adsWatchedToday = prefs.getInt('adsWatchedToday') ?? 0;
    lastAdDate = prefs.getString('lastAdDate') ?? "";
    _resetAdCounterIfNewDay();

    for (var stockName in stocks.keys) {
      stocks[stockName]!['amount'] = prefs.getInt('${stockName}_amount') ?? stocks[stockName]!['amount'];
      stocks[stockName]!['value'] = prefs.getDouble('${stockName}_value') ?? stocks[stockName]!['value'];
      stocks[stockName]!['unlocked'] = prefs.getBool('${stockName}_unlocked') ?? stocks[stockName]!['unlocked'];
      stocks[stockName]!['priceHistory'] = prefs.getStringList('${stockName}_priceHistory')?.map((e) => double.parse(e)).toList() ?? [stocks[stockName]!['value'], stocks[stockName]!['value']];
    }
    notifyListeners();
  }

  Future<void> _saveGameState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('cash', cash);
    await prefs.setInt('politicians', politicians);
    await prefs.setInt('lobbyingLevel', lobbyingLevel);
    await prefs.setInt('sharesPerClick', sharesPerClick);
    await prefs.setBool('hasShownReviewPrompt', _hasShownReviewPrompt);
    await prefs.setInt('adsWatchedToday', adsWatchedToday);
    await prefs.setString('lastAdDate', lastAdDate);
    if (lastElectionTime != null) {
      await prefs.setInt('lastElectionTime', lastElectionTime!.millisecondsSinceEpoch);
    }

    for (var stockName in stocks.keys) {
      await prefs.setInt('${stockName}_amount', stocks[stockName]!['amount']);
      await prefs.setDouble('${stockName}_value', stocks[stockName]!['value']);
      await prefs.setBool('${stockName}_unlocked', stocks[stockName]!['unlocked']);
      await prefs.setStringList('${stockName}_priceHistory', (stocks[stockName]!['priceHistory'] as List<double>).map((e) => e.toString()).toList());
    }
  }

  Future<void> _requestReview() async {
    if (!_hasShownReviewPrompt) {
      final InAppReview inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
        _hasShownReviewPrompt = true;
        await _saveGameState();
        notifyListeners();
      }
    }
  }

  void initializePriceHistory() {
    for (var entry in stocks.entries) {
      if (entry.value['unlocked']) {
        List<double> history = entry.value['priceHistory'];
        for (int i = 0; i < 5; i++) {
          if (i > 0) {
            double fluctuation = (random.nextDouble() - 0.5) * entry.value['fluctuationRange'];
            entry.value['value'] += fluctuation;
            if (entry.value['value'] < 50) entry.value['value'] = 50.0;
          }
          history.add(entry.value['value']);
        }
        if (history.length > 6) history.removeRange(0, history.length - 6);
      }
    }
    notifyListeners();
  }

  double _calculateDividend(double value, {String stockName = ''}) {
    double baseDividend = 0.0;
    if (stockName == "Ryan's Retail🛍️") {
      if (value <= 50) baseDividend = 0.0;
      else if (value <= 150) baseDividend = 1.0;
      else if (value <= 300) baseDividend = 2.0;
      else if (value <= 500) baseDividend = 3.0;
      else if (value <= 750) baseDividend = 4.0;
      else baseDividend = 5.0;
    } else if (stockName == "Steve's Steel🏭") {
      if (value <= 200) baseDividend = 0.0;
      else if (value <= 400) baseDividend = 1.0;
      else if (value <= 600) baseDividend = 3.0;
      else if (value <= 800) baseDividend = 6.0;
      else if (value <= 1000) baseDividend = 10.0;
      else baseDividend = 15.0;
    } else {
      baseDividend = (value / 100.0).floor().toDouble();
    }

    if (stockName == "Fred's Farms🚜" && isFarmSubsidized) {
      return baseDividend * 3;
    }
    if (stockName == "Sarah's Solar☀️" && isSolarSubsidized) {
      return baseDividend * 3;
    }
    return baseDividend;
  }

  void unlockFredsFarms() {
    if (cash >= 1500 && politicians >= 4 && !stocks["Fred's Farms🚜"]!['unlocked']) {
      cash -= 1500;
      politicians -= 4;
      stocks["Fred's Farms🚜"]!['unlocked'] = true;
      stocks["Fred's Farms🚜"]!['amount'] = 5;
      currentEvent = 'Fred\'s Farms Unlocked!';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      _requestReview();
      notifyListeners();
    }
  }

  void unlockSarahsSolar() {
    if (cash >= 3000 && politicians >= 8 && !stocks["Sarah's Solar☀️"]!['unlocked']) {
      cash -= 3000;
      politicians -= 8;
      stocks["Sarah's Solar☀️"]!['unlocked'] = true;
      stocks["Sarah's Solar☀️"]!['amount'] = 10;
      currentEvent = 'Sarah\'s Solar Unlocked!';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      _requestReview();
      notifyListeners();
    }
  }

  void unlockWaltersWeapons() {
    if (cash >= 10000 && politicians >= 16 && !stocks["Walter's Weapons🔫"]!['unlocked']) {
      cash -= 10000;
      politicians -= 16;
      stocks["Walter's Weapons🔫"]!['unlocked'] = true;
      stocks["Walter's Weapons🔫"]!['amount'] = 20;
      currentEvent = 'Walter\'s Weapons Unlocked!';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      _requestReview();
      notifyListeners();
    }
  }

  void triggerTariffs() {
    if (politicians >= 5) {
      politicians -= 5;
      stocks["Ryan's Retail🛍️"]!['value'] *= 0.5;
      stocks["Steve's Steel🏭"]!['value'] += 150;
      if (stocks["Ryan's Retail🛍️"]!['value'] < 50) stocks["Ryan's Retail🛍️"]!['value'] = 50.0;
      if (stocks["Steve's Steel🏭"]!['value'] < 50) stocks["Steve's Steel🏭"]!['value'] = 50.0;
      stocks["Ryan's Retail🛍️"]!['priceHistory'].add(stocks["Ryan's Retail🛍️"]!['value']);
      stocks["Steve's Steel🏭"]!['priceHistory'].add(stocks["Steve's Steel🏭"]!['value']);
      currentEvent = 'Tariffs Enacted';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void triggerFreeTrade() {
    if (politicians >= 5) {
      politicians -= 5;
      stocks["Steve's Steel🏭"]!['value'] *= 0.5;
      stocks["Ryan's Retail🛍️"]!['value'] += 50.0;
      if (stocks["Steve's Steel🏭"]!['value'] < 50) stocks["Steve's Steel🏭"]!['value'] = 50.0;
      if (stocks["Ryan's Retail🛍️"]!['value'] < 50) stocks["Ryan's Retail🛍️"]!['value'] = 50.0;
      stocks["Steve's Steel🏭"]!['priceHistory'].add(stocks["Steve's Steel🏭"]!['value']);
      stocks["Ryan's Retail🛍️"]!['priceHistory'].add(stocks["Ryan's Retail🛍️"]!['value']);
      currentEvent = 'Free Trade Agreement Enacted';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void triggerFarmSubsidies() {
    if (politicians >= 5 && stocks["Fred's Farms🚜"]!['unlocked']) {
      politicians -= 5;
      isFarmSubsidized = true;
      currentEvent = 'Farm Subsidies Active (5m)';
      
      subsidyTimer?.cancel();
      subsidyTimer = Timer(const Duration(minutes: 5), () {
        isFarmSubsidized = false;
        notifyListeners();
      });

      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void triggerSolarSubsidies() {
    if (politicians >= 5 && stocks["Sarah's Solar☀️"]!['unlocked']) {
      politicians -= 5;
      isSolarSubsidized = true;
      currentEvent = 'Solar Subsidies Active (5m)';
      
      solarSubsidyTimer?.cancel();
      solarSubsidyTimer = Timer(const Duration(minutes: 5), () {
        isSolarSubsidized = false;
        notifyListeners();
      });

      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void triggerWar() {
    if (politicians >= 5 && stocks["Walter's Weapons🔫"]!['unlocked']) {
      politicians -= 5;
      for (var entry in stocks.entries) {
        if (entry.value['unlocked'] && entry.key != "Walter's Weapons🔫" && entry.key != 'Bonds📄') {
          entry.value['value'] *= 0.7;
          if (entry.value['value'] < 50) entry.value['value'] = 50.0;
          entry.value['priceHistory'].add(entry.value['value']);
        }
      }
      double walterValue = stocks["Walter's Weapons🔫"]!['value'] * 1.3 + 200;
      stocks["Walter's Weapons🔫"]!['value'] = walterValue < 50 ? 50.0 : walterValue;
      stocks["Walter's Weapons🔫"]!['priceHistory'].add(stocks["Walter's Weapons🔫"]!['value']);
      currentEvent = 'War Declared';
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void buyStock(String stockName, int amount) {
    if (stocks.containsKey(stockName) && stocks[stockName]!['unlocked']) {
      double stockValue = stocks[stockName]!['value'];
      double cost = stockValue * amount;
      if (cash >= cost) {
        cash -= cost;
        stocks[stockName]!['amount'] += amount;
        notifyListeners();
      }
    }
  }

  void sellStock(String stockName, int amount) {
    if (stocks.containsKey(stockName) && stocks[stockName]!['unlocked']) {
      if (stocks[stockName]!['amount'] >= amount) {
        double stockValue = stocks[stockName]!['value'];
        double revenue = stockValue * amount;
        cash += revenue;
        stocks[stockName]!['amount'] -= amount;
        notifyListeners();
      }
    }
  }

  void updateStockPrices() {
    for (var entry in stocks.entries) {
      if (entry.value['unlocked']) {
        List<double> history = entry.value['priceHistory'];
        if (entry.key != 'Bonds📄') {
          double range = entry.value['fluctuationRange'];
          double fluctuation = (random.nextDouble() - 0.4) * 2 * range;
          entry.value['value'] += fluctuation;
          if (entry.value['value'] < 50) entry.value['value'] = 50.0;
          history.add(entry.value['value']);
        } else {
          history.add(entry.value['value']);
        }
        if (history.length > 6) history.removeAt(0);
      }
    }
    notifyListeners();
  }

  void checkRandomEvents() {
    double eventChance = random.nextDouble();
    String eventName = '';
    
    // Adjusted Bad Harvest chance if subsidized
    double badHarvestThreshold = isFarmSubsidized ? 0.005 : 0.01;

    if (eventChance < badHarvestThreshold && stocks["Fred's Farms🚜"]!['unlocked']) {
      stocks["Fred's Farms🚜"]!['value'] *= (1 - 0.333);
      if (stocks["Fred's Farms🚜"]!['value'] < 50) stocks["Fred's Farms🚜"]!['value'] = 50.0;
      stocks["Fred's Farms🚜"]!['priceHistory'].add(stocks["Fred's Farms🚜"]!['value']);
      eventName = 'Bad Harvest';
    } else if (eventChance < 0.02) {
      stocks["Ryan's Retail🛍️"]!['value'] *= 0.5;
      stocks["Steve's Steel🏭"]!['value'] += 150;
      if (stocks["Ryan's Retail🛍️"]!['value'] < 50) stocks["Ryan's Retail🛍️"]!['value'] = 50.0;
      if (stocks["Steve's Steel🏭"]!['value'] < 50) stocks["Steve's Steel🏭"]!['value'] = 50.0;
      stocks["Ryan's Retail🛍️"]!['priceHistory'].add(stocks["Ryan's Retail🛍️"]!['value']);
      stocks["Steve's Steel🏭"]!['priceHistory'].add(stocks["Steve's Steel🏭"]!['value']);
      eventName = 'Tariffs';
    } else if (eventChance < 0.03) {
      stocks["Steve's Steel🏭"]!['value'] *= 0.5;
      stocks["Ryan's Retail🛍️"]!['value'] += 50.0;
      if (stocks["Steve's Steel🏭"]!['value'] < 50) stocks["Steve's Steel🏭"]!['value'] = 50.0;
      if (stocks["Ryan's Retail🛍️"]!['value'] < 50) stocks["Ryan's Retail🛍️"]!['value'] = 50.0;
      stocks["Steve's Steel🏭"]!['priceHistory'].add(stocks["Steve's Steel🏭"]!['value']);
      stocks["Ryan's Retail🛍️"]!['priceHistory'].add(stocks["Ryan's Retail🛍️"]!['value']);
      eventName = 'Free Trade Agreement';
    } else if (eventChance < 0.04) {
      stocks["Oliver's Oil🛢️"]!['value'] += 100;
      if (stocks["Sarah's Solar☀️"]!['unlocked']) {
        stocks["Sarah's Solar☀️"]!['value'] *= 0.6;
        if (stocks["Sarah's Solar☀️"]!['value'] < 50) stocks["Sarah's Solar☀️"]!['value'] = 50.0;
        stocks["Sarah's Solar☀️"]!['priceHistory'].add(stocks["Sarah's Solar☀️"]!['value']);
      }
      stocks["Oliver's Oil🛢️"]!['priceHistory'].add(stocks["Oliver's Oil🛢️"]!['value']);
      eventName = 'Oil Discovery';
    } else if (eventChance < 0.05 && stocks["Sarah's Solar☀️"]!['unlocked']) {
      double solarBonus = isSolarSubsidized ? 400.0 : 200.0;
      stocks["Sarah's Solar☀️"]!['value'] += solarBonus;
      for (var entry in stocks.entries) {
        if (entry.key != "Sarah's Solar☀️" && entry.value['unlocked'] && entry.key != 'Bonds📄') {
          entry.value['value'] *= 0.9;
          if (entry.value['value'] < 50) entry.value['value'] = 50.0;
          entry.value['priceHistory'].add(entry.value['value']);
        }
      }
      stocks["Sarah's Solar☀️"]!['priceHistory'].add(stocks["Sarah's Solar☀️"]!['value']);
      eventName = 'Solar Flare';
    } else if (eventChance < 0.06 && stocks["Walter's Weapons🔫"]!['unlocked']) {
      for (var entry in stocks.entries) {
        if (entry.value['unlocked'] && entry.key != "Walter's Weapons🔫" && entry.key != 'Bonds📄') {
          entry.value['value'] *= 0.7;
          if (entry.value['value'] < 50) entry.value['value'] = 50.0;
          entry.value['priceHistory'].add(entry.value['value']);
        }
      }
      double walterValue = stocks["Walter's Weapons🔫"]!['value'] * 1.3 + 200;
      stocks["Walter's Weapons🔫"]!['value'] = walterValue < 50 ? 50.0 : walterValue;
      stocks["Walter's Weapons🔫"]!['priceHistory'].add(stocks["Walter's Weapons🔫"]!['value']);
      eventName = 'War';
    } else if (eventChance < 0.07 && stocks["Walter's Weapons🔫"]!['unlocked']) {
      stocks["Walter's Weapons🔫"]!['value'] *= 0.7;
      if (stocks["Walter's Weapons🔫"]!['value'] < 50) stocks["Walter's Weapons🔫"]!['value'] = 50.0;
      stocks["Walter's Weapons🔫"]!['priceHistory'].add(stocks["Walter's Weapons🔫"]!['value']);
      eventName = 'Peace Treaty';
    }

    for (var entry in stocks.entries) {
      List<double> history = entry.value['priceHistory'];
      if (history.length > 6) history.removeAt(0);
    }

    if (eventName.isNotEmpty) {
      currentEvent = eventName;
      eventDisplayTimer?.cancel();
      eventDisplayTimer = Timer(const Duration(seconds: 3), () {
        currentEvent = '';
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void payDividends() {
    double minuteDividend = calculateMinutelyDividend();
    cash += minuteDividend;
    notifyListeners();
  }

  double calculateNetWorth() {
    double totalValue = cash;
    for (var data in stocks.values) {
      if (data['unlocked']) totalValue += data['amount'] * data['value'];
    }
    return totalValue;
  }

  double calculateMinutelyDividend() {
    double total = 0.0;
    for (var entry in stocks.entries) {
      if (entry.value['unlocked']) {
        double dividend = _calculateDividend(entry.value['value'], stockName: entry.key);
        total += entry.value['amount'] * dividend;
      }
    }
    return total;
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _saveGameState();
  }
}