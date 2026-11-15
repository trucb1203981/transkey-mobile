import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent, bounded exact-match cache for the text translate/refine/reply
/// path shared by the floating bubble AND the TransKey keyboard
/// (`_translateForBubble`) and the in-app home flow. Distinct from the
/// camera's in-memory [TranslationCache] (that one is OCR/scene-scoped and
/// cleared per session).
///
/// Why: re-translating the exact same message (same text + langs + mode + tone
/// + flags) should be instant and FREE - return the stored result instead of
/// paying for another LLM round-trip. Backed by one JSON blob in
/// SharedPreferences; Dart's Map preserves insertion order, giving cheap LRU
/// (re-insert on hit, drop the oldest keys past the cap).
///
/// Entries are account-scoped by lifecycle: [clearAll] runs on every identity
/// change (login, logout, forced logout), so a second account on the same
/// device never sees the first one's results (which can carry paid-only
/// fields). Each entry also carries its write time and expires after
/// [maxAge].
///
/// The decoded blob is memoised (shared by every instance) and reused while
/// the stored string is unchanged, so a lookup does not re-decode up to
/// [_maxEntries] entries each time.
class BubbleTranslateCache {
  BubbleTranslateCache({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const _prefsKey = 'tk_bubble_translate_cache_v1';
  static const _maxEntries = 300;
  static const _tsKey = '_ts';
  static const maxAge = Duration(days: 30);

  final DateTime Function() _now;

  // Memo of the last blob string seen and its decoded map. Shared across
  // instances because main.dart and the in-app provider each own one.
  static String? _memoRaw;
  static Map<String, dynamic>? _memoMap;

  /// Number of full JSON decodes performed (tests assert the memo works).
  @visibleForTesting
  static int decodeCount = 0;

  @visibleForTesting
  static void resetMemoForTest() {
    _memoRaw = null;
    _memoMap = null;
    decodeCount = 0;
  }

  /// Composite key from the normalized request. Text goes last so the
  /// fixed-arity prefix can't be confused with text containing the separator.
  static String keyFor({
    required String text,
    required String mode,
    required String targetLang,
    required String sourceLang,
    required String tone,
    required bool romanization,
    required bool suggestReplies,
    String? replyToOriginal,
  }) {
    final r = romanization ? '1' : '0';
    final s = suggestReplies ? '1' : '0';
    final reply = replyToOriginal ?? '';
    return '$mode\u0001$targetLang\u0001$sourceLang\u0001$tone\u0001$r\u0001$s'
        '\u0001$reply\u0001${text.trim()}';
  }

  /// Drop every cached entry (identity change). Never throws.
  static Future<void> clearAll() async {
    _memoRaw = null;
    _memoMap = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {
      // Best-effort, like every other cache operation.
    }
  }

  /// Decoded view of the stored blob, reusing the memo while the string is
  /// unchanged. Returns a fresh empty map when nothing (valid) is stored.
  Map<String, dynamic> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      _memoRaw = null;
      _memoMap = null;
      return <String, dynamic>{};
    }
    final memo = _memoMap;
    if (memo != null && raw == _memoRaw) return memo;
    Map<String, dynamic> map;
    try {
      decodeCount++;
      map = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      map = <String, dynamic>{};
    }
    _memoRaw = raw;
    _memoMap = map;
    return map;
  }

  Future<void> _store(SharedPreferences prefs, Map<String, dynamic> map) async {
    final raw = jsonEncode(map);
    _memoRaw = raw;
    _memoMap = map;
    await prefs.setString(_prefsKey, raw);
  }

  bool _isFresh(Object? entry) {
    if (entry is! Map) return false;
    final ts = entry[_tsKey];
    if (ts is! int) return false; // legacy entry without a write time
    final age = _now().millisecondsSinceEpoch - ts;
    return age >= 0 && age <= maxAge.inMilliseconds;
  }

  Future<Map<String, dynamic>?> get(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _load(prefs);
      final hit = map[key];
      if (hit is! Map<String, dynamic> || !_isFresh(hit)) return null;
      // LRU: move the hit to the most-recently-used end. Skip the rewrite
      // when it already is the newest entry (the common repeat case).
      if (map.keys.last != key) {
        map.remove(key);
        map[key] = hit;
        await _store(prefs, map);
      }
      return hit;
    } catch (_) {
      return null;
    }
  }

  Future<void> put(String key, Map<String, dynamic> value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _load(prefs);
      // Expired / legacy entries are never served, so drop them on write.
      map.removeWhere((_, v) => !_isFresh(v));
      // Re-insert at the end -> most-recently-used.
      map.remove(key);
      map[key] = {...value, _tsKey: _now().millisecondsSinceEpoch};
      // Evict the oldest entries (front of insertion order) past the cap.
      if (map.length > _maxEntries) {
        final keys = map.keys.toList();
        final overflow = map.length - _maxEntries;
        for (var i = 0; i < overflow; i++) {
          map.remove(keys[i]);
        }
      }
      await _store(prefs, map);
    } catch (_) {
      // Best-effort: a cache write failure must never break translation.
    }
  }
}
