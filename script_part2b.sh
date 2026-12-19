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
        for (int j = 0; j < 3 && i < _items.length; j++, i++) {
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
        if (i < _items.length) {
          final bigPost = _items[i];
          listWidgets.add(
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: FeaturedCard(
                post: bigPost,
                heroTag: 'big_${widget.tab}_${bigPost.id}',
              ),
            ),
          );
          i++;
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

cat > lib/screens/post_details_screen.dart << 'EOF'
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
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

  Future<void> _shareTo(String platform) async {
    final url = widget.post.link ?? 'https://www.fajrsudannews.com/?p=${widget.post.id}';
    final title = widget.post.title;
    final encodedUrl = Uri.encodeComponent(url);
    final encodedTitle = Uri.encodeComponent(title);

    String shareUrl = '';
    switch (platform) {
      case 'whatsapp':
        shareUrl = 'https://wa.me/?text=$encodedTitle%20$encodedUrl';
        break;
      case 'facebook':
        shareUrl = 'https://www.facebook.com/sharer/sharer.php?u=$encodedUrl';
        break;
      case 'twitter':
        shareUrl = 'https://twitter.com/intent/tweet?text=$encodedTitle&url=$encodedUrl';
        break;
      case 'instagram':
        await Share.share('$title\n$url');
        return;
      case 'telegram':
        shareUrl = 'https://t.me/share/url?url=$encodedUrl&text=$encodedTitle';
        break;
      default:
        Share.share('$title\n$url');
        return;
    }
    final uri = Uri.parse(shareUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _shareButton({
    required IconData icon,
    required Color color,
    required String name,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Text(name, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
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
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      const Text('شارك المقال', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _shareButton(
                        icon: Icons.chat,
                        color: const Color(0xFF25D366),
                        name: 'واتساب',
                        onTap: () => _shareTo('whatsapp'),
                      ),
                      const SizedBox(height: 8),
                      _shareButton(
                        icon: Icons.facebook,
                        color: const Color(0xFF1877F2),
                        name: 'فيسبوك',
                        onTap: () => _shareTo('facebook'),
                      ),
                      const SizedBox(height: 8),
                      _shareButton(
                        icon: Icons.close,
                        color: const Color(0xFF1DA1F2),
                        name: 'تويتر (X)',
                        onTap: () => _shareTo('twitter'),
                      ),
                      const SizedBox(height: 8),
                      _shareButton(
                        icon: Icons.camera_alt,
                        color: const Color(0xFFE1306C),
                        name: 'إنستغرام',
                        onTap: () => _shareTo('instagram'),
                      ),
                      const SizedBox(height: 8),
                      _shareButton(
                        icon: Icons.send,
                        color: const Color(0xFF0088CC),
                        name: 'تليجرام',
                        onTap: () => _shareTo('telegram'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, end: 0),
        ],
      ),
    );
  }
}
EOF
