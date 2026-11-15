import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/tracking/tracking_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/theme/app_theme.dart';
import '../providers/setup_status_provider.dart';
import 'setup_pieces.dart';

/// Optional part of the setup hub (Android only): offers the home-screen
/// widget and the Quick Settings tile.
///
/// Both exist so a user can translate without opening the app, but nobody
/// discovers a widget picker or a tile editor unprompted. One tap here raises
/// the SYSTEM's own "add this?" dialog; where the launcher or Android version
/// cannot do that, the same tap shows the steps to do it by hand.
class QuickEntrySection extends ConsumerStatefulWidget {
  const QuickEntrySection({super.key});

  @override
  ConsumerState<QuickEntrySection> createState() => _QuickEntrySectionState();
}

enum _Kind { widget, tile }

class _QuickEntrySectionState extends ConsumerState<QuickEntrySection>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('transkey/quick_entry');

  /// The system cannot be asked whether the tile is in the panel, so a
  /// confirmed add is remembered here.
  static const _kTileAdded = 'tk_quick_tile_added';

  /// How long to watch for the widget after the launcher accepted the request.
  static const _widgetPollTries = 5;
  static const _widgetPollGap = Duration(milliseconds: 1500);

  bool _widgetAdded = false;
  bool _tileAdded = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The launcher's pin dialog takes the user out of the app; re-read when
    // they come back so the row flips to "Added" by itself.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<Map<Object?, Object?>> _status() async {
    try {
      return await _channel.invokeMethod<Map<Object?, Object?>>('status') ??
          const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> _refresh() async {
    final status = await _status();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _widgetAdded = status['widgetAdded'] == true;
      _tileAdded = prefs.getBool(_kTileAdded) ?? false;
    });
  }

  void _track(_Kind kind, String result) {
    ref.read(trackingServiceProvider).event(
      'quick_entry_offer',
      properties: {'kind': kind.name, 'result': result},
    );
  }

  Future<void> _addWidget() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      var requested = false;
      try {
        requested =
            await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
      } catch (_) {}
      _track(_Kind.widget, requested ? 'requested' : 'manual');
      if (!requested) {
        if (mounted) await _showManual(_Kind.widget);
        return;
      }
      // "Requested" is not "added". Some launchers accept the request and
      // then drop it without a word: Xiaomi asks for a home-screen shortcut
      // permission behind a 7 second countdown that defaults to deny, and
      // every later request fails silently. So watch for the widget, and if
      // it never shows up while the user is still looking at this screen,
      // give them the steps instead of a button that does nothing.
      for (var i = 0; i < _widgetPollTries; i++) {
        await Future<void>.delayed(_widgetPollGap);
        if (!mounted) return;
        if ((await _status())['widgetAdded'] == true) {
          if (mounted) setState(() => _widgetAdded = true);
          _track(_Kind.widget, 'added');
          return;
        }
      }
      // Not resumed = a launcher dialog is still open over us; the resume
      // refresh picks the result up when the user comes back.
      if (mounted &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _track(_Kind.widget, 'not_added');
        await _showManual(_Kind.widget);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addTile() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      var outcome = 'unsupported';
      try {
        outcome =
            await _channel.invokeMethod<String>('requestAddTile') ?? outcome;
      } catch (_) {}
      _track(_Kind.tile, outcome);
      if (outcome == 'added' || outcome == 'already_added') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_kTileAdded, true);
        if (mounted) setState(() => _tileAdded = true);
      } else if (outcome == 'unsupported' && mounted) {
        await _showManual(_Kind.tile);
      }
      // "dismissed": the user said no to the system dialog. Respect it.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showManual(_Kind kind) {
    final t = AppLocalizations.of(context)!;
    final steps = kind == _Kind.widget
        ? [
            t.setupQuickWidgetStep1,
            t.setupQuickWidgetStep2,
            t.setupQuickWidgetStep3,
          ]
        : [t.setupQuickTileStep1, t.setupQuickTileStep2, t.setupQuickTileStep3];
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.setupQuickManualTitle,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < steps.length; i++)
                NumberedStep(number: i + 1, text: steps[i]),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(
                    MaterialLocalizations.of(sheetContext).okButtonLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) return const SizedBox.shrink();
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.setupQuickTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          t.setupQuickSubtitle,
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        _row(
          t: t,
          icon: Icons.widgets_rounded,
          title: t.setupQuickWidgetTitle,
          body: t.setupQuickWidgetBody,
          added: _widgetAdded,
          onAdd: _addWidget,
        ),
        const SizedBox(height: 12),
        _row(
          t: t,
          icon: Icons.tune_rounded,
          title: t.setupQuickTileTitle,
          body: t.setupQuickTileBody,
          added: _tileAdded,
          onAdd: _addTile,
        ),
      ],
    );
  }

  Widget _row({
    required AppLocalizations t,
    required IconData icon,
    required String title,
    required String body,
    required bool added,
    required VoidCallback onAdd,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = added ? AppColors.green : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? AppColors.surface : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                if (added)
                  SetupStepBadge(
                      step: SetupStep.done, label: t.setupQuickAdded)
                else
                  FilledButton.tonal(
                    onPressed: _busy ? null : onAdd,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(88, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: Text(t.setupQuickAdd),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
