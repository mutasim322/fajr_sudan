#!/bin/bash
set -e

mkdir -p lib/screens

cat > lib/screens/home_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../widgets/ad_banner.dart';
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
          const AdBanner(),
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

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  IconData _sectionIcon(String tab) {
    switch (tab) {
      case 'الرئيسية': return Icons.home;
      case 'محلية': return Icons.location_city;
      case 'اقتصاد': return Icons.trending_up;
      case 'تحقيقات': return Icons.search;
      case 'رياضة': return Icons.sports_soccer;
      case 'صحة': return Icons.health_and_safety;
      case 'عالمية': return Icons.public;
      case 'منوعات': return Icons.theater_comedy;
      case 'اعمدة الرأي': return Icons.edit;
      case 'قضايا المجتمع': return Icons.groups;
      default: return Icons.folder;
    }
  }

  Widget _socialBar() {
    final items = [
      {'icon': Icons.chat, 'color': const Color(0xFF25D366), 'url': 'https://wa.me/249000000000'},
      {'icon': Icons.facebook, 'color': const Color(0xFF1877F2), 'url': 'https://facebook.com/fajrsudannews'},
      {'icon': Icons.close, 'color': Colors.black, 'url': 'https://twitter.com/fajrsudannews'},
      {'icon': Icons.music_note, 'color': Colors.black, 'url': 'https://tiktok.com/@fajrsudannews'},
      {'icon': Icons.camera_alt, 'color': const Color(0xFFE1306C), 'url': 'https://instagram.com/fajrsudannews'},
      {'icon': Icons.play_arrow, 'color': Colors.red, 'url': 'https://youtube.com/@fajrsudannews'},
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: items.map((item) {
          return InkWell(
            onTap: () => _launch(item['url'] as String),
            borderRadius: BorderRadius.circular(20),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: (item['color'] as Color).withValues(alpha: 0.12),
              child: Icon(item['icon'] as IconData, color: item['color'] as Color, size: 20),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionTile(BuildContext context, String tab) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => _SectionScreen(tab: tab)),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: Icon(
                  _sectionIcon(tab),
                  size: 45,
                  color: kBlue,
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: kRed.withValues(alpha: 0.9),
              child: Text(
                tab,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأقسام')),
      body: ListView(
        children: [
          Image.asset(
            'assets/images/header.png',
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(height: 120, color: kBlue),
          ),
          _socialBar(),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: kTabs.map((tab) => _sectionTile(context, tab)).toList(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: InkWell(
              onTap: () => _launch('https://wa.me/249000000000'),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kBlue.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.email_outlined, color: kBlue),
                    const SizedBox(width: 8),
                    Text(
                      'راسلنا',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kBlue),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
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
      body: Column(
        children: [
          const WeatherBar(),
          const AdBanner(),
          Expanded(child: PostList(tab: tab)),
        ],
      ),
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
