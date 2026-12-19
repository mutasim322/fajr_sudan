#!/bin/bash
set -e

mkdir -p lib/widgets lib/screens

cat > lib/widgets/post_list.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../core/utils.dart';
import '../data/api/api_client.dart';
import '../data/cache/cache_manager.dart';
import '../data/models/post.dart';
import '../screens/post_details_screen.dart';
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
  int _carouselIndex = 0;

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
      _carouselIndex = 0;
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

    final List<Widget> listWidgets = [];
    int i = 0;
    while (i < _items.length) {
      if (i == 0) {
        final featured = _items.take(3).toList();
        listWidgets.add(
          Column(
            children: [
              CarouselSlider.builder(
                itemCount: featured.length,
                options: CarouselOptions(
                  height: 220,
                  autoPlay: true,
                  autoPlayInterval: const Duration(seconds: 5),
                  autoPlayAnimationDuration: const Duration(milliseconds: 800),
                  autoPlayCurve: Curves.easeInOut,
                  enlargeCenterPage: false,
                  viewportFraction: 1.0,
                  onPageChanged: (index, reason) {
                    setState(() => _carouselIndex = index);
                  },
                ),
                itemBuilder: (context, index, realIndex) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _CarouselCard(post: featured[index]),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: AnimatedSmoothIndicator(
                  activeIndex: _carouselIndex,
                  count: featured.length,
                  effect: ExpandingDotsEffect(
                    dotHeight: 8,
                    dotWidth: 8,
                    activeDotColor: Theme.of(context).primaryColor,
                    dotColor: Colors.grey.shade400,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
        i = featured.length;
      } else {
        final bigPost = _items[i];
        listWidgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FeaturedCard(
              post: bigPost,
              heroTag: 'big_${widget.tab}_${bigPost.id}',
            ),
          ),
        );
        i++;
        for (int j = 0; j < 2 && i < _items.length; j++, i++) {
          final p = _items[i];
          listWidgets.add(
            Column(
              children: [
                SidePostItem(
                  key: ValueKey('${widget.tab}_${p.id}'),
                  post: p,
                  heroTag: 'side_${widget.tab}_${p.id}',
                ),
                const Divider(height: 1, thickness: 0.5),
              ],
            ),
          );
        }
      }
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        controller: _sc,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          ...listWidgets,
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            Center(
              child: TextButton(
                onPressed: _load,
                child: const Text('تعذّر التحميل - أعد المحاولة'),
              ),
            ),
        ],
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  final Post post;
  const _CarouselCard({required this.post});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, __, ___) => PostDetailsScreen(
            post: post,
            heroTag: 'carousel_${post.id}',
          ),
          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (post.image != null)
              CachedNetworkImage(
                imageUrl: post.image!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Colors.grey.shade300),
                errorWidget: (_, __, ___) => Container(color: Colors.grey.shade300),
              )
            else
              Container(color: Colors.grey.shade300),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.8)],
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (post.excerpt.isNotEmpty)
                      Text(
                        post.excerpt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    const SizedBox(height: 4),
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
