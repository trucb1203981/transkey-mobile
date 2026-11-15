import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/features/translate/services/bubble_translate_cache.dart';

const _prefsKey = 'tk_bubble_translate_cache_v1';

void main() {
  late DateTime now;
  late BubbleTranslateCache cache;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BubbleTranslateCache.resetMemoForTest();
    now = DateTime(2026, 11, 15, 12);
    cache = BubbleTranslateCache(now: () => now);
  });

  Map<String, dynamic> value(String t) => {'translation': t};

  test('get() refreshes recency so a hit survives eviction (LRU)', () async {
    for (var i = 0; i < 300; i++) {
      await cache.put('k$i', value('v$i'));
    }
    // Touch the oldest entry, then push one more past the cap.
    expect(await cache.get('k0'), isNotNull);
    await cache.put('k300', value('v300'));
    expect(await cache.get('k0'), isNotNull,
        reason: 'a hit must move the entry to the most-recently-used end');
    expect(await cache.get('k1'), isNull,
        reason: 'the least-recently-used entry is the one evicted');
  });

  test('entries older than 30 days are not served', () async {
    await cache.put('old', value('stale'));
    now = now.add(const Duration(days: 30, minutes: 1));
    expect(await cache.get('old'), isNull);
  });

  test('entries younger than 30 days are served', () async {
    await cache.put('fresh', value('ok'));
    now = now.add(const Duration(days: 29));
    expect((await cache.get('fresh'))?['translation'], 'ok');
  });

  test('legacy entries without a timestamp are treated as expired', () async {
    SharedPreferences.setMockInitialValues({
      _prefsKey: jsonEncode({'legacy': value('from another account')}),
    });
    BubbleTranslateCache.resetMemoForTest();
    expect(await cache.get('legacy'), isNull);
  });

  test('clearAll() drops every entry (logout / account switch)', () async {
    await cache.put('a', value('paid-only result'));
    await BubbleTranslateCache.clearAll();
    expect(await cache.get('a'), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_prefsKey), isNull);
  });

  test('a lookup reuses the decoded blob while the stored string is unchanged',
      () async {
    await cache.put('a', value('1'));
    await cache.put('b', value('2'));
    final before = BubbleTranslateCache.decodeCount;
    for (var i = 0; i < 5; i++) {
      expect(await cache.get('a'), isNotNull);
      expect(await cache.get('b'), isNotNull);
    }
    expect(BubbleTranslateCache.decodeCount, before,
        reason: 'no re-decode while the blob is the one we wrote');
  });

  test('an externally replaced blob is decoded again', () async {
    await cache.put('a', value('1'));
    final prefs = await SharedPreferences.getInstance();
    final ts = DateTime(2026, 11, 15).millisecondsSinceEpoch;
    await prefs.setString(
        _prefsKey,
        jsonEncode({
          'z': {'translation': 'external', '_ts': ts},
        }));
    final before = BubbleTranslateCache.decodeCount;
    expect((await cache.get('z'))?['translation'], 'external');
    expect(await cache.get('a'), isNull);
    expect(BubbleTranslateCache.decodeCount, before + 1);
  });
}
