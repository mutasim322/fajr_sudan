#!/bin/bash
set -e

mkdir -p lib/core lib/data/models lib/data/api lib/data/cache

cat > lib/core/constants.dart << 'EOF'
import 'package:flutter/material.dart';

const Color kRed = Color(0xFFB71C1C);
const Color kBlue = Color(0xFF1565C0);
const Color kBlueDark = Color(0xFF0D47A1);
const Color kBackground = Color(0xFFF5F5F5);
const Color kBackgroundDark = Color(0xFF121212);
const Color kCardDark = Color(0xFF1E1E1E);

const String kHome = 'الرئيسية';
const String kCommunity = 'قضايا المجتمع';

const List<String> kTabs = [
  kHome,
  'محلية',
  'اقتصاد',
  'تحقيقات',
  'رياضة',
  'صحة',
  'عالمية',
  'منوعات',
  'اعمدة الرأي',
  kCommunity,
];

const String kBaseUrl = 'www.fajrsudannews.com';
const String kApiBase = '/wp-json/wp/v2';

class City {
  final String name;
  final double lat;
  final double lon;
  const City(this.name, this.lat, this.lon);
}

const List<City> kCities = [
  City('الخرطوم', 15.5007, 32.5599),
  City('أمدرمان', 15.6445, 32.4777),
  City('بورتسودان', 19.6158, 37.2164),
  City('كسلا', 15.4507, 36.4040),
  City('القضارف', 14.0348, 35.3834),
  City('ود مدني', 14.4012, 33.5199),
  City('سنار', 13.5489, 33.6000),
  City('سنجة', 13.1500, 33.9333),
  City('الدمازين', 11.7891, 34.3592),
  City('كوستي', 13.1629, 32.6634),
  City('ربك', 13.1833, 32.7333),
  City('الدويم', 13.9833, 32.3167),
  City('الأبيض', 13.1833, 30.2167),
  City('كادقلي', 11.0167, 29.7167),
  City('الفاشر', 13.6279, 25.3494),
  City('نيالا', 12.0500, 24.8807),
  City('الضعين', 11.4617, 26.1267),
  City('الجنينة', 13.4500, 22.4500),
  City('شندي', 16.6833, 33.4333),
  City('عطبرة', 17.7000, 33.9833),
  City('دنقلا', 19.1653, 30.4796),
  City('حلفا', 21.8000, 31.3500),
];
EOF

cat > lib/core/utils.dart << 'EOF'
String decode(String s) {
  var t = s.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.parse(m[1]!)),
  );
  t = t.replaceAllMapped(
    RegExp(r'&#x([0-9a-fA-F]+);'),
    (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
  );
  return t
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&hellip;', '…')
      .replaceAll('&ldquo;', '"')
      .replaceAll('&rdquo;', '"')
      .replaceAll('&lsquo;', "'")
      .replaceAll('&rsquo;', "'")
      .replaceAll('&ndash;', '–')
      .replaceAll('&mdash;', '—');
}

String strip(String s) {
  final noTags = s.replaceAll(RegExp(r'<[^>]*>'), ' ');
  return decode(noTags).replaceAll(RegExp(r'\s+'), ' ').trim();
}

String norm(String s) {
  return s
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String fmtDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
}

String weatherIcon(int? c) {
  if (c == null) return '🌡️';
  if (c == 0) return '☀️';
  if (c <= 2) return '⛅';
  if (c == 3) return '☁️';
  if (c == 45 || c == 48) return '🌫️';
  if (c >= 51 && c <= 67) return '🌧️';
  if (c >= 71 && c <= 77) return '❄️';
  if (c >= 80 && c <= 82) return '🌦️';
  if (c >= 95) return '⛈️';
  return '🌡️';
}
EOF

cat > lib/core/theme.dart << 'EOF'
import 'package:flutter/material.dart';
import 'constants.dart';

class AppTheme {
  static ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorSchemeSeed: kBlue,
    scaffoldBackgroundColor: kBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBlue,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  static ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorSchemeSeed: kBlue,
    scaffoldBackgroundColor: kBackgroundDark,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBlueDark,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: kCardDark,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
EOF

cat > lib/data/models/post.dart << 'EOF'
import '../../core/utils.dart';

class Post {
  final int id;
  final String title;
  final String excerpt;
  final String content;
  final String date;
  final String? image;
  final String? link;

  Post({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.content,
    required this.date,
    this.image,
    this.link,
  });

