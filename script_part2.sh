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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E3A5F) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final cardColor = isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFF0F4F8);

    return Container(
      height: 76,
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _data == null
          ? Center(
              child: _failed
                  ? InkWell(
                      onTap: () {
                        setState(() => _failed = false);
                        _load();
                      },
                      child: Text('تعذّر تحميل الطقس - اضغط للمحاولة', style: TextStyle(color: textColor)),
                    )
                  : SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: kRed),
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
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(kCities[i].name, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('${weatherIcon(code)} ${t ?? '--'}°', style: TextStyle(color: textColor, fontSize: 16)),
                    ],
                  ),
                ).animate().fadeIn(delay: (i * 50).ms, duration: 400.ms).slideX(begin: 0.3, end: 0);
              },
            ),
    );
  }
}
EOF

cat > lib/widgets/featured_card.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/utils.dart';
import '../data/models/post.dart';
import '../screens/post_details_screen.dart';

class FeaturedCard extends StatelessWidget {
  final Post post;
  final String heroTag;

  const FeaturedCard({super.key, required this.post, required this.heroTag});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: post.image != null
                  ? Hero(
                      tag: heroTag,
                      child: CachedNetworkImage(
                        imageUrl: post.image!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: Colors.grey.shade300),
                        errorWidget: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.image_not_supported),
                        ),
                      ),
                    )
                  : Container(color: Colors.grey.shade300),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                    stops: const [0.4, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              right: 14,
              left: 14,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          fmtDate(post.date),
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.access_time, color: Colors.white70, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
EOF

cat > lib/widgets/side_post_item.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/utils.dart';
import '../data/models/post.dart';
import '../screens/post_details_screen.dart';

class SidePostItem extends StatelessWidget {
  final Post post;
  final String heroTag;

  const SidePostItem({super.key, required this.post, required this.heroTag});

  @override
  Widget build(BuildContext context) {
    return InkWell(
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.image != null) ...[
                Hero(
                  tag: heroTag,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: post.image!,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey.shade300),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.image_not_supported, size: 20),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                    if (post.excerpt.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        post.excerpt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          fmtDate(post.date),
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.access_time, size: 13, color: Colors.grey),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
EOF

cat > lib/widgets/post_list.dart << 'EOF'
import 'package:flutter/material.dart';
import '../data/api/api_client.dart';
import '../data/cache/cache_manager.dart';
import '../data/models/post.dart';
import 'featured_card.dart';
import 'side_post_item.dart';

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

          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FeaturedCard(
                post: _items[0],
                heroTag: 'feat_${widget.tab}_${_items[0].id}',
              ),
            );
          }

          final post = _items[i];
          return Column(
            children: [
              SidePostItem(
                key: ValueKey('${widget.tab}_${post.id}'),
                post: post,
                heroTag: 'side_${widget.tab}_${post.id}',
              ),
              const Divider(height: 1, thickness: 0.5),
            ],
          );
        },
      ),
    );
  }
}
EOF
