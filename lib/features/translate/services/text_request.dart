import 'package:shared_preferences/shared_preferences.dart';

import 'bubble_translate_cache.dart';

/// The user preferences that shape a text request, read from the SAME
/// SharedPreferences keys on every surface (in-app, bubble, keyboard).
class TextRequestPrefs {
  const TextRequestPrefs({
    this.sourceLang = 'auto',
    this.toneOverride = '',
    this.replyToneOverride = '',
    this.replyLang = '',
    this.replySourceLang = 'auto',
    this.romanization = false,
    this.replySuggestions = false,
  });

  /// [sourceLang] overrides `tk_source_lang` when the caller already holds
  /// the live value (the in-app language bar).
  factory TextRequestPrefs.fromPrefs(SharedPreferences prefs,
          {String? sourceLang}) =>
      TextRequestPrefs(
        sourceLang: sourceLang ?? prefs.getString('tk_source_lang') ?? 'auto',
        toneOverride: prefs.getString('tk_tone_override') ?? '',
        replyToneOverride: prefs.getString('tk_reply_tone_override') ?? '',
        replyLang: prefs.getString('tk_reply_lang') ?? '',
        replySourceLang: prefs.getString('tk_reply_source_lang') ?? 'auto',
        romanization: prefs.getBool('tk_romanization') ?? false,
        replySuggestions: prefs.getBool('tk_reply_suggestions') ?? false,
      );

  final String sourceLang;
  final String toneOverride;
  final String replyToneOverride;
  final String replyLang;
  final String replySourceLang;
  final bool romanization;
  final bool replySuggestions;
}

/// One fully-resolved text request: endpoint, wire body and cache key.
class TextRequest {
  const TextRequest({
    required this.mode,
    required this.endpoint,
    required this.body,
    required this.cacheKey,
    required this.targetLang,
    required this.sourceLang,
  });

  final String mode;
  final String endpoint;
  final Map<String, dynamic> body;
  final String cacheKey;

  /// Effective languages after reply / own-draft resolution ('' target for
  /// refine, 'auto' source when unpinned).
  final String targetLang;
  final String sourceLang;
}

String _norm(String lang) => lang.isEmpty ? 'auto' : lang;

/// Builds the request for [mode] ('translate' | 'reply' | 'refine' |
/// 'summarize' | 'explain'). This is the ONE place every surface builds a
/// text request, so the same action sends the same body and hits the same
/// shared cache entry wherever it was started.
///
/// [ownDraft] marks text the user wrote themselves (keyboard compose chip):
/// there is no received message to scam-check and no reply to suggest, so
/// both are omitted, and the draft's language is the reply source language
/// (`tk_reply_source_lang`), not the reading pair's source.
TextRequest buildTextRequest({
  required String text,
  required String mode,
  required String targetLang,
  required TextRequestPrefs prefs,
  String? replyToOriginal,
  bool ownDraft = false,
}) {
  final isReply = mode == 'reply';
  final tone = isReply && prefs.replyToneOverride.isNotEmpty
      ? prefs.replyToneOverride
      : prefs.toneOverride;
  final target =
      isReply && prefs.replyLang.isNotEmpty ? prefs.replyLang : targetLang;
  // Reply source does NOT fall back to the reading source: the reply is
  // written in the user's own language (matches iOS replySourceLang, which
  // also defaults to "auto").
  final source = _norm(
      isReply || (ownDraft && mode == 'translate')
          ? prefs.replySourceLang
          : prefs.sourceLang);
  final context = (replyToOriginal == null || replyToOriginal.trim().isEmpty)
      ? null
      : replyToOriginal;

  final endpoint = switch (mode) {
    'summarize' => '/summarize',
    'explain' => '/explain',
    'refine' => '/refine',
    _ => '/translate', // translate + reply
  };

  final Map<String, dynamic> body = switch (mode) {
    'refine' => {
        'text': text,
        if (prefs.toneOverride.isNotEmpty) 'toneOverride': prefs.toneOverride,
      },
    'reply' => {
        'text': text,
        'targetLang': target,
        'isReply': true,
        if (context != null) 'replyToOriginal': context,
        if (source != 'auto') 'sourceLang': source,
        if (prefs.romanization) 'withRomanization': true,
        if (tone.isNotEmpty) 'toneOverride': tone,
        // Reply produces one targeted reply; suggestions and the scam check
        // only make sense for a RECEIVED message.
      },
    'translate' => {
        'text': text,
        'targetLang': target,
        if (source != 'auto') 'sourceLang': source,
        if (prefs.romanization) 'withRomanization': true,
        if (tone.isNotEmpty) 'toneOverride': tone,
        // The client pre-filter (conversational text) lives on the server
        // side of this flag; own drafts never ask for it.
        if (!ownDraft && prefs.replySuggestions) 'suggestReplies': true,
        if (!ownDraft) 'scamCheck': true,
      },
    _ => {
        'text': text,
        'targetLang': target,
        if (source != 'auto') 'sourceLang': source,
        if (prefs.romanization) 'withRomanization': true,
        if (prefs.toneOverride.isNotEmpty) 'toneOverride': prefs.toneOverride,
      },
  };

  // The key is derived from the body actually sent, so a parameter that a
  // mode does not send (e.g. target language for refine, suggestions for
  // reply) can never split the shared cache between surfaces. An own-draft
  // translate (no scam check) gets its own namespace so its result is never
  // replayed for a received message that needs the warning.
  final keyMode =
      mode == 'translate' && body['scamCheck'] != true ? 'translate.draft' : mode;
  final cacheKey = BubbleTranslateCache.keyFor(
    text: text,
    mode: keyMode,
    targetLang: body['targetLang'] as String? ?? '',
    sourceLang: body['sourceLang'] as String? ?? 'auto',
    tone: body['toneOverride'] as String? ?? '',
    romanization: body['withRomanization'] == true,
    suggestReplies: body['suggestReplies'] == true,
    replyToOriginal: body['replyToOriginal'] as String?,
  );

  return TextRequest(
    mode: mode,
    endpoint: endpoint,
    body: body,
    cacheKey: cacheKey,
    targetLang: mode == 'refine' ? '' : target,
    sourceLang: source,
  );
}
