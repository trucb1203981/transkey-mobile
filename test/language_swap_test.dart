import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:transkey_mobile/features/translate/models/translate_models.dart';
import 'package:transkey_mobile/features/translate/providers/language_settings_provider.dart';
import 'package:transkey_mobile/features/translate/providers/translate_provider.dart';

void main() {
  group('swappedPair (item 9a)', () {
    test('a concrete source swaps as before', () {
      expect(swappedPair('ja', 'vi'), (source: 'vi', target: 'ja'));
    });
    test('auto with a detected language swaps to it', () {
      expect(swappedPair('auto', 'vi', detectedLang: 'ja'),
          (source: 'vi', target: 'ja'));
    });
    test('auto without a usable detection cannot swap', () {
      expect(swappedPair('auto', 'vi'), isNull);
      expect(swappedPair('auto', 'vi', detectedLang: 'und'), isNull);
      expect(swappedPair('auto', 'vi', detectedLang: 'auto'), isNull);
      expect(swappedPair('auto', 'vi', detectedLang: ''), isNull);
    });
    test('detected == target cannot swap (would give vi -> vi)', () {
      expect(swappedPair('auto', 'vi', detectedLang: 'vi'), isNull);
    });
  });

  test('swap() with an auto source uses the detected language', () async {
    SharedPreferences.setMockInitialValues(
        {'tk_source_lang': 'auto', 'tk_target_lang': 'vi'});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(languageSettingsProvider.future);
    await c.read(languageSettingsProvider.notifier).swap(detectedLang: 'ja');
    final s = c.read(languageSettingsProvider).requireValue;
    expect((s.sourceLang, s.targetLang), ('vi', 'ja'));
  });

  group('modeToRerunAfterLangChange (item 9b)', () {
    const withResult = TranslateState(
      result: TranslateResult(translation: 'x'),
      mode: TranslateMode.summarize,
    );
    test('re-runs the shown mode when a result and text exist', () {
      expect(modeToRerunAfterLangChange(withResult, 'hello'),
          TranslateMode.summarize);
    });
    test('does nothing without a result or without text', () {
      expect(modeToRerunAfterLangChange(const TranslateState(), 'hello'), isNull);
      expect(modeToRerunAfterLangChange(null, 'hello'), isNull);
      expect(modeToRerunAfterLangChange(withResult, '   '), isNull);
    });
  });
}
