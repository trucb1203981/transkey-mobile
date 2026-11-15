import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/core/api/api_errors.dart';
import 'package:transkey_mobile/core/api/dio_client.dart';
import 'package:transkey_mobile/core/tracking/tracking_provider.dart';
import 'package:transkey_mobile/core/tracking/tracking_service.dart';
import 'package:transkey_mobile/features/settings/providers/app_settings_provider.dart';
import 'package:transkey_mobile/features/translate/providers/translate_provider.dart';
import 'package:transkey_mobile/features/translate/services/bubble_translate_cache.dart';
import 'package:transkey_mobile/features/translate/services/text_request.dart';
import 'package:transkey_mobile/features/upgrade/providers/usage_provider.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  Map<String, dynamic> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(jsonEncode(respond(options)), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}

class _FakeApi implements ApiClient {
  _FakeApi(this.dio);
  @override
  final Dio dio;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTracking implements TrackingService {
  @override
  Future<void> event(String name, {Map<String, Object?>? properties}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _NoHistorySettings extends AppSettingsNotifier {
  @override
  Future<AppSettings> build() async => const AppSettings(historySave: false);
}

class _FakeUsage extends UsageNotifier {
  @override
  Future<UsageInfo?> build() async => null;
  @override
  Future<void> refresh() async {}
}

const _prefs = <String, Object>{
  'tk_source_lang': 'ja',
  'tk_reply_source_lang': 'vi',
  'tk_reply_lang': 'en',
  'tk_tone_override': 'casual',
  'tk_reply_suggestions': true,
};

void main() {
  late _Adapter adapter;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues(Map.of(_prefs));
    BubbleTranslateCache.resetMemoForTest();
    adapter = _Adapter((_) => {'translation': 'Hello'});
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = adapter;
    container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(_FakeApi(dio)),
      trackingServiceProvider.overrideWithValue(_FakeTracking()),
      appSettingsProvider.overrideWith(_NoHistorySettings.new),
      usageProvider.overrideWith(_FakeUsage.new),
    ]);
    await container.read(appSettingsProvider.future);
    await container.read(translateProvider.future);
  });

  tearDown(() => container.dispose());

  TranslateNotifier notifier() => container.read(translateProvider.notifier);

  test('in-app Reply sends the reply source language like the keyboard (item 5)',
      () async {
    await notifier().translate(
        text: 'Xin chao', targetLang: 'fr', sourceLang: 'ja', isReply: true);
    final body = adapter.requests.single.data as Map;
    expect(body['sourceLang'], 'vi');
    expect(body['targetLang'], 'en');
    expect(body['isReply'], true);
  });

  test('in-app and keyboard Reply share one cache entry (item 8)', () async {
    await notifier().translate(
        text: 'Xin chao', targetLang: 'fr', sourceLang: 'ja', isReply: true);
    final keyboardReq = buildTextRequest(
      text: 'Xin chao',
      mode: 'reply',
      targetLang: 'fr',
      prefs: TextRequestPrefs.fromPrefs(await SharedPreferences.getInstance()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(await BubbleTranslateCache().get(keyboardReq.cacheKey), isNotNull);
  });

  test('an empty server output is an error, not an empty card (item 9e)',
      () async {
    adapter.respond = (_) => {'translation': ''};
    await notifier().translate(text: 'Xin chao', targetLang: 'en');
    final state = container.read(translateProvider).requireValue;
    expect(state.result, isNull);
    expect(state.error, isNotNull);
    expect(state.errorCode, ApiErrorCode.unknown);
  });

  test('summarize sends the source language it is given (item 9c)', () async {
    await notifier().summarize(text: 'Long text', targetLang: 'en', sourceLang: 'ja');
    final body = adapter.requests.single.data as Map;
    expect(body['sourceLang'], 'ja');
  });
}
