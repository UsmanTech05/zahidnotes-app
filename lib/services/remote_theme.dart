import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Remote design tokens — website par rang/text badle to app mein
/// khud badal jaye (app update ke baghair).
///
/// Order: 1) cache (pichli dafa ka), 2) https://www.zahidnotes.com/
/// app-config.json (agar website par rakha ho), 3) homepage HTML ke
/// CSS variables (--navy, --blue, --bg, quick-chip colours...),
/// 4) neeche wale defaults. Har step fail ho to agla, app kabhi
/// rukta nahi. Layout structure app mein hai — woh badalna ho to
/// app update lagega; rang, gradient, hero/notice/footer text aur
/// saara data (WP REST) automatic hai.
class RemoteTheme {
  RemoteTheme._();
  static final RemoteTheme instance = RemoteTheme._();

  /// Rebuild signal — tokens badlen to MaterialApp dobara banta hai.
  final ValueNotifier<int> revision = ValueNotifier(0);

  static const _cacheKey = 'remote_theme_tokens_v1';
  static const configUrl = 'https://www.zahidnotes.com/app-config.json';
  static const homepageUrl = 'https://www.zahidnotes.com/';

  final Map<String, String> _tokens = {...defaults};

  static const Map<String, String> defaults = {
    'navy': '#0d2f66',
    'blue': '#2563eb',
    'ink': '#17233b',
    'muted': '#5b6b82',
    'line': '#e2e8f2',
    'bg': '#f6f8fc',
    'amberBg': '#fffbeb',
    'amberLine': '#d97706',
    'gold': '#e5b45a',
    'heroTitle': 'ZahidNotes — Punjab Board Notes, Tests & MCQs',
    'heroSubtitle':
        '9th, 10th, 1st Year aur 2nd Year ke liye Notes, Pairing Scheme, '
            'Guess Papers, Test Papers, MCQs aur Online Tests — sab aik jagah.',
    'noticeTitle': 'Notice Board',
    'noticeText':
        'Smart Syllabus (ALP) 2027 — har class ka syllabus PDF yahan hai.',
    'footer':
        '© copyright 2026 zahidnotes.com | Developed by Muhammad Usman',
    // Section chips (homepage quick-chip order)
    'chip.notes': '#2563eb',
    'chip.guessPapers': '#7c3aed',
    'chip.pairingScheme': '#0d9488',
    'chip.testPapers': '#d97706',
    'chip.onlineTests': '#16a34a',
    'chip.mcqs': '#db2777',
    'chip.textBooks': '#334155',
    'chip.syllabus': '#ea580c',
    // Class gradients (start,end)
    'class.ninth': '#0891b2,#22d3ee',
    'class.tenth': '#7c3aed,#a855f7',
    'class.firstYear': '#dc2626,#f87171',
    'class.secondYear': '#16a34a,#4ade80',
    // Luxury card themes: gradientStart,gradientEnd,accent,buttonBg,buttonFg
    'card.notes': '#111111,#2b2110,#e5b45a,#e5b45a,#111111',
    'card.guessPapers': '#2a0a4a,#4c1d95,#e5b45a,#e5b45a,#2a0a4a',
    'card.pairingScheme': '#022c22,#065f46,#e5b45a,#e5b45a,#022c22',
    'card.testPapers': '#2b060d,#7f1d2d,#e5b45a,#e5b45a,#2b060d',
    'card.onlineTests': '#0a1628,#1e3a5f,#c0c8d4,#c0c8d4,#0a1628',
    'card.mcqs': '#fff8e7,#f5e6c4,#b8860b,#b8860b,#ffffff',
    'card.textBooks': '#0d2f66,#2563eb,#ffffff,#ffffff,#0d2f66',
    'card.syllabus': '#92400e,#d97706,#ffffff,#ffffff,#92400e',
  };

  String text(String key) => _tokens[key] ?? defaults[key] ?? '';

  Color color(String key) =>
      parseHex(_tokens[key]) ?? parseHex(defaults[key]) ?? Colors.black;

  List<Color> colorList(String key) {
    final raw = _tokens[key] ?? defaults[key] ?? '';
    return raw
        .split(',')
        .map(parseHex)
        .whereType<Color>()
        .toList();
  }

