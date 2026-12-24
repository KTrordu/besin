import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/auto_backup_provider.dart';
import 'providers/draft_provider.dart';
import 'providers/food_library_provider.dart';
import 'providers/nutrition_provider.dart';
import 'providers/workout_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/foods_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/workout_screen.dart';
import 'services/storage_service.dart';
import 'services/today_widget.dart';
import 'widgets/auto_backup_watcher.dart';
import 'widgets/day_change_watcher.dart';

// English first: it is the fallback for unsupported device languages.
const _supportedLocales = [
  Locale('en'),
  Locale('tr'),
  Locale('fr'),
  Locale('de'),
  Locale('es'),
  Locale('pt'),
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    initializeDateFormatting('tr'),
    initializeDateFormatting('en'),
    initializeDateFormatting('fr'),
    initializeDateFormatting('de'),
    initializeDateFormatting('es'),
    initializeDateFormatting('pt'),
  ]);

  final storage = StorageService();
  final nutritionProvider = NutritionProvider(storage: storage);
  final foodLibraryProvider = FoodLibraryProvider(storage: storage);
  final workoutProvider = WorkoutProvider(storage: storage);
  final draftProvider = DraftProvider(storage: storage);
  final autoBackupProvider = AutoBackupProvider(storage: storage);
  bool initFailed = false;
  try {
    await Future.wait([
      nutritionProvider.init(),
      foodLibraryProvider.init(),
      workoutProvider.init(),
    ]);
    await draftProvider.init(
      nutrition: nutritionProvider,
      library: foodLibraryProvider,
    );
    autoBackupProvider.init();
    TodayWidgetUpdater(nutritionProvider).start();
  } catch (_) {
    initFailed = true;
  }

  runApp(
    initFailed
        ? InitErrorApp(onExportRawData: storage.exportRawData)
        : MultiProvider(
            providers: [
              Provider<StorageService>.value(value: storage),
              ChangeNotifierProvider.value(value: nutritionProvider),
              ChangeNotifierProvider.value(value: foodLibraryProvider),
              ChangeNotifierProvider.value(value: workoutProvider),
              ChangeNotifierProvider.value(value: draftProvider),
              ChangeNotifierProvider.value(value: autoBackupProvider),
            ],
            child: const KaloriTakipApp(),
          ),
  );
}

// ──────────────────────────────────────────────────
// Startup error screen (storage / SharedPreferences failure)
// ──────────────────────────────────────────────────

class InitErrorApp extends StatelessWidget {
  const InitErrorApp({super.key, required this.onExportRawData});

  final Future<void> Function() onExportRawData;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: _supportedLocales,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50)),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.dark,
        ),
      ),
      home: _InitErrorPage(onExportRawData: onExportRawData),
    );
  }
}

class _InitErrorPage extends StatelessWidget {
  const _InitErrorPage({required this.onExportRawData});

  final Future<void> Function() onExportRawData;

  Future<void> _export(BuildContext context) async {
    try {
      await onExportRawData();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.exportFailed(e.toString()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 20),
                Text(
                  l10n.initErrorBody,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _export(context),
                  icon: const Icon(Icons.ios_share),
                  label: Text(l10n.exportRawData),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Main app
// ──────────────────────────────────────────────────

class KaloriTakipApp extends StatelessWidget {
  const KaloriTakipApp({super.key});

  static const _seedColor = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Besin :3',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: _supportedLocales,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      ),
      home: const DayChangeWatcher(
        child: AutoBackupWatcher(child: _MainNavigation()),
      ),
    );
  }
}

// Tabs are tracked by identity, not position: the workout tab can be hidden.
enum _Tab {
  today(DashboardScreen()),
  foods(FoodsScreen()),
  workout(WorkoutScreen()),
  stats(StatsScreen()),
  settings(SettingsScreen());

  const _Tab(this.screen);

  final Widget screen;
}

class _MainNavigation extends StatefulWidget {
  const _MainNavigation();

  @override
  State<_MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<_MainNavigation> {
  _Tab _current = _Tab.today;

  // Only build a tab on first visit; keep it alive in Offstage afterwards.
  final Set<_Tab> _builtTabs = {_Tab.today};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reportDamaged());
  }

  void _reportDamaged() {
    if (!mounted) return;
    final count = context.read<StorageService>().takeNewlyDamagedCount();
    if (count == 0) return;
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.damagedRecordsTitle),
        content: Text(l10n.damagedRecordsBody(count)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
  }

  /// Shrinks the tab names just enough for the longest word to stay in one
  /// piece, with a large font or on a narrow screen.
  WidgetStateProperty<TextStyle?> _labelStyle(
    BuildContext context,
    List<String> labels,
  ) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelMedium!;
    // NavigationBar lets its labels grow by at most this much.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    var widest = 0.0;
    for (final word in labels.expand((label) => label.split(' '))) {
      final painter = TextPainter(
        text: TextSpan(
          text: word,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      widest = max(widest, painter.width);
      painter.dispose();
    }
    final room = MediaQuery.sizeOf(context).width / labels.length - 4;
    final size = style.fontSize! * min(1, room / widest);
    return WidgetStateProperty.resolveWith(
      (states) => style.copyWith(
        fontSize: size,
        letterSpacing: style.letterSpacing! * min(1, room / widest),
        color: states.contains(WidgetState.selected)
            ? theme.colorScheme.onSurface
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  NavigationDestination _destination(_Tab tab, AppLocalizations l10n) {
    final (icon, selectedIcon, label) = switch (tab) {
      _Tab.today => (Icons.home_outlined, Icons.home, l10n.navToday),
      _Tab.foods => (
        Icons.lunch_dining_outlined,
        Icons.lunch_dining,
        l10n.navFoods,
      ),
      _Tab.workout => (
        Icons.fitness_center_outlined,
        Icons.fitness_center,
        l10n.navWorkout,
      ),
      _Tab.stats => (Icons.bar_chart_outlined, Icons.bar_chart, l10n.navStats),
      _Tab.settings => (
        Icons.settings_outlined,
        Icons.settings,
        l10n.navSettings,
      ),
    };
    return NavigationDestination(
      icon: Icon(icon),
      selectedIcon: Icon(selectedIcon),
      label: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final showWorkout = context.select<NutritionProvider, bool>(
      (p) => p.enableWorkoutTracking,
    );
    final visible = [
      for (final tab in _Tab.values)
        if (tab != _Tab.workout || showWorkout) tab,
    ];
    if (!visible.contains(_current)) _current = _Tab.today;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // One child per tab, hidden or not, so the others keep their state.
          for (final tab in _Tab.values)
            if (visible.contains(tab) && _builtTabs.contains(tab))
              Offstage(
                offstage: tab != _current,
                child: TickerMode(enabled: tab == _current, child: tab.screen),
              )
            else
              const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: visible.indexOf(_current),
        onDestinationSelected: (i) => setState(() {
          _current = visible[i];
          _builtTabs.add(_current);
        }),
        labelTextStyle: _labelStyle(context, [
          for (final tab in visible) _destination(tab, l10n).label,
        ]),
        destinations: [for (final tab in visible) _destination(tab, l10n)],
      ),
    );
  }
}
