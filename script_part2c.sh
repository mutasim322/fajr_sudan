#!/bin/bash
set -e

mkdir -p lib/screens

cat > lib/screens/search_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../data/api/api_client.dart';
import '../data/models/post.dart';
import '../widgets/side_post_item.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  final List<Post> _results = [];
  bool _loading = false;
  bool _searched = false;

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _searched = true;
      _results.clear();
    });
    try {
      final list = await ApiClient.getPosts(tab: '', page: 1, search: q);
      if (!mounted) return;
      setState(() {
        _results.addAll(list);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'ابحث عن خبر...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
          onSubmitted: (_) => _search(),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: _search),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty && _searched
              ? const Center(child: Text('لا توجد نتائج'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _results.length,
                  itemBuilder: (c, i) => SidePostItem(
                    post: _results[i],
                    heroTag: 'search_${_results[i].id}',
                  ),
                ),
    );
  }
}
EOF

cat > lib/screens/bookmarks_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../data/cache/cache_manager.dart';
import '../data/models/post.dart';
import '../widgets/side_post_item.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Post>? _bookmarks;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await CacheManager.getBookmarks();
    if (mounted) setState(() => _bookmarks = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأخبار المحفوظة')),
      body: _bookmarks == null
          ? const Center(child: CircularProgressIndicator())
          : _bookmarks!.isEmpty
              ? const Center(child: Text('لا توجد أخبار محفوظة'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _bookmarks!.length,
                  itemBuilder: (c, i) => SidePostItem(
                    post: _bookmarks![i],
                    heroTag: 'bm_${_bookmarks![i].id}',
                  ),
                ),
    );
  }
}
EOF

cat > lib/screens/about_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _socialButton({
    required IconData icon,
    required Color color,
    required String name,
    required String url,
  }) {
    return InkWell(
      onTap: () => _launch(url),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 6),
            Text(
              name,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: kRed.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/header.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.newspaper, size: 60, color: kRed),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'فجر السودان',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kRed),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Fajr Sudan News',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: 30),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: kRed),
                      const SizedBox(width: 8),
                      const Text('عن التطبيق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'يقدّم هذا التطبيق الرسمي لموقع فجر السودان خدمة إخبارية موثوقة وشاملة، تغطي آخر المستجدات السياسية والاقتصادية والاجتماعية في السودان والعالم. يتيح للمستخدمين متابعة الأخبار لحظة بلحظة، مع واجهة سهلة وسريعة، والوصول إلى المحتوى من مصادر دقيقة وموثوقة.',
                    style: TextStyle(fontSize: 15, height: 1.8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.share, color: kRed),
                      const SizedBox(width: 8),
                      const Text('تابعنا على', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      _socialButton(
                        icon: Icons.chat,
                        color: const Color(0xFF25D366),
                        name: 'واتساب',
                        url: 'https://wa.me/249000000000',
                      ),
                      _socialButton(
                        icon: Icons.facebook,
                        color: const Color(0xFF1877F2),
                        name: 'فيسبوك',
                        url: 'https://facebook.com/fajrsudannews',
                      ),
                      _socialButton(
                        icon: Icons.close,
                        color: const Color(0xFF000000),
                        name: 'إكس (X)',
                        url: 'https://twitter.com/fajrsudannews',
                      ),
                      _socialButton(
                        icon: Icons.music_note,
                        color: const Color(0xFF000000),
                        name: 'تيك توك',
                        url: 'https://tiktok.com/@fajrsudannews',
                      ),
                      _socialButton(
                        icon: Icons.camera_alt,
                        color: const Color(0xFFE1306C),
                        name: 'إنستغرام',
                        url: 'https://instagram.com/fajrsudannews',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'الإصدار 1.0.0',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 20),
        ],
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
        indicatorColor: kRed.withValues(alpha: 0.15),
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

class _MainNewsTab extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const _MainNewsTab({required this.darkMode, required this.onToggleTheme});
  @override
  State<_MainNewsTab> createState() => _MainNewsTabState();
}

class _MainNewsTabState extends State<_MainNewsTab> with SingleTickerProviderStateMixin {
  late final TabController _tc = TabController(length: kTabs.length, vsync: this);

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: FlexibleSpaceBar(
          background: Image.asset(
            'assets/images/header.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: kRed),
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
            icon: Icon(widget.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          const WeatherBar(),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tc,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: kRed,
              unselectedLabelColor: Colors.grey,
              indicatorColor: kRed,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              tabs: kTabs.map((t) => Tab(text: t)).toList(),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tc,
              children: kTabs.map((t) => PostList(tab: t)).toList(),
            ),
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
              leading: const Icon(Icons.folder, color: kRed),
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
