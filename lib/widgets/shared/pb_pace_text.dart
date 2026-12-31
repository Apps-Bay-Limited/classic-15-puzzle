import 'dart:async';

import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_colors.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/widgets/game/format.dart';
import 'package:flutter/material.dart';

/// Live "racing your personal best" readout shown beside the board progress
/// strip. Uses tabular figures so margins never jitter while updating.
class PbPaceText extends StatefulWidget {
  final int? personalBestMs;
  final int Function() getElapsedMs;
  final bool isRunning;

  const PbPaceText({
    super.key,
    required this.personalBestMs,
    required this.getElapsedMs,
    required this.isRunning,
  });

  @override
  State<PbPaceText> createState() => _PbPaceTextState();
}

class _PbPaceTextState extends State<PbPaceText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(PbPaceText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRunning != oldWidget.isRunning) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    if (widget.isRunning) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 200),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final personalBest = widget.personalBestMs;

    final String label;
    final Color color;
    final bool showDot;

    if (personalBest == null) {
      label = l10n.noRecordYetLabel;
      color = colorScheme.onSurfaceVariant;
      showDot = false;
    } else if (!widget.isRunning) {
      label = l10n.personalBestLabel(formatElapsedTime(personalBest));
      color = colorScheme.onSurfaceVariant;
      showDot = false;
    } else {
      final delta = widget.getElapsedMs() - personalBest;
      showDot = true;
      if (delta < 0) {
        label = l10n.aheadOfBestLabel(formatElapsedTime(-delta));
        color = AppColors.accentSuccess;
      } else {
        label = l10n.behindBestLabel(formatElapsedTime(delta));
        color = colorScheme.error;
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTypography.tabular,
                ),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
