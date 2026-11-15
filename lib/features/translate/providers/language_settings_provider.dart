import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/auth/app_group_bridge.dart';
import '../models/language.dart';

const _kSourceLangKey = 'tk_source_lang';
const _kTargetLangKey = 'tk_target_lang';
const _kRecentTargetsKey = 'tk_recent_target_langs';
const _kDefaultSourceLang = 'auto';
const _kDefaultTargetLang = 'en';
const _kRecentTargetsMax = 4;

/// The target language a NEW user most likely wants: the language of their
/// phone, when we can translate into it. A hard-coded English default made a
/// Vietnamese user's first translation of an English message come back as the
/// same English text.
String defaultTargetLangFor(Locale device) {
  var code = device.languageCode.toLowerCase();
  if (code == 'in') code = 'id'; // legacy code some Android builds report
  if (code == 'zh') {
    final region = device.countryCode?.toUpperCase();
    final traditional = device.scriptCode == 'Hant' ||
        (device.scriptCode == null &&
            (region == 'TW' || region == 'HK' || region == 'MO'));
    return traditional ? 'zh-TW' : 'zh';
  }
  final supported = code != _kDefaultSourceLang &&
      kSupportedLanguages.any((l) => l.code == code);
  return supported ? code : _kDefaultTargetLang;
}

/// True when this install has translated before. Such a user has been living
/// with the old English default, possibly on purpose (writing to foreigners),
/// so an app update must not flip their target under them.
bool _hasTranslatedBefore(SharedPreferences prefs) {
  if ((prefs.getString('tk_last_source_text') ?? '').isNotEmpty) return true;
  return prefs.getKeys().any((k) => k.startsWith('tk_history_'));
}

/// Stored target, or on first use the device-language default. The default is
/// PERSISTED because the native keyboard and bubble read this key straight
/// from SharedPreferences with their own English fallback.
Future<String> _resolveTargetLang(SharedPreferences prefs) async {
  final stored = prefs.getString(_kTargetLangKey);
  if (stored != null && stored.isNotEmpty) return stored;
  final initial = _hasTranslatedBefore(prefs)
      ? _kDefaultTargetLang
      : defaultTargetLangFor(WidgetsBinding.instance.platformDispatcher.locale);
  await prefs.setString(_kTargetLangKey, initial);
  return initial;
}

/// Returns the most recently chosen target languages, newest first. Used by
/// the language picker to surface frequent choices above the full list.
Future<List<String>> loadRecentTargetLangs() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList(_kRecentTargetsKey) ?? const [];
}

Future<void> _pushRecentTarget(String code) async {
  if (code.isEmpty || code == 'auto') return;
  final prefs = await SharedPreferences.getInstance();
  final list =
      (prefs.getStringList(_kRecentTargetsKey) ?? const <String>[]).toList()
        ..remove(code)
        ..insert(0, code);
  if (list.length > _kRecentTargetsMax) list.length = _kRecentTargetsMax;
  await prefs.setStringList(_kRecentTargetsKey, list);
}

class LanguageSettings {
  const LanguageSettings({required this.sourceLang, required this.targetLang});

  final String sourceLang;
  final String targetLang;

  LanguageSettings copyWith({String? sourceLang, String? targetLang}) =>
      LanguageSettings(
        sourceLang: sourceLang ?? this.sourceLang,
        targetLang: targetLang ?? this.targetLang,
      );
}

/// The pair after a swap, or null when there is nothing to swap. A concrete
/// source swaps with the target; an "auto" source swaps only when a usable
/// detected language is known (and differs from the target).
({String source, String target})? swappedPair(
  String source,
  String target, {
  String? detectedLang,
}) {
  if (source != _kDefaultSourceLang) return (source: target, target: source);
  final detected = detectedLang?.trim().toLowerCase() ?? '';
  if (detected.isEmpty ||
      detected == _kDefaultSourceLang ||
      detected == 'und' ||
      detected == target) {
    return null;
  }
  return (source: target, target: detected);
}

class LanguageSettingsNotifier extends AsyncNotifier<LanguageSettings> {
  @override
  Future<LanguageSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    var settings = LanguageSettings(
      sourceLang: prefs.getString(_kSourceLangKey) ?? _kDefaultSourceLang,
      targetLang: await _resolveTargetLang(prefs),
    );
    settings = await _mergeFromAppGroup(prefs, settings);
    return settings;
  }

  /// iOS: the keyboard extension can change the pair (App Group store, dirty
  /// flag). Adopt its values when dirty, otherwise push ours to the group so
  /// the extensions always mirror the app. No-op on Android (bridge is null).
  Future<LanguageSettings> _mergeFromAppGroup(
    SharedPreferences prefs,
    LanguageSettings current,
  ) async {
    final group = await AppGroupBridge.readLanguages();
    if (group == null) return current;
    if (group.dirty) {
      await prefs.setString(_kSourceLangKey, group.source);
      await prefs.setString(_kTargetLangKey, group.target);
      await _pushRecentTarget(group.target);
      return LanguageSettings(
          sourceLang: group.source, targetLang: group.target);
    }
    if (group.source != current.sourceLang ||
        group.target != current.targetLang) {
      await AppGroupBridge.saveLanguages(
        source: current.sourceLang,
        target: current.targetLang,
      );
    }
    return current;
  }

  Future<void> setSourceLang(String code) async {
    final current = state.valueOrNull;
    if (current == null || current.sourceLang == code) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSourceLangKey, code);
    await AppGroupBridge.saveLanguages(
        source: code, target: current.targetLang);
    state = AsyncData(current.copyWith(sourceLang: code));
  }

  Future<void> setTargetLang(String code) async {
    final current = state.valueOrNull;
    if (current == null || current.targetLang == code) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTargetLangKey, code);
    await _pushRecentTarget(code);
    await AppGroupBridge.saveLanguages(
        source: current.sourceLang, target: code);
    state = AsyncData(current.copyWith(targetLang: code));
  }

  /// Swap source and target. With an "auto" source, [detectedLang] (the
  /// language the server detected for the current text) takes its place.
  Future<void> swap({String? detectedLang}) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = swappedPair(current.sourceLang, current.targetLang,
        detectedLang: detectedLang);
    if (next == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSourceLangKey, next.source);
    await prefs.setString(_kTargetLangKey, next.target);
    // The old source becomes the new target — record it so the picker's
    // "Recent" section reflects every way the user reaches a target lang.
    await _pushRecentTarget(next.target);
    await AppGroupBridge.saveLanguages(
      source: next.source,
      target: next.target,
    );
    state = AsyncData(LanguageSettings(
      sourceLang: next.source,
      targetLang: next.target,
    ));
  }

  /// Re-reads from SharedPreferences. Use when external code (native bubble
  /// service, iOS keyboard extension) may have changed the values — e.g. when
  /// the app resumes from background after the user changed languages in the
  /// floating popup. Calls prefs.reload() to invalidate the shared_preferences
  /// Dart-side cache so native writes become visible.
  Future<void> reload() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    var settings = LanguageSettings(
      sourceLang: prefs.getString(_kSourceLangKey) ?? _kDefaultSourceLang,
      targetLang: await _resolveTargetLang(prefs),
    );
    settings = await _mergeFromAppGroup(prefs, settings);
    final current = state.valueOrNull;
    if (current != null &&
        current.sourceLang == settings.sourceLang &&
        current.targetLang == settings.targetLang) {
      return;
    }
    state = AsyncData(settings);
  }
}

final languageSettingsProvider =
    AsyncNotifierProvider<LanguageSettingsNotifier, LanguageSettings>(
  LanguageSettingsNotifier.new,
);