  static Color? parseHex(String? raw) {
    if (raw == null) return null;
    var hex = raw.trim().replaceFirst('#', '');
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length != 6) return null;
    final value = int.tryParse(hex, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  /// Homepage CSS variables nikaalo: --navy:#0d2f66; waghera.
  static Map<String, String> parseCssVariables(String html) {
    final out = <String, String>{};
    final re = RegExp(r'--([a-z][a-z0-9-]*)\s*:\s*(#[0-9a-fA-F]{3,6})');
    for (final m in re.allMatches(html)) {
      out.putIfAbsent(m.group(1)!, () => m.group(2)!);
    }
    return out;
  }

  /// .quick-chip:nth-child(n){--chip:#...} — order website wala:
  /// Notes, Guess, Pairing, Test, Online, MCQs.
  static Map<String, String> parseChipColors(String html) {
    const order = [
      'chip.notes',
      'chip.guessPapers',
      'chip.pairingScheme',
      'chip.testPapers',
      'chip.onlineTests',
      'chip.mcqs',
    ];
    final out = <String, String>{};
    final re = RegExp(
      r'quick-chip:nth-child\((\d)\)\s*\{\s*--chip\s*:\s*(#[0-9a-fA-F]{3,6})',
    );
    for (final m in re.allMatches(html)) {
      final i = int.parse(m.group(1)!) - 1;
      if (i >= 0 && i < order.length) out[order[i]] = m.group(2)!;
    }
    return out;
  }

  void _apply(Map<String, String> tokens) {
    var changed = false;
    tokens.forEach((key, value) {
      if (defaults.containsKey(key) && _tokens[key] != value) {
        _tokens[key] = value;
        changed = true;
      }
    });
    if (changed) revision.value++;
  }

  /// app-config.json ka format README mein hai. Flat ya nested
  /// ({"colors":{...},"text":{...}}) dono chalte hain.
  static Map<String, String> flattenConfig(Object? json) {
    final out = <String, String>{};
    void walk(String prefix, Object? value) {
      if (value is Map) {
        value.forEach((k, v) => walk(prefix.isEmpty ? '$k' : '$prefix.$k', v));
      } else if (value is String) {
        out[prefix] = value;
      } else if (value is List) {
        out[prefix] = value.join(',');
      }
    }

    walk('', json);
    // Nested groups ko flat keys par lao: colors.navy -> navy,
    // text.footer -> footer, chips.notes -> chip.notes.
    final mapped = <String, String>{};
    out.forEach((key, value) {
      var k = key;
      if (k.startsWith('colors.')) k = k.substring(7);
      if (k.startsWith('text.')) k = k.substring(5);
      if (k.startsWith('chips.')) k = 'chip.${k.substring(6)}';
      if (k.startsWith('classes.')) k = 'class.${k.substring(8)}';
      if (k.startsWith('cards.')) k = 'card.${k.substring(6)}';
      mapped[k] = value;
    });
    return mapped;
  }

  /// Startup par: cache foran, phir network background mein.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached != null) {
        _apply(flattenConfig(jsonDecode(cached)));
      }
    } catch (_) {
      // Cache kharab ho to defaults hi sahi.
    }
    // Network wala hissa await nahi — app pehle khul jaye.
    _refresh();
  }

  Future<void> _refresh() async {
    Map<String, String>? tokens;
    try {
      final res = await http
          .get(Uri.parse(configUrl))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        tokens = flattenConfig(jsonDecode(res.body));
      }
    } catch (_) {
      tokens = null;
    }
    if (tokens == null || tokens.isEmpty) {
      try {
        final res = await http
            .get(Uri.parse(homepageUrl))
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final vars = parseCssVariables(res.body);
          tokens = {
            if (vars['navy'] != null) 'navy': vars['navy']!,
            if (vars['blue'] != null) 'blue': vars['blue']!,
            if (vars['ink'] != null) 'ink': vars['ink']!,
            if (vars['muted'] != null) 'muted': vars['muted']!,
            if (vars['line'] != null) 'line': vars['line']!,
            if (vars['bg'] != null) 'bg': vars['bg']!,
            if (vars['amber-bg'] != null) 'amberBg': vars['amber-bg']!,
            if (vars['amber-line'] != null) 'amberLine': vars['amber-line']!,
            ...parseChipColors(res.body),
          };
        }
      } catch (_) {
        tokens = null;
      }
    }
    if (tokens == null || tokens.isEmpty) return;
    _apply(tokens);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(tokens));
    } catch (_) {}
  }
}
