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
