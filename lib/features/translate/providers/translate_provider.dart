import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_errors.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/tracking/tracking_provider.dart';
import '../../history/providers/history_provider.dart';
import '../../settings/providers/app_settings_provider.dart';
import '../../upgrade/providers/usage_provider.dart';
import '../models/translate_models.dart';
import '../services/bubble_translate_cache.dart';
import '../services/text_request.dart';

class TranslateState {
  const TranslateState({
    this.isLoading = false,
    this.result,
    this.error,
    this.errorCode,
    this.limitFeature,
    this.limitCount,
    this.mode = TranslateMode.translate,
    this.sourceText = '',
    this.lastHistoryId,
  });

  final bool isLoading;
  final TranslateResult? result;
  final String? error;
  // Machine-readable companion to `error` — lets the UI dispatch a
  // specific affordance (e.g. paywall sheet on quota_exceeded) instead
  // of pattern-matching the human-facing error string.
  final ApiErrorCode? errorCode;
  // Per-feature daily-limit data of a 429 (null for the generic quota case).
  final DailyLimitFeature? limitFeature;
  final int? limitCount;
  final TranslateMode mode;
  final String sourceText;
  // ID of the history entry that mirrors `result`. Lets HomeScreen wire the
  // ★ button to toggleFavorite without re-deriving identity from text.
  final String? lastHistoryId;

  TranslateState copyWith({
    bool? isLoading,
    TranslateResult? result,
    String? error,
    ApiErrorCode? errorCode,
    DailyLimitFeature? limitFeature,
    int? limitCount,
    bool replaceLimit = false,
    TranslateMode? mode,
    String? sourceText,
    String? lastHistoryId,
    bool clearResult = false,
    bool clearError = false,
    bool clearHistoryId = false,
  }) =>
      TranslateState(
        isLoading: isLoading ?? this.isLoading,
        result: clearResult ? null : (result ?? this.result),
        error: clearError ? null : (error ?? this.error),
        errorCode: clearError ? null : (errorCode ?? this.errorCode),
        // replaceLimit: take the given values as-is (an error without limit
        // data must not inherit the previous error's limit).
        limitFeature: clearError
            ? null
            : (replaceLimit ? limitFeature : (limitFeature ?? this.limitFeature)),
        limitCount: clearError
            ? null
            : (replaceLimit ? limitCount : (limitCount ?? this.limitCount)),
        mode: mode ?? this.mode,
        sourceText: sourceText ?? this.sourceText,
        lastHistoryId: clearHistoryId
            ? null
            : (lastHistoryId ?? this.lastHistoryId),
      );
}

class TranslateNotifier extends AsyncNotifier<TranslateState> {
  @override
  Future<TranslateState> build() async => const TranslateState();

  // Shared, persistent translate cache. The floating bubble AND the TransKey
  // keyboard write to the SAME SharedPreferences-backed store (see
  // [BubbleTranslateCache] + main.dart `_translateForBubble`). Routing the
  // in-app home flow through it too means an identical request translated on
  // any of the three surfaces is reused everywhere - instant, free, and it
  // survives an app restart (the old in-memory Map was lost on every launch).
  final _cache = BubbleTranslateCache();

  // Monotonic request token: only the latest in-flight request is allowed to
  // write to state. Drop responses from earlier (now-stale) requests so a
  // fast-then-slow translate sequence can't overwrite the newer result.
  int _requestSeq = 0;
  // The in-flight HTTP call. A superseded request is cancelled, not merely
  // ignored: otherwise a double tap or a quick language change leaves several
  // billed calls running to completion for results nobody will see.
  CancelToken? _inFlight;

  // The shared cache stores the bubble/keyboard value shape (parallel
  // suggestion arrays). Convert in both directions so the in-app home flow
  // reuses entries written by the other surfaces and vice versa.
  Map<String, dynamic> _resultToCacheMap(TranslateResult r) => {
        'translation': r.translation,
        'romanization': r.romanization,
        'detectedLang': r.detectedLang,
        'suggestionSources':
            r.suggestions.map((s) => s.source).toList(growable: false),
        'suggestionTargets':
            r.suggestions.map((s) => s.target).toList(growable: false),
        // Flat scam keys, matching main.dart's bubble/IME entries — a nested
        // 'scamRisk' map here is invisible to the IME cache-hit path (it reads
        // 'scamLevel'), silently dropping the warning on replayed texts.
        if (r.scamRisk != null) 'scamLevel': r.scamRisk!.level,
        if (r.scamRisk?.type != null) 'scamType': r.scamRisk!.type,
        if (r.scamRisk?.reason != null) 'scamReason': r.scamRisk!.reason,
      };