  factory Post.fromJson(Map<String, dynamic> j) {
    String? img;
    final emb = j['_embedded'];
    if (emb is Map) {
      final fm = emb['wp:featuredmedia'];
      if (fm is List && fm.isNotEmpty && fm[0] is Map) {
        img = (fm[0] as Map)['source_url'] as String?;
      }
    }
    final content = (j['content']?['rendered'] ?? '') as String;
    if (img == null) {
      final m = RegExp(r'<img[^>]+src="([^"]+)"').firstMatch(content);
      img = m?.group(1);
    }
    return Post(
      id: int.tryParse('${j['id']}') ?? 0,
      title: decode((j['title']?['rendered'] ?? '') as String),
      excerpt: strip((j['excerpt']?['rendered'] ?? '') as String),
      content: content,
      date: (j['date'] ?? '') as String,
      image: img,
      link: j['link'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'excerpt': excerpt,
        'content': content,
        'date': date,
        'image': image,
        'link': link,
      };

  factory Post.fromMap(Map<dynamic, dynamic> m) => Post(
        id: m['id'] ?? 0,
        title: m['title'] ?? '',
        excerpt: m['excerpt'] ?? '',
        content: m['content'] ?? '',
        date: m['date'] ?? '',
        image: m['image'],
        link: m['link'],
      );
}
EOF

cat > lib/data/api/api_client.dart << 'EOF'
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import '../../core/utils.dart';
import '../models/post.dart';

class ApiClient {
  static Map<String, int>? _categoriesCache;

  static Future<Map<String, int>> getCategories() async {
    if (_categoriesCache != null) return _categoriesCache!;
    final uri = Uri.https(kBaseUrl, '$kApiBase/categories', {'per_page': '100', '_fields': 'id,name'});
    final r = await http.get(uri).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw Exception('فشل جلب الأقسام (${r.statusCode})');
    final list = jsonDecode(r.body) as List;
    final map = <String, int>{};
    for (final c in list) {
      map[norm(decode(c['name'] as String))] = c['id'] as int;
    }
    _categoriesCache = map;
    return map;
  }

  static Future<List<Post>> getPosts({required String tab, required int page, String? search}) async {
    final q = <String, String>{'per_page': '10', 'page': '$page', '_embed': 'wp:featuredmedia'};
    if (search != null && search.isNotEmpty) {
      q['search'] = search;
    } else {
      final cats = await getCategories();
      final communityId = cats[norm(kCommunity)];
      if (tab == kCommunity) {
        if (communityId == null) return [];
        q['categories'] = '$communityId';
      } else {
        if (tab != kHome) {
          final id = cats[norm(tab)];
          if (id == null) return [];
          q['categories'] = '$id';
        }
        if (communityId != null) q['categories_exclude'] = '$communityId';
      }
    }
    final uri = Uri.https(kBaseUrl, '$kApiBase/posts', q);
    final r = await http.get(uri).timeout(const Duration(seconds: 25));
    if (r.statusCode == 400) return [];
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final list = jsonDecode(r.body) as List;
    return list.map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Map<String, dynamic>>> getWeather() async {
    final lats = kCities.map((c) => c.lat).join(',');
    final lons = kCities.map((c) => c.lon).join(',');
    final uri = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lats&longitude=$lons&current=temperature_2m,weather_code&timezone=auto');
    final r = await http.get(uri).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw Exception('weather ${r.statusCode}');
    final j = jsonDecode(r.body);
    final list = j is List ? j : [j];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
EOF

cat > lib/data/cache/cache_manager.dart << 'EOF'
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/post.dart';

class CacheManager {
  static const String _bookmarksKey = 'bookmarks';
  static const String _cacheKey = 'posts_cache_';
  static const String _darkModeKey = 'dark_mode';

  static Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  static Future<void> setDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
  }

  static Future<List<Post>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_bookmarksKey) ?? [];
    return data.map((s) {
      try {
        return Post.fromMap(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Post>().toList();
  }

  static Future<void> addBookmark(Post post) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_bookmarksKey) ?? [];
    final exists = data.any((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == post.id;
      } catch (_) {
        return false;
      }
    });
    if (!exists) {
      data.add(jsonEncode(post.toMap()));
      await prefs.setStringList(_bookmarksKey, data);
    }
  }

  static Future<void> removeBookmark(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_bookmarksKey) ?? [];
    data.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(_bookmarksKey, data);
  }

  static Future<bool> isBookmarked(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_bookmarksKey) ?? [];
    return data.any((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
  }

  static Future<void> savePostsCache(String tab, List<Post> posts) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_cacheKey$tab';
    final data = posts.take(20).map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList(key, data);
  }

  static Future<List<Post>> getPostsCache(String tab) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_cacheKey$tab';
    final data = prefs.getStringList(key) ?? [];
    return data.map((s) {
      try {
        return Post.fromMap(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Post>().toList();
  }
}
EOF
