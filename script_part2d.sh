#!/bin/bash
set -e

mkdir -p lib/screens

cat > lib/screens/splash_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/constants.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const SplashScreen({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.asset('assets/videos/intro.mp4');
    try {
      await _controller.initialize();
      await _controller.setVolume(0);
      await _controller.play();
      if (mounted) setState(() => _ready = true);

      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => HomeScreen(
                darkMode: widget.darkMode,
                onToggleTheme: widget.onToggleTheme,
              ),
            ),
          );
        }
      });
    } catch (_) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => HomeScreen(
                darkMode: widget.darkMode,
                onToggleTheme: widget.onToggleTheme,
              ),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: _ready
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const CircularProgressIndicator(color: kBlue),
      ),
    );
  }
}
EOF

cat > lib/screens/home_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../widgets/post_list.dart';
import '../widgets/weather_bar.dart';
import 'about_screen.dart';
import 'bookmarks_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const HomeScreen({super.key, required this.darkMode, required this.onToggleTheme});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _MainNewsTab(darkMode: widget.darkMode, onToggleTheme: widget.onToggleTheme),
      const _SectionsTab(),
      const SearchScreen(),
      const BookmarksScreen(),
      const AboutScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: Theme.of(context).cardColor,
        indicatorColor: kBlue.withValues(alpha: 0.15),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'الأقسام'),
          NavigationDestination(icon: Icon(Icons.search), label: 'البحث'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'المحفوظات'),
          NavigationDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: 'حول'),
        ],
      ),
    );
  }
}

class _MainNewsTab extends StatelessWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const _MainNewsTab({required this.darkMode, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: FlexibleSpaceBar(
          background: Image.asset(
            'assets/images/header.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: kBlue),
          ),
        ),
        title: const Text(
          'فجر السودان',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
            shadows: [Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black54)],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: onToggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          const WeatherBar(),
          Expanded(
            child: PostList(tab: kHome),
          ),
        ],
      ),
    );
  }
}

class _SectionsTab extends StatelessWidget {
  const _SectionsTab();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأقسام')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: kTabs.length,
        itemBuilder: (c, i) {
          final tab = kTabs[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const Icon(Icons.folder, color: kBlue),
              title: Text(tab, style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => _SectionScreen(tab: tab)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SectionScreen extends StatelessWidget {
  final String tab;
  const _SectionScreen({required this.tab});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tab)),
      body: PostList(tab: tab),
    );
  }
}
EOF

cat > lib/main.dart << 'EOF'
import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'data/cache/cache_manager.dart';
import 'screens/splash_screen.dart';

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
      home: SplashScreen(
        darkMode: _darkMode,
        onToggleTheme: toggleTheme,
      ),
    );
  }
}
EOF
