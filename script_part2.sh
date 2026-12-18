#!/bin/bash
set -e

mkdir -p lib/widgets lib/screens

cat > lib/widgets/weather_bar.dart << 'EOF'
import 'dart:math' show min;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/constants.dart';
import '../core/utils.dart';
import '../data/api/api_client.dart';

class WeatherBar extends StatefulWidget {
  const WeatherBar({super.key});
  @override
  State<WeatherBar> createState() => _WeatherBarState();
}

class _WeatherBarState extends State<WeatherBar> {
  List<Map<String, dynamic>>? _data;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ApiClient.getWeather();
      if (!mounted) return;
      setState(() => _data = list);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Container(
      height: 76,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)]),
      ),
      child: _data == null
          ? Center(
              child: _failed
                  ? InkWell(
                      onTap: () {
                        setState(() => _failed = false);
                        _load();
                      },
                      child: const Text('تعذّر تحميل الطقس - اضغط للمحاولة', style: white),
                    )
                  : const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
            )
          : ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: min(_data!.length, kCities.length),
              itemBuilder: (c, i) {
                final cur = _data![i]['current'];
                final t = cur is Map ? (cur['temperature_2m'] as num?)?.round() : null;
                final code = cur is Map ? (cur['weather_code'] as num?)?.toInt() : null;
                return Container(
                  width: 88,
                  margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(kCities[i].name, style: white.copyWith(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('${weatherIcon(code)} ${t ?? '--'}°', style: white.copyWith(fontSize: 16)),
                    ],
                  ),
                ).animate().fadeIn(delay: (i * 50).ms, duration: 400.ms).slideX(begin: 0.3, end: 0);
              },
            ),
    );
  }
}
EOF

cat > lib/widgets/post_card.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/utils.dart';
import '../data/models/post.dart';
import '../screens/post_details_screen.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final String heroTag;
  final int index;

  const PostCard({super.key, required this.post, required this.heroTag, required this.index});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (_, __, ___) => PostDetailsScreen(post: post, heroTag: heroTag),
            transitionsBuilder: (_, a, __, child) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
                    .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
                child: child,
              ),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.image != null)
              Hero(
                tag: heroTag,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CachedNetworkImage(
                    imageUrl: post.image!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: Colors.grey.shade300),
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.image_not_supported),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.5)),
                  if (post.excerpt.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      post.excerpt,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: Colors.grey, height: 1.6),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(fmtDate(post.date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: ((index % 10) * 60).ms, duration: 450.ms).slideY(begin: 0.08, end: 0);
  }
}
EOF

cat > lib/widgets/post_list.dart << 'EOF'
import 'package:flutter/material.dart';
import '../data/api/api_client.dart';
import '../data/cache/cache_manager.dart';
import '../data/models/post.dart';
import 'post_card.dart';

class PostList extends StatefulWidget {
  final String tab;
  const PostList({super.key, required this.tab});
  @override
  State<PostList> createState() => _PostListState();
}

class _PostListState extends State<PostList> with AutomaticKeepAliveClientMixin {
  final List<Post> _items = [];
  final ScrollController _sc = ScrollController();
  int _page = 1;
  bool _loading = false;
  bool _done = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.hasClients && _sc.position.pixels > _sc.position.maxScrollExtent - 600) {
        _load();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || _done) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final got = await ApiClient.getPosts(tab: widget.tab, page: _page);
      if (!mounted) return;
      setState(() {
        _items.addAll(got);
        _page++;
        if (got.length < 10) _done = true;
        _loading = false;
      });
      if (_page == 2) CacheManager.savePostsCache(widget.tab, _items);
    } catch (e) {
      if (_items.isEmpty) {
        final cached = await CacheManager.getPostsCache(widget.tab);
        if (cached.isNotEmpty && mounted) {
          setState(() {
            _items.addAll(cached);
            _loading = false;
            _done = true;
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _error = 'تعذّر تحميل الأخبار، تحقق من الاتصال';
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _page = 1;
      _done = false;
      _error = null;
      _loading = false;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_error!),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }
    if (_items.isEmpty && _done) {
      return const Center(child: Text('لا توجد مواضيع في هذا القسم'));
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _sc,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _items.length + 1,
        itemBuilder: (c, i) {
          if (i == _items.length) {
            if (_loading) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (_error != null) {
              return Center(
                child: TextButton(onPressed: _load, child: const Text('تعذّر التحميل - أعد المحاولة')),
              );
            }
            return const SizedBox(height: 20);
          }
          return PostCard(
            key: ValueKey('${widget.tab}_${_items[i].id}'),
            post: _items[i],
            heroTag: 'img_${widget.tab}_${_items[i].id}',
            index: i,
          );
        },
      ),
    );
  }
}
EOF

cat > lib/screens/post_details_screen.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';
import '../core/utils.dart';
import '../data/cache/cache_manager.dart';
import '../data/models/post.dart';

class PostDetailsScreen extends StatefulWidget {
  final Post post;
  final String heroTag;
  const PostDetailsScreen({super.key, required this.post, required this.heroTag});
  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  bool _bookmarked = false;

  @override
  void initState() {
    super.initState();
    CacheManager.isBookmarked(widget.post.id).then((v) {
      if (mounted) setState(() => _bookmarked = v);
    });
  }

  Future<void> _toggleBookmark() async {
    if (_bookmarked) {
      await CacheManager.removeBookmark(widget.post.id);
    } else {
      await CacheManager.addBookmark(widget.post);
    }
    if (mounted) setState(() => _bookmarked = !_bookmarked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('فجر السودان'),
        actions: [
          IconButton(
            icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleBookmark,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              final url = widget.post.link ?? 'https://www.fajrsudannews.com/?p=${widget.post.id}';
              Share.share('${widget.post.title}\n$url');
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          if (widget.post.image != null)
            Hero(
              tag: widget.heroTag,
              child: CachedNetworkImage(
                imageUrl: widget.post.image!,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(height: 220, color: Colors.grey.shade300),
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.post.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.5)),
                const SizedBox(height: 8),
                Text(fmtDate(widget.post.date), style: const TextStyle(color: Colors.grey)),
                const Divider(height: 28),
                HtmlWidget(widget.post.content, textStyle: const TextStyle(fontSize: 17, height: 1.9)),
              ],
            ),
          ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, end: 0),
        ],
      ),
    );
  }
}
EOF

cat > lib/screens/search_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../data/api/api_client.dart';
import '../data/models/post.dart';
import '../widgets/post_card.dart';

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
                  itemBuilder: (c, i) => PostCard(
                    post: _results[i],
                    heroTag: 'search_${_results[i].id}',
                    index: i,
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
import '../widgets/post_card.dart';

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
                  itemBuilder: (c, i) => PostCard(
                    post: _bookmarks![i],
                    heroTag: 'bm_${_bookmarks![i].id}',
                    index: i,
                  ),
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
import 'bookmarks_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const HomeScreen({super.key, required this.darkMode, required this.onToggleTheme});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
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
        title: const Text('فجر السودان', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.bookmark),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookmarksScreen())),
          ),
          IconButton(
            icon: Icon(widget.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          const WeatherBar(),
          Material(
            color: Theme.of(context).cardColor,
            elevation: 1,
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
