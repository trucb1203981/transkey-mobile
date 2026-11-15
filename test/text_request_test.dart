import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/features/translate/services/text_request.dart';

void main() {
  const prefs = TextRequestPrefs(
    sourceLang: 'ja',
    toneOverride: 'casual',
    replyToneOverride: 'polite',
    replyLang: 'en',
    replySourceLang: 'vi',
    romanization: true,
    replySuggestions: true,
  );

  TextRequest build(String mode,
          {String target = 'vi',
          TextRequestPrefs p = prefs,
          String? context,
          bool ownDraft = false}) =>
      buildTextRequest(
        text: 'Xin chao',
        mode: mode,
        targetLang: target,
        prefs: p,
        replyToOriginal: context,
        ownDraft: ownDraft,
      );

  group('reply (item 5)', () {
    test('uses the reply source, reply target and reply tone', () {
      final r = build('reply');
      expect(r.endpoint, '/translate');
      expect(r.body['isReply'], true);
      expect(r.body['sourceLang'], 'vi');
      expect(r.body['targetLang'], 'en');
      expect(r.body['toneOverride'], 'polite');
      expect(r.body.containsKey('suggestReplies'), isFalse);
      expect(r.body.containsKey('scamCheck'), isFalse);
    });

    test('reply target falls back to the general target when unset', () {
      final r = build('reply',
          p: const TextRequestPrefs(sourceLang: 'ja', replySourceLang: 'auto'));
      expect(r.body['targetLang'], 'vi');
      expect(r.body.containsKey('sourceLang'), isFalse,
          reason: 'reply source never falls back to the reading source');
    });

    test('carries replyToOriginal as context and keys on it', () {
      final a = build('reply', context: 'Hello?');
      final b = build('reply');
      expect(a.body['replyToOriginal'], 'Hello?');
      expect(a.cacheKey, isNot(b.cacheKey));
    });
  });

  group('cache key (item 8)', () {
    test('refine key ignores target, source, romanization, suggestions', () {
      final a = build('refine', target: 'vi');
      final b = build('refine',
          target: 'fr',
          p: const TextRequestPrefs(
              sourceLang: 'de',
              toneOverride: 'casual',
              romanization: false,
              replySuggestions: false));
      expect(a.cacheKey, b.cacheKey);
      expect(a.body, {'text': 'Xin chao', 'toneOverride': 'casual'});
    });

    test('refine key still splits on tone (it is sent)', () {
      final b = build('refine', p: const TextRequestPrefs(toneOverride: 'formal'));
      expect(build('refine').cacheKey, isNot(b.cacheKey));
    });

    test('reply key ignores the suggestions toggle and the reading source', () {
      final a = build('reply');
      final b = build('reply',
          p: const TextRequestPrefs(
              sourceLang: 'ko',
              toneOverride: 'casual',
              replyToneOverride: 'polite',
              replyLang: 'en',
              replySourceLang: 'vi',
              romanization: true,
              replySuggestions: false));
      expect(a.cacheKey, b.cacheKey);
    });

    test('translate key splits on the suggestions toggle (it is sent)', () {
      final b = build('translate',
          p: const TextRequestPrefs(
              sourceLang: 'ja',
              toneOverride: 'casual',
              romanization: true,
              replySuggestions: false));
      expect(build('translate').cacheKey, isNot(b.cacheKey));
    });

    test('modes never share a key', () {
      final keys = {
        for (final m in ['translate', 'reply', 'refine', 'summarize', 'explain'])
          build(m).cacheKey,
      };
      expect(keys.length, 5);
    });
  });

  group('own draft (item 6)', () {
    test('a received-message translate asks for scam check + suggestions', () {
      final r = build('translate');
      expect(r.body['scamCheck'], true);
      expect(r.body['suggestReplies'], true);
      expect(r.body['sourceLang'], 'ja');
    });

    test('an own draft omits both and uses the reply source language', () {
      final r = build('translate', ownDraft: true);
      expect(r.body.containsKey('scamCheck'), isFalse);
      expect(r.body.containsKey('suggestReplies'), isFalse);
      expect(r.body['sourceLang'], 'vi');
      expect(r.cacheKey, isNot(build('translate').cacheKey),
          reason: 'a draft result (no scam fields) must not be replayed '
              'for a received message');
    });

    test('ownDraft does not change reply or refine', () {
      expect(build('reply', ownDraft: true).body, build('reply').body);
      expect(build('refine', ownDraft: true).body, build('refine').body);
    });
  });

  group('summarize / explain (item 9c)', () {
    test('send the pinned source language', () {
      expect(build('summarize').body['sourceLang'], 'ja');
      expect(build('explain').body['sourceLang'], 'ja');
      expect(build('summarize').endpoint, '/summarize');
      expect(build('explain').endpoint, '/explain');
    });
  });

  test('fromPrefs reads the shared keys and honours a live source override',
      () async {
    SharedPreferences.setMockInitialValues({
      'tk_source_lang': 'ja',
      'tk_tone_override': 'casual',
      'tk_reply_tone_override': 'polite',
      'tk_reply_lang': 'en',
      'tk_reply_source_lang': 'vi',
      'tk_romanization': true,
      'tk_reply_suggestions': true,
    });
    final sp = await SharedPreferences.getInstance();
    final p = TextRequestPrefs.fromPrefs(sp);
    expect(build('reply', p: p).body, build('reply').body);
    expect(TextRequestPrefs.fromPrefs(sp, sourceLang: 'ko').sourceLang, 'ko');
  });
}
