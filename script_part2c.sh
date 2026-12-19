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
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _invisibleTap(double width, double height, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        color: Colors.transparent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = w * (1600 / 900);
          return SingleChildScrollView(
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: [
                  Image.asset(
                    'assets/images/about_design.png',
                    width: w,
                    height: h,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(Icons.newspaper, size: 80, color: Colors.blue.shade700),
                    ),
                  ),
                  Positioned(
                    left: w * 0.78,
                    bottom: h * 0.22,
                    child: _invisibleTap(w * 0.14, h * 0.09, () => _launch('https://wa.me/249000000000')),
                  ),
                  Positioned(
                    left: w * 0.60,
                    bottom: h * 0.22,
                    child: _invisibleTap(w * 0.14, h * 0.09, () => _launch('https://facebook.com/fajrsudannews')),
                  ),
                  Positioned(
                    left: w * 0.42,
                    bottom: h * 0.22,
                    child: _invisibleTap(w * 0.14, h * 0.09, () => _launch('https://twitter.com/fajrsudannews')),
                  ),
                  Positioned(
                    left: w * 0.24,
                    bottom: h * 0.22,
                    child: _invisibleTap(w * 0.14, h * 0.09, () => _launch('https://tiktok.com/@fajrsudannews')),
                  ),
                  Positioned(
                    left: w * 0.06,
                    bottom: h * 0.22,
                    child: _invisibleTap(w * 0.14, h * 0.09, () => _launch('https://instagram.com/fajrsudannews')),
                  ),
                  Positioned(
                    left: w * 0.82,
                    bottom: h * 0.13,
                    child: _invisibleTap(w * 0.14, h * 0.06, () => _launch('https://youtube.com/@fajrsudannews')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
EOF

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
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : CircularProgressIndicator(color: kBlue),
      ),
    );
  }
}
EOF
