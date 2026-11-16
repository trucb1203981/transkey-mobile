import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/core/api/api_errors.dart';
import 'package:transkey_mobile/features/translate/services/bubble_translate_cache.dart';
import 'package:transkey_mobile/features/translate/services/surface_translator.dart';
import 'package:transkey_mobile/features/translate/services/text_request.dart';

DioException _http(int status, [Map<String, dynamic>? body]) {
  final options = RequestOptions(path: '/translate');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  late int calls;
  late Future<Object?> Function(String, Map<String, dynamic>) handler;
  late SurfaceTranslator translator;

  final req = buildTextRequest(
    text: 'Hello',
    mode: 'translate',
    targetLang: 'vi',
    prefs: const TextRequestPrefs(),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BubbleTranslateCache.resetMemoForTest();
    calls = 0;
    handler = (_, __) async => {'translation': 'Xin chao'};
    translator = SurfaceTranslator(
      cache: BubbleTranslateCache(),
      post: (endpoint, body) {
        calls++;
        return handler(endpoint, body);
      },
      timeout: const Duration(milliseconds: 60),
    );
  });

  group('timeout (item 3)', () {
    test('a late response is cached, not shown, and the retry is free',
        () async {
      final pending = Completer<Object?>();
      handler = (_, __) => pending.future;

      final first = await translator.run(req);
      expect(first.result, isNull);
      expect(first.errorCode, SurfaceErrorCode.timeout);

      pending.complete({'translation': 'Xin chao (late)'});
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final retry = await translator.run(req);
      expect(retry.result?.translation, 'Xin chao (late)');
      expect(retry.fromCache, isTrue);
      expect(calls, 1, reason: 'the retry must not pay for a second call');
    });

    test('a retry while the late call still runs joins it (no second call)',
        () async {
      final pending = Completer<Object?>();
      handler = (_, __) => pending.future;
      final first = await translator.run(req);
      expect(first.errorCode, SurfaceErrorCode.timeout);

      final retry = translator.run(req);
      pending.complete({'translation': 'joined'});
      final outcome = await retry;
      expect(outcome.result?.translation, 'joined');
      expect(outcome.shared, isTrue);
      expect(calls, 1);
    });

    test('a late failure after the timeout is swallowed', () async {
      final pending = Completer<Object?>();
      handler = (_, __) => pending.future;
      final first = await translator.run(req);
      expect(first.errorCode, SurfaceErrorCode.timeout);
      pending.completeError(_http(500));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      // A fresh attempt is allowed after the failed one.
      handler = (_, __) async => {'translation': 'ok'};
      expect((await translator.run(req)).result?.translation, 'ok');
      expect(calls, 2);
    });
  });

  test('identical concurrent requests share one HTTP call (item 3)', () async {
    final gate = Completer<Object?>();
    handler = (_, __) => gate.future;
    final a = translator.run(req);
    final b = translator.run(req);
    gate.complete({'translation': 'one call'});
    final results = await Future.wait([a, b]);
    expect(results.map((o) => o.result?.translation), ['one call', 'one call']);
    expect(calls, 1);
  });

  test('a fresh result is cached with its scam and suggestion fields',
      () async {
    handler = (_, __) async => {
          'translation': 'Xin chao',
          'detectedLang': 'en',
          'suggestions': [
            {'source': 'Hi', 'target': 'Chao'},
          ],
          'scamRisk': {'level': 'high', 'type': 'phishing', 'reason': 'link'},
        };
    final fresh = await translator.run(req);
    expect(fresh.fromCache, isFalse);
    expect(fresh.result?.scamLevel, 'high');
    final again = await translator.run(req);
    expect(again.fromCache, isTrue);
    expect(again.result?.detectedLang, 'en');
    expect(again.result?.suggestionSources, ['Hi']);
    expect(again.result?.suggestionTargets, ['Chao']);
    expect(again.result?.scamReason, 'link');
    expect(calls, 1);
  });

  group('stable error codes (item 4)', () {
    Future<SurfaceOutcome> failWith(Object error) {
      handler = (_, __) async => throw error;
      return translator.run(req);
    }

    test('quota', () async {
      final o = await failWith(_http(429, {'code': 'quota_exceeded'}));
      expect(o.errorCode, SurfaceErrorCode.quotaExceeded);
      expect(o.errorCode, 'quota_exceeded', reason: 'native already keys on it');
    });
    test('per-feature daily limit carries feature and number', () async {
      final o = await failWith(_http(429, {
        'code': 'quota_exceeded',
        'reason': 'feature_daily_limit',
        'feature': 'refine',
        'limit': 5,
      }));
      expect(o.errorCode, SurfaceErrorCode.quotaExceeded);
      expect(o.limitFeature, DailyLimitFeature.refine);
      expect(o.limitFeature?.wireName, 'refine');
      expect(o.limitCount, 5);
    });
    test('generic quota has no feature data', () async {
      final o = await failWith(_http(429, {'code': 'quota_exceeded'}));
      expect(o.limitFeature, isNull);
      expect(o.limitCount, isNull);
    });
    test('rate limit', () async {
      expect((await failWith(_http(429))).errorCode, SurfaceErrorCode.rateLimit);
    });
    test('session', () async {
      expect((await failWith(_http(401))).errorCode,
          SurfaceErrorCode.unauthorized);
    });
    test('paid feature', () async {
      expect((await failWith(_http(403, {'code': 'feature_disabled'}))).errorCode,
          SurfaceErrorCode.featureDisabled);
    });
    test('email', () async {
      expect(
          (await failWith(_http(403, {'code': 'email_not_verified'}))).errorCode,
          SurfaceErrorCode.emailNotVerified);
    });
    test('too long', () async {
      expect((await failWith(_http(413))).errorCode, SurfaceErrorCode.textTooLong);
    });
    test('maintenance', () async {
      expect((await failWith(_http(503))).errorCode, SurfaceErrorCode.maintenance);
    });
    test('network', () async {
      final o = await failWith(DioException(
        requestOptions: RequestOptions(path: '/translate'),
        type: DioExceptionType.connectionError,
      ));
      expect(o.errorCode, SurfaceErrorCode.network);
    });
    test('unknown exception', () async {
      final o = await failWith(StateError('boom'));
      expect(o.errorCode, SurfaceErrorCode.failed);
      expect(o.errorMessage, isNotEmpty, reason: 'English fallback stays');
    });
    test('empty server output is an error, never an empty result', () async {
      handler = (_, __) async => {'translation': '   '};
      final o = await translator.run(req);
      expect(o.result, isNull);
      expect(o.errorCode, SurfaceErrorCode.emptyResponse);
      expect(await BubbleTranslateCache().get(req.cacheKey), isNull);
    });
    test('every failure carries a code', () async {
      for (final e in <Object>[_http(400), _http(500), _http(403), 'x']) {
        expect((await failWith(e)).errorCode, isNotNull, reason: '$e');
      }
    });
  });
}
