
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/sell_screen.dart';
import 'screens/showrooms_screen.dart';
import 'services/car_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? startupError;

  try {
    if (AppConfig.isConfigured) {
      await CarService.initialize();
    }
  } catch (error) {
    startupError = error;
  }

  runApp(IraqCarApp(startupError: startupError));
}

class IraqCarApp extends StatefulWidget {
  const IraqCarApp({super.key, this.startupError});

  final Object? startupError;

  @override
  State<IraqCarApp> createState() => _IraqCarAppState();
}

class _IraqCarAppState extends State<IraqCarApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF102B55);
    const green = Color(0xFF11845D);

    final light = ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.tajawal().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: navy,
        primary: navy,
        secondary: green,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: navy,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
      ),
    );

    final dark = ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.tajawal().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF7AA7E8),
        primary: const Color(0xFF9DBEFF),
        secondary: const Color(0xFF4CC59A),
        surface: const Color(0xFF16243A),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF0D1727),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF111E32),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF16243A),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        margin: EdgeInsets.zero,
      ),
    );

    return MaterialApp(
      title: 'معارض العراق الإلكترونية للسيارات',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: _themeMode,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: widget.startupError != null || !AppConfig.isConfigured
          ? _SetupScreen(error: widget.startupError)
          : MainShell(
              isDark: _themeMode == ThemeMode.dark,
              onToggleTheme: () {
                setState(() {
                  _themeMode = _themeMode == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
                });
              },
            ),
    );
  }
}

class _SetupScreen extends StatelessWidget {
  const _SetupScreen({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.directions_car_filled_rounded,
                      size: 55,
                      color: Color(0xFF102B55),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'تهيئة اتصال Supabase',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'أدخل رابط المشروع ومفتاح النشر العام في '
                      'lib/app_config.dart أو مررهما باستخدام dart-define. '
                      'لا تستخدم مفتاح service_role داخل التطبيق.',
                      textAlign: TextAlign.center,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '$error',
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _reloadProfile();
  }

  Future<void> _reloadProfile() async {
    final user = CarService.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => _profile = null);
      }
      return;
    }

    try {
      final data = await CarService.loadProfile(user.id);

      if (mounted) {
        setState(() => _profile = data);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _profile = null);
      }
    }
  }

  Future<void> _authenticate() async {
    final result =
        await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ),
    );

    if (result != null && mounted) {
      setState(() => _profile = result);
    }
  }

  Future<void> _openSell() async {
    if (CarService.currentUser == null || _profile == null) {
      await _authenticate();
    }

    if (!mounted || _profile == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SellScreen(profile: _profile!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(
        profile: _profile,
        onAddCar: _openSell,
        onSignIn: _authenticate,
      ),
      const ShowroomsScreen(),
      ProfileScreen(
        profile: _profile,
        onSignIn: _authenticate,
        onChanged: _reloadProfile,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: pages,
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _openSell,
              backgroundColor: const Color(0xFF11845D),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('أضف سيارتك'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) {
          setState(() => _tab = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'اكتشف',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'المعارض',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}

String carAgeLabel(DateTime date) {
  final days = DateTime.now().difference(date).inDays;

  if (days <= 0) return 'اليوم';
  if (days == 1) return 'قبل يوم';
  if (days < 7) return 'قبل $days أيام';

  return 'قبل ${(days / 7).floor()} أسابيع';
}
