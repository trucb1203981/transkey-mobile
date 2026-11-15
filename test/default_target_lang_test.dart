import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/features/translate/providers/language_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('defaultTargetLangFor', () {
    test('uses the device language when it is a supported target', () {
      expect(defaultTargetLangFor(const Locale('vi', 'VN')), 'vi');
      expect(defaultTargetLangFor(const Locale('ja')), 'ja');
      expect(defaultTargetLangFor(const Locale('en', 'US')), 'en');
    });

    test('maps the legacy Indonesian code', () {
      expect(defaultTargetLangFor(const Locale('in', 'ID')), 'id');
    });

    test('picks the Chinese script from script or region', () {
      expect(defaultTargetLangFor(const Locale('zh', 'CN')), 'zh');
      expect(defaultTargetLangFor(const Locale('zh', 'TW')), 'zh-TW');
      expect(defaultTargetLangFor(const Locale('zh', 'HK')), 'zh-TW');
      expect(
        defaultTargetLangFor(const Locale.fromSubtags(
            languageCode: 'zh', scriptCode: 'Hant', countryCode: 'CN')),
        'zh-TW',
      );
      expect(
        defaultTargetLangFor(const Locale.fromSubtags(
            languageCode: 'zh', scriptCode: 'Hans', countryCode: 'TW')),
        'zh',
      );
    });

    test('falls back to English for a language we cannot translate into', () {
      expect(defaultTargetLangFor(const Locale('sw')), 'en');
    });
  });

  group('first-run target language', () {
    late TestWidgetsFlutterBinding binding;

    setUp(() {
      binding = TestWidgetsFlutterBinding.instance;
      binding.platformDispatcher.localeTestValue = const Locale('vi', 'VN');
    });
    tearDown(() => binding.platformDispatcher.clearLocaleTestValue());

    Future<String> resolveTarget() async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return (await container.read(languageSettingsProvider.future)).targetLang;
    }

    test('a fresh install gets the device language, persisted for native',
        () async {
      SharedPreferences.setMockInitialValues({});
      expect(await resolveTarget(), 'vi');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('tk_target_lang'), 'vi');
    });

    test('an explicit choice is never overridden', () async {
      SharedPreferences.setMockInitialValues({'tk_target_lang': 'ja'});
      expect(await resolveTarget(), 'ja');
    });

    test('an install that already translated keeps the old English default',
        () async {
      SharedPreferences.setMockInitialValues({'tk_history_42': '[]'});
      expect(await resolveTarget(), 'en');
      SharedPreferences.setMockInitialValues(
          {'tk_last_source_text': 'xin chao'});
      expect(await resolveTarget(), 'en');
    });
  });
}
