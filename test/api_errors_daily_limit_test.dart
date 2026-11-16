import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:transkey_mobile/core/api/api_errors.dart';
import 'package:transkey_mobile/l10n/generated/app_localizations_en.dart';
import 'package:transkey_mobile/l10n/generated/app_localizations_vi.dart';

DioException _err(int status, Object? body) {
  final req = RequestOptions(path: '/translate');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: body),
  );
}

void main() {
  group('ApiException.fromDio 429 daily limit', () {
    test('feature payload yields the feature data and keeps quotaExceeded', () {
      final ex = ApiException.fromDio(_err(429, {
        'error': 'quota_exceeded',
        'code': 'quota_exceeded',
        'message': 'Daily limit of 5 free reply requests reached',
        'reason': 'feature_daily_limit',
        'feature': 'reply_translate',
        'limit': 5,
      }));
      expect(ex.code, ApiErrorCode.quotaExceeded);
      expect(ex.limitFeature, DailyLimitFeature.reply);
      expect(ex.limitCount, 5);
    });

    test('maps every known server feature', () {
      for (final (server, expected) in [
        ('reply_translate', DailyLimitFeature.reply),
        ('refine', DailyLimitFeature.refine),
        ('summarize', DailyLimitFeature.summarize),
        ('explain', DailyLimitFeature.explain),
      ]) {
        final ex = ApiException.fromDio(_err(429, {
          'code': 'quota_exceeded',
          'reason': 'feature_daily_limit',
          'feature': server,
          'limit': 3,
        }));
        expect(ex.limitFeature, expected, reason: server);
        expect(ex.limitCount, 3);
      }
    });

    test('plain whole-account quota carries no feature data', () {
      final ex = ApiException.fromDio(_err(429, {
        'error': 'quota_exceeded',
        'code': 'quota_exceeded',
        'message': 'Daily quota exceeded',
      }));
      expect(ex.code, ApiErrorCode.quotaExceeded);
      expect(ex.limitFeature, isNull);
      expect(ex.limitCount, isNull);
    });

    test('unknown feature falls back to generic', () {
      final ex = ApiException.fromDio(_err(429, {
        'code': 'quota_exceeded',
        'reason': 'feature_daily_limit',
        'feature': 'teleport',
        'limit': 5,
      }));
      expect(ex.code, ApiErrorCode.quotaExceeded);
      expect(ex.limitFeature, isNull);
      expect(ex.limitCount, isNull);
      expect(ex.localize(AppLocalizationsEn()),
          AppLocalizationsEn().errorQuotaExceeded);
    });

    test('missing or invalid limit falls back to generic', () {
      for (final limit in [null, 'five', 0, -2]) {
        final ex = ApiException.fromDio(_err(429, {
          'code': 'quota_exceeded',
          'reason': 'feature_daily_limit',
          'feature': 'refine',
          if (limit != null) 'limit': limit,
        }));
        expect(ex.code, ApiErrorCode.quotaExceeded);
        expect(ex.limitFeature, isNull, reason: '$limit');
        expect(ex.limitCount, isNull, reason: '$limit');
      }
    });

    test('rate limit 429 is unaffected', () {
      final ex = ApiException.fromDio(_err(429, {'code': 'rate_limit'}));
      expect(ex.code, ApiErrorCode.rateLimit);
      expect(ex.limitFeature, isNull);
    });
  });

  group('localization', () {
    test('names the feature and the number, never leaves {n}', () {
      final en = AppLocalizationsEn();
      final msg = dailyLimitMessage(en, DailyLimitFeature.summarize, 5)!;
      expect(msg, contains('5'));
      expect(msg, isNot(contains('{n}')));
      expect(msg, en.errDailyLimitSummarize(5));
      final vi = dailyLimitMessage(AppLocalizationsVi(), DailyLimitFeature.reply, 7)!;
      expect(vi, contains('7'));
    });

    test('null feature or limit yields null', () {
      final en = AppLocalizationsEn();
      expect(dailyLimitMessage(en, null, 5), isNull);
      expect(dailyLimitMessage(en, DailyLimitFeature.reply, null), isNull);
    });
  });
}
