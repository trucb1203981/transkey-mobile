import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transkey_mobile/features/history/providers/history_provider.dart';
import 'package:transkey_mobile/features/translate/models/translate_models.dart';
import 'package:transkey_mobile/features/translate/widgets/result_card.dart';
import 'package:transkey_mobile/l10n/generated/app_localizations.dart';

class _EmptyHistory extends HistoryNotifier {
  @override
  HistoryState build() => const HistoryState();
}

void main() {
  testWidgets('tapping a suggested reply hands it to the host (item 9f)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final copied = <String>[];
    final used = <String>[];
    await tester.pumpWidget(ProviderScope(
      overrides: [historyProvider.overrideWith(_EmptyHistory.new)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ResultCard(
              result: const TranslateResult(
                translation: 'Ban khoe khong?',
                suggestions: [
                  SuggestionEntry(source: 'I am fine', target: 'Toi khoe'),
                ],
              ),
              isDark: false,
              onCopy: copied.add,
              onUseSuggestion: used.add,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I am fine'));
    await tester.pump();
    expect(used, ['I am fine'],
        reason: 'the reply goes to the input field, not only the clipboard');
  });
}
