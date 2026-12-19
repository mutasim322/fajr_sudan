cat > lib/main.dart << 'EOF'
import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'data/cache/cache_manager.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FajrApp());
}

class FajrApp extends StatefulWidget {
  const FajrApp({super.key});
  @override
  State<FajrApp> createState() => _FajrAppState();
}

class _FajrAppState extends State<FajrApp> {
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final dark = await CacheManager.isDarkMode();
    if (mounted) setState(() => _darkMode = dark);
  }

  void toggleTheme() async {
    setState(() => _darkMode = !_darkMode);
    await CacheManager.setDarkMode(_darkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'فجر السودان',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: HomeScreen(
        darkMode: _darkMode,
        onToggleTheme: toggleTheme,
      ),
    );
  }
}
EOF