  TranslateResult _resultFromCacheMap(Map<String, dynamic> m) {
    final sources = (m['suggestionSources'] as List?)?.cast<String>() ?? const [];
    final targets = (m['suggestionTargets'] as List?)?.cast<String>() ?? const [];
    final n = sources.length < targets.length ? sources.length : targets.length;
    return TranslateResult(
      translation: m['translation'] as String? ?? '',
      romanization: m['romanization'] as String?,
      detectedLang: m['detectedLang'] as String?,
      suggestions: [
        for (var i = 0; i < n; i++)
          SuggestionEntry(source: sources[i], target: targets[i]),
      ],
      // Flat keys are the canonical shape; the nested 'scamRisk' fallback
      // reads entries persisted by builds prior to this fix.
      scamRisk: ScamRisk.fromMap(
        m['scamLevel'] != null
            ? {
                'level': m['scamLevel'],
                'type': m['scamType'],
                'reason': m['scamReason'],
              }
            : (m['scamRisk'] as Map?)?.cast<String, dynamic>(),
      ),
    );
  }

  // Body, endpoint and cache key come from the ONE builder every surface
  // uses (bubble + keyboard in main.dart too), so the same action sends the
  // same request and the shared cache hits across surfaces.
  Future<TextRequest> _request(
    String text,
    TranslateMode mode, {
    String targetLang = '',
    String? sourceLang,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return buildTextRequest(
      text: text,
      mode: mode.value,
      targetLang: targetLang,
      prefs: TextRequestPrefs.fromPrefs(prefs, sourceLang: sourceLang),
    );
  }

  Future<void> translate({
    required String text,
    required String targetLang,
    String? sourceLang,
    bool isReply = false,
  }) async {
    // Reply resolves its own source / target / tone (reply prefs) inside
    // the builder; [sourceLang] is the reading pair's source.
    final mode = isReply ? TranslateMode.reply : TranslateMode.translate;
    await _execute(
      text: text,
      mode: mode,
      request: await _request(text, mode,
          targetLang: targetLang, sourceLang: sourceLang),
    );
  }

  Future<void> summarize({
    required String text,
    required String targetLang,
    String? sourceLang,
  }) async {
    await _execute(
      text: text,
      mode: TranslateMode.summarize,
      request: await _request(text, TranslateMode.summarize,
          targetLang: targetLang, sourceLang: sourceLang),
    );
  }

  Future<void> explain({
    required String text,
    required String targetLang,
    String? sourceLang,
  }) async {
    await _execute(
      text: text,
      mode: TranslateMode.explain,
      request: await _request(text, TranslateMode.explain,
          targetLang: targetLang, sourceLang: sourceLang),
    );
  }

  Future<void> refine({required String text}) async {
    await _execute(
      text: text,
      mode: TranslateMode.refine,
      request: await _request(text, TranslateMode.refine),
    );
  }

  Future<void> _execute({
    required String text,
    required TranslateMode mode,
    required TextRequest request,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final targetLang = request.targetLang;
    final sourceLang = request.sourceLang;
    final endpoint = request.endpoint;
    final body = request.body;

    final reqId = ++_requestSeq;
    _inFlight?.cancel();
    final cancelToken = _inFlight = CancelToken();
    final currentState = state.valueOrNull ?? const TranslateState();
    state = AsyncData(currentState.copyWith(
      isLoading: true,
      clearError: true,
      // The previous card belongs to another text or action: showing it under
      // the spinner invites copying the wrong translation.
      clearResult:
          currentState.sourceText != trimmed || currentState.mode != mode,
      mode: mode,
      sourceText: trimmed,
      clearHistoryId: true,
    ));

    // Check cache — still save to history so duplicate translations don't
    // silently disappear from the list.
    final key = request.cacheKey;
    final cachedMap = await _cache.get(key);
    if (reqId != _requestSeq) return;
    if (cachedMap != null) {
      final cached = _resultFromCacheMap(cachedMap);
      // Show the result first; the history write (load + re-encode of the
      // whole list) must not sit between the user and the answer.
      state = AsyncData((state.valueOrNull ?? currentState).copyWith(
        isLoading: false,
        result: cached,
        mode: mode,
        sourceText: trimmed,
      ));
      final historyId = await _maybeSaveHistory(
        trimmed: trimmed,
        result: cached,
        sourceLang: sourceLang,
        targetLang: targetLang,
        mode: mode,
      );
      if (reqId == _requestSeq && historyId != null) {
        state = AsyncData((state.valueOrNull ?? currentState)
            .copyWith(lastHistoryId: historyId));
      }
      ref.read(trackingServiceProvider).event('translate_text', properties: {
        'mode':        mode.value,
        'source_lang': sourceLang.isEmpty ? 'auto' : sourceLang,
        'target_lang': targetLang,
        'length':      trimmed.length,
        'endpoint':    endpoint,
        'cache_hit':   true,
      });
      return;
    }

    try {
      final api = ref.read(apiClientProvider);
      final response =
          await api.dio.post(endpoint, data: body, cancelToken: cancelToken);
      if (reqId != _requestSeq) return;
      final result = TranslateResult.fromMap(
        response.data as Map<String, dynamic>,
      );
      // An empty output is a failed request (same as the bubble path), never
      // an empty result card; it is not cached either.
      if (result.translation.trim().isEmpty) {
        throw const ApiException(
          code: ApiErrorCode.unknown,
          message: 'Empty response from server',
        );
      }

      // Write through to the shared persistent cache (best-effort) so the
      // bubble and keyboard get the same instant + free hit next time.
      unawaited(_cache.put(key, _resultToCacheMap(result)));

      // Re-check before crossing another await — translate-then-clear
      // shouldn't leave a history entry behind.
      if (reqId != _requestSeq) return;

      // Result first, history after (see the cache-hit branch).
      state = AsyncData((state.valueOrNull ?? currentState).copyWith(
        isLoading: false,
        result: result,
        mode: mode,
        sourceText: trimmed,
      ));
      unawaited(_maybeSaveHistory(
        trimmed: trimmed,
        result: result,
        sourceLang: sourceLang,
        targetLang: targetLang,
        mode: mode,
      ).then((historyId) {
        if (reqId == _requestSeq && historyId != null) {
          state = AsyncData((state.valueOrNull ?? currentState)
              .copyWith(lastHistoryId: historyId));
        }
      }).catchError((Object e) {
        debugPrint('[Translate] history save failed: $e');
      }));

      ref.read(trackingServiceProvider).event('translate_text', properties: {
        'mode':        mode.value,
        'source_lang': sourceLang.isEmpty ? 'auto' : sourceLang,
        'target_lang': targetLang,
        'length':      trimmed.length,
        'endpoint':    endpoint,
        'cache_hit':   false,
      });

      // Refresh usage in the background so the quota bar reflects the
      // request that just consumed quota.
      unawaited(ref.read(usageProvider.notifier).refresh());
    } catch (e) {
      if (reqId != _requestSeq) return;
      // Convert to ApiException so home_screen's error banner can resolve
      // a localized message via errorCode.localize(l); for non-DioException
      // / non-ApiException errors we leave code = unknown and let the UI
      // fall back to l.errorGeneric.
      final ApiErrorCode code;
      final String message;
      DailyLimitFeature? limitFeature;
      int? limitCount;
      if (e is DioException) {
        final api = ApiException.fromDio(e);
        message = api.message;
        code = api.code;
        limitFeature = api.limitFeature;
        limitCount = api.limitCount;
      } else if (e is ApiException) {
        message = e.message;
        code = e.code;
        limitFeature = e.limitFeature;
        limitCount = e.limitCount;
      } else {
        debugPrint('[Translate] Error: $e');
        message = e.toString();
        code = ApiErrorCode.unknown;
      }
      state = AsyncData((state.valueOrNull ?? currentState).copyWith(
        isLoading: false,
        // Never leave an older translation under the error banner.
        clearResult: true,
        error: message,
        errorCode: code,
        limitFeature: limitFeature,
        limitCount: limitCount,
        replaceLimit: true,
        mode: mode,
        sourceText: trimmed,
      ));
      ref.read(trackingServiceProvider).event('translate_error', properties: {
        'mode':      mode.value,
        'endpoint':  endpoint,
        'code':      code.name,
      });
    }
  }

  Future<String?> _maybeSaveHistory({
    required String trimmed,
    required TranslateResult result,
    required String sourceLang,
    required String targetLang,
    required TranslateMode mode,
  }) async {
    final settings = ref.read(appSettingsProvider).valueOrNull;
    if (!(settings?.historySave ?? true)) return null;
    // Persist the RESOLVED source lang: when the request auto-detected,
    // store what the server detected so history's source-side TTS knows
    // which voice to use ('auto' is not speakable).
    final resolvedSourceLang = (sourceLang.isEmpty || sourceLang == 'auto')
        ? (result.detectedLang ?? sourceLang)
        : sourceLang;
    return ref.read(historyProvider.notifier).addFromTranslate(
          sourceText: trimmed,
          translation: result.translation,
          sourceLang: resolvedSourceLang,
          targetLang: targetLang,
          romanization: result.romanization,
          mode: mode,
        );
  }

  void clearResult() {
    // Bump the request token so any in-flight response is ignored on arrival.
    _requestSeq++;
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      clearResult: true,
      clearError: true,
      clearHistoryId: true,
      isLoading: false,
    ));
  }

  /// Drop the latest error (string + code) but keep the existing
  /// result and history intact. Used after the paywall sheet handles
  /// a 429 — we don't want the red error bar lingering after the user
  /// successfully watched an ad or dismissed.
  void clearError() {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(clearError: true));
  }

  void setMode(TranslateMode mode) {
    _requestSeq++;
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      mode: mode,
      clearResult: true,
      clearError: true,
      clearHistoryId: true,
      isLoading: false,
    ));
  }
}

final translateProvider =
    AsyncNotifierProvider<TranslateNotifier, TranslateState>(
  TranslateNotifier.new,
);

/// After the user changes the source OR target language: the mode to run
/// again on the same text (a result is on screen, so they clearly want it
/// redone for the new pair), or null when there is nothing to redo. Both
/// language pickers use this so they behave the same.
TranslateMode? modeToRerunAfterLangChange(TranslateState? state, String text) {
  if (state?.result == null || text.trim().isEmpty) return null;
  return state!.mode;
}
