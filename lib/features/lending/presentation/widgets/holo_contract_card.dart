/// F25 Lending UI — HoloContractCard.
///
/// Holographic debt card with neon glow. Pulses red when overdue.
/// Uses AppColors only — no hardcoded colors.
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/lending_entities.dart';

/// Visual data for the card (no business logic).
class DebtCardData {
  final String id;
  final String debtorName;
  final int amountCents;
  final DateTime? dueDate;
  final DebtStatus status;
  final String? note;
  final int paidAmountCents;

  const DebtCardData({
    required this.id,
    required this.debtorName,
    required this.amountCents,
    required this.dueDate,
    required this.status,
    this.note,
    this.paidAmountCents = 0,
  });

  double get amountUah => amountCents / 100;
  double get paidUah => paidAmountCents / 100;
  double get remainingUah => (amountCents - paidAmountCents) / 100;
  double get progress => amountCents > 0 ? paidAmountCents / amountCents : 0;
}

class HoloContractCard extends StatelessWidget {
  final DebtCardData data;
  final VoidCallback? onTap;

  const HoloContractCard({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final statusColor = _statusColor(data.status);

    return Semantics(
      label:
          'Контракт боргу. ${data.debtorName}. ${data.amountUah.toStringAsFixed(0)} гривень. Статус: ${_statusLabel(data.status)}',
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: data.status == DebtStatus.overdue
                  ? AppColors.error
                  : AppColors.border(brightness),
              width: data.status == DebtStatus.overdue ? 1.5 : 1,
            ),
            boxShadow: data.status == DebtStatus.overdue
                ? [
                    BoxShadow(
                      color: AppColors.error.withValues(alpha: 0.15),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: name + status badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      data.debtorName,
                      style: AppTypography.h3(
                        context,
                        color: AppColors.textPrimary(brightness),
                      ),
                    ).animate().fadeIn(duration: 200.ms),
                  ),
                  _StatusBadge(status: data.status),
                ],
              ),
              const SizedBox(height: 12),

              // Amount
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${data.amountUah.toStringAsFixed(0)} ₴',
                    style: AppTypography.metric(
                      context,
                      color: statusColor,
                    ),
                  ),
                  if (data.paidAmountCents > 0) ...[
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '/ ${data.remainingUah.toStringAsFixed(0)} ₴',
                        style: AppTypography.caption(
                          context,
                          color: AppColors.textTertiary(brightness),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // Progress bar (if partial payment)
              if (data.paidAmountCents > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: data.progress.clamp(0.0, 1.0),
                    backgroundColor:
                        isDark ? AppColors.darkSurfaceMuted : AppColors.lightSurfaceMuted,
                    valueColor: AlwaysStoppedAnimation(statusColor),
                    minHeight: 4,
                  ),
                ),
              ],

              // Due date + note
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.event_outlined,
                      size: 14, color: AppColors.textTertiary(brightness)),
                  const SizedBox(width: 4),
                  Text(
                    data.dueDate != null
                        ? _formatDate(data.dueDate!)
                        : 'Без дедлайну',
                    style: AppTypography.caption(
                      context,
                      color: data.status == DebtStatus.overdue
                          ? AppColors.error
                          : AppColors.textTertiary(brightness),
                    ),
                  ),
                  if (data.note != null) ...[
                    const SizedBox(width: 12),
                    Icon(Icons.note_outlined,
                        size: 14, color: AppColors.textTertiary(brightness)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data.note!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(
                          context,
                          color: AppColors.textTertiary(brightness),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      )
          .animate()
          .fadeIn(duration: 300.ms, delay: 50.ms)
          .slideY(begin: 0.05, end: 0),
    );
  }

  Color _statusColor(DebtStatus status) {
    switch (status) {
      case DebtStatus.overdue:
        return AppColors.error;
      case DebtStatus.paid:
        return AppColors.success;
      case DebtStatus.active:
        return AppColors.accent;
    }
  }

  String _statusLabel(DebtStatus status) {
    switch (status) {
      case DebtStatus.overdue:
        return 'Прострочено';
      case DebtStatus.paid:
        return 'Повернуто';
      case DebtStatus.active:
        return 'Активний';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year}';
  }
}

class _StatusBadge extends StatelessWidget {
  final DebtStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      DebtStatus.overdue => AppColors.error,
      DebtStatus.paid => AppColors.success,
      DebtStatus.active => AppColors.accent,
    };

    final label = switch (status) {
      DebtStatus.overdue => 'ПРОСТРОЧЕНО',
      DebtStatus.paid => 'ПОВЕРНЕНО',
      DebtStatus.active => 'АКТИВНИЙ',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    )
        .animate(
          target: status == DebtStatus.overdue ? 1 : 0,
        )
        .fadeIn()
        .then()
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.03, 1.03),
          duration: 1200.ms,
          delay: 600.ms,
        );
  }
}
