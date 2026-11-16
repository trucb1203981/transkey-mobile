import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/api/api_errors.dart';
import '../models/translate_models.dart';
import 'bubble_translate_cache.dart';
import 'text_request.dart';

/// Stable, machine-readable error codes sent to the native keyboard and
/// bubble with `deliverResult`. Native maps each to its own localized string
/// (SurfaceErrors.kt); the English `error` message is only a fallback for a
/// code native does not know yet. Never rename a value: it is a wire format.
abstract final class SurfaceErrorCode {
  static const notLoggedIn = 'not_logged_in';
  static const unauthorized = 'unauthorized';
  static const emailNotVerified = 'email_not_verified';
  static const featureDisabled = 'feature_disabled';
  static const textTooLong = 'text_too_long';
  static const quotaExceeded = 'quota_exceeded';
  static const rateLimit = 'rate_limit';
  static const maintenance = 'maintenance';
  static const network = 'network';
  static const timeout = 'timeout';
  static const emptyResponse = 'empty_response';
  static const failed = 'failed';

  /// English fallback message for [code].
  static String messageFor(String code) => switch (code) {
        notLoggedIn || unauthorized => 'Please log in to TransKey',
        emailNotVerified => 'Please verify your email',
        featureDisabled => 'This feature requires a paid plan',
        textTooLong => 'Text is too long',
        quotaExceeded => 'Daily quota exceeded',
        rateLimit => 'Too many requests, wait a moment',
        maintenance => 'Service under maintenance',
        network => 'No internet connection',
        timeout => 'This is taking too long, try again',
        emptyResponse => 'Empty response from server',
        _ => 'Translation failed',
      };

  /// The [ApiException] behind [error], or null for non-API errors.
  static ApiException? apiExceptionOf(Object error) {
    if (error is DioException) return ApiException.fromDio(error);
    if (error is ApiException) return error;
    return null;
  }

  /// Code for any error thrown by a surface request.
  static String fromError(Object error) {
    if (error is TimeoutException) return timeout;
    if (error is _EmptyResponse) return emptyResponse;
    final ApiErrorCode code;
    if (error is DioException) {
      code = ApiException.fromDio(error).code;
    } else if (error is ApiException) {
      code = error.code;
    } else {
      return failed;
    }
    return switch (code) {
      ApiErrorCode.unauthorized => unauthorized,
      ApiErrorCode.emailNotVerified => emailNotVerified,
      ApiErrorCode.featureDisabled => featureDisabled,
      ApiErrorCode.textTooLong => textTooLong,
      ApiErrorCode.quotaExceeded => quotaExceeded,
      ApiErrorCode.rateLimit => rateLimit,
      ApiErrorCode.maintenance => maintenance,
      ApiErrorCode.network => network,
      _ => failed,
    };
  }
}

class _EmptyResponse implements Exception {
  const _EmptyResponse();
}

/// A text result in the flat, platform-channel friendly shape that is also
/// the shared cache's value shape.
class SurfaceResult {
  const SurfaceResult({
    required this.translation,
    this.romanization,
    this.detectedLang,
    this.suggestionSources = const [],
    this.suggestionTargets = const [],
    this.scamLevel,
    this.scamType,
    this.scamReason,
  });

  final String translation;
  final String? romanization;
  final String? detectedLang;
  final List<String> suggestionSources;
  final List<String> suggestionTargets;
  final String? scamLevel;
  final String? scamType;
  final String? scamReason;

  /// Parses a server response; throws when it holds no usable output.
  factory SurfaceResult.fromResponse(Object? raw) {
    final data = raw is Map ? raw : const {};
    final output = extractTextOutput(data);
    if (output.trim().isEmpty) throw const _EmptyResponse();
    // Suggestions arrive as [{source, target}, ...]; flattened to two
    // parallel arrays (the popup copies the SOURCE string on tap).
    final pairs = (data['suggestions'] as List?)
            ?.whereType<Map>()
            .map((s) => (
                  source: (s['source'] as String? ?? '').trim(),
                  target: (s['target'] as String? ?? '').trim(),
                ))
            .where((p) => p.source.isNotEmpty || p.target.isNotEmpty)
            .toList(growable: false) ??
        const [];
    // Scam warning (server drops "none", so absent = safe).
    final scam = data['scamRisk'] as Map?;
    return SurfaceResult(
      translation: output,
      romanization: data['romanization'] as String?,
      detectedLang: parseDetectedLanguage(data),
      suggestionSources: pairs.map((p) => p.source).toList(growable: false),
      suggestionTargets: pairs.map((p) => p.target).toList(growable: false),
      scamLevel: scam?['level'] as String?,
      scamType: scam?['type'] as String?,
      scamReason: scam?['reason'] as String?,
    );
  }

