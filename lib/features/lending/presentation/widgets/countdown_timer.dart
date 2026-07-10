/// F25 Lending UI — CountdownTimer.
///
/// Live countdown to due date. Updates every second.
/// Turns red when <24h remaining.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class CountdownTimer extends StatefulWidget {
  final DateTime dueDate;
  final VoidCallback? onOverdue;

  const CountdownTimer({
    super.key,
    required this.dueDate,
    this.onOverdue,
  });

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _isOverdue = false;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
  }

  @override
  void didUpdateWidget(CountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dueDate != widget.dueDate) {
      _updateRemaining();
    }
  }

  void _updateRemaining() {
    final now = DateTime.now();
    final diff = widget.dueDate.difference(now);

    if (mounted) {
      setState(() {
        _isOverdue = diff.isNegative;
        _remaining = diff.isNegative ? Duration.zero : diff;
      });
      if (_isOverdue && widget.onOverdue != null) {
        widget.onOverdue!();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final color = _isOverdue
        ? AppColors.error
        : _remaining.inHours < 24
            ? AppColors.warning
            : AppColors.accent;

    final days = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24);
    final minutes = _remaining.inMinutes.remainder(60);
    final seconds = _remaining.inSeconds.remainder(60);

    String timeStr;
    if (_isOverdue) {
      timeStr = 'ПРОСТРОЧЕНО';
    } else if (days > 0) {
      timeStr = '$days д $hours год $minutes хв';
    } else if (hours > 0) {
      timeStr = '$hours год $minutes хв $seconds сек';
    } else {
      timeStr = '$minutes хв $seconds сек';
    }

    return Semantics(
      label: _isOverdue
          ? 'Контракт прострочено'
          : 'Залишилось $days днів $hours годин $minutes хвилин',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isOverdue ? Icons.error_outline : Icons.timer_outlined,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(
              timeStr,
              style: AppTypography.caption(
                context,
                color: color,
              ).copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
