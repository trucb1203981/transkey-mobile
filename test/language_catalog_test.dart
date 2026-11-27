import 'package:flutter_test/flutter_test.dart';
import 'package:transkey_mobile/features/translate/models/language.dart';

void main() {
  tearDown(() => setDynamicLanguageCatalog([]));

  test('first launch offers both Chinese scripts with separate saved codes',
      () {
    setDynamicLanguageCatalog([]);
    final codes = supportedLanguages.map((language) => language.code).toList();
    expect(codes[codes.indexOf('zh') + 1], 'zh-TW');
    expect(languageByCode('zh').nativeName, '简体中文');
    expect(languageByCode('zh-TW').nativeName, '繁體中文');
  });

  test('first launch offers Uzbek before the live catalog loads', () {
    setDynamicLanguageCatalog([]);
    final codes = supportedLanguages.map((language) => language.code).toList();
    expect(codes, contains('uz'));
    expect(languageByCode('uz').name, 'Uzbek');
    expect(languageByCode('uz').nativeName, 'Oʻzbek');
  });

  test('old live catalog labels and distant entries become explicit neighbors',
      () {
    const original = [
      Language(code: 'zh-TW', nativeName: '中文', name: 'Chinese'),
      Language(code: 'en', nativeName: 'English'),
      Language(
          code: 'zh', nativeName: '中文', name: 'Chinese', isLowResource: true),
      Language(code: 'ja', nativeName: '日本語'),
    ];
    final mirrored = normalizeLanguageCatalog(original);
    setDynamicLanguageCatalog(original);
    expect(
        mirrored.map((language) => language.code), ['en', 'zh', 'zh-TW', 'ja']);
    expect(languageByCode('zh').name, 'Chinese (Simplified)');
    expect(languageByCode('zh-TW').name, 'Chinese (Traditional)');
    expect(languageByCode('zh').isLowResource, isTrue);
    expect(original.first.code, 'zh-TW');
    expect(normalizeLanguageCatalog(mirrored).map((language) => language.code),
        mirrored.map((language) => language.code));
  });

  test('a language omitted by the server stays out of the live picker', () {
    setDynamicLanguageCatalog([
      const Language(code: 'zh', nativeName: '中文', name: 'Chinese'),
    ]);
    expect(supportedLanguages.map((language) => language.code), ['auto', 'zh']);
    // A saved Traditional choice still has a distinct label during lookup.
    expect(languageByCode('zh-TW').name, 'Chinese (Traditional)');
  });
}