  factory SurfaceResult.fromCacheMap(Map<String, dynamic> m) => SurfaceResult(
        translation: m['translation'] as String? ?? '',
        romanization: m['romanization'] as String?,
        detectedLang: m['detectedLang'] as String?,
        suggestionSources:
            (m['suggestionSources'] as List?)?.cast<String>() ?? const [],
        suggestionTargets:
            (m['suggestionTargets'] as List?)?.cast<String>() ?? const [],
        scamLevel: m['scamLevel'] as String?,
        scamType: m['scamType'] as String?,
        scamReason: m['scamReason'] as String?,
      );

  Map<String, dynamic> toCacheMap() => {
        'translation': translation,
        'romanization': romanization,
        'detectedLang': detectedLang,
        'suggestionSources': suggestionSources,
        'suggestionTargets': suggestionTargets,
        if (scamLevel != null) 'scamLevel': scamLevel,
        if (scamType != null) 'scamType': scamType,
        if (scamReason != null) 'scamReason': scamReason,
      };
}

/// Result of one surface request: either [result] or [errorCode].
class SurfaceOutcome {
  const SurfaceOutcome._({
    this.result,
    this.errorCode,
    this.errorMessage,
    this.limitFeature,
    this.limitCount,
    this.fromCache = false,
    this.shared = false,
  });

  const SurfaceOutcome.success(SurfaceResult result,
      {bool fromCache = false, bool shared = false})
      : this._(result: result, fromCache: fromCache, shared: shared);

  SurfaceOutcome.failure(String code,
      {DailyLimitFeature? limitFeature, int? limitCount})
      : this._(
          errorCode: code,
          errorMessage: SurfaceErrorCode.messageFor(code),
          limitFeature: limitFeature,
          limitCount: limitCount,
        );

  final SurfaceResult? result;
  final String? errorCode;
  final String? errorMessage;

  /// Per-feature daily-limit data (quota_exceeded only); null = generic.
  final DailyLimitFeature? limitFeature;
  final int? limitCount;

  /// Served from the shared cache (no server call).
  final bool fromCache;

  /// Joined an identical request that was already in flight (no new call).
  final bool shared;

  /// A newly paid result this caller started (history-worthy).
  bool get isFresh => result != null && !fromCache && !shared;
}

typedef SurfacePost = Future<Object?> Function(
    String endpoint, Map<String, dynamic> body);

/// Runs keyboard / bubble text requests against the shared cache.
///
/// - The HTTP call itself writes the cache when it completes, even after
///   [timeout] fired and the caller already showed an error: the call is
///   billed anyway, so the user's retry becomes a free cache hit.
/// - Identical requests (same cache key) share one in-flight call, so a
///   retry while the late call still runs never pays twice.
class SurfaceTranslator {
  SurfaceTranslator({
    required this.cache,
    required this.post,
    this.timeout = const Duration(seconds: 15),
  });

  final BubbleTranslateCache cache;
  final SurfacePost post;
  final Duration timeout;
  final _inFlight = <String, Future<SurfaceResult>>{};

  /// Never throws; failures come back as [SurfaceOutcome.errorCode].
  Future<SurfaceOutcome> run(TextRequest req) async {
    final cached = await cache.get(req.cacheKey);
    if (cached != null) {
      return SurfaceOutcome.success(SurfaceResult.fromCacheMap(cached),
          fromCache: true);
    }
    final existing = _inFlight[req.cacheKey];
    final call = existing ?? _start(req);
    try {
      final result = await call.timeout(timeout);
      return SurfaceOutcome.success(result, shared: existing != null);
    } catch (e) {
      final api = SurfaceErrorCode.apiExceptionOf(e);
      return SurfaceOutcome.failure(
        SurfaceErrorCode.fromError(e),
        limitFeature: api?.limitFeature,
        limitCount: api?.limitCount,
      );
    }
  }

  Future<SurfaceResult> _start(TextRequest req) {
    final key = req.cacheKey;
    final completer = Completer<SurfaceResult>();
    // Registered BEFORE the call starts, so even a synchronous failure
    // cannot leave a dead entry behind.
    _inFlight[key] = completer.future;
    // A caller that timed out no longer listens; keep a late failure from
    // surfacing as an unhandled async error.
    completer.future.ignore();
    () async {
      try {
        final result =
            SurfaceResult.fromResponse(await post(req.endpoint, req.body));
        await cache.put(key, result.toCacheMap());
        _inFlight.remove(key);
        completer.complete(result);
      } catch (e, s) {
        _inFlight.remove(key);
        completer.completeError(e, s);
      }
    }();
    return completer.future;
  }
}
