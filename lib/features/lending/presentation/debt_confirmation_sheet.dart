/// F25 — Voice Debt Secretary: Confirmation Bottom Sheet.
///
/// Shows parsed debt data for user confirmation before creating.
/// Cyberpunk style, large touch targets, semantic labels.
library;

import 'package:flutter/material.dart';
import 'package:piggyvault/features/lending/domain/debt_command_parser.dart';
import 'package:piggyvault/core/constants/app_colors.dart';
import 'package:piggyvault/core/constants/app_text_styles.dart';
import 'package:piggyvault/core/widgets/app_button.dart';

/// Shows a modal bottom sheet with parsed debt data.
/// Returns `true` if user confirms, `false` if cancels.
///
/// SAFETY: This is the ONLY gate before a debt is created.
/// The caller MUST NOT create a debt without this confirmation.
Future<bool> showDebtConfirmationSheet({
  required BuildContext context,
  required DebtCommandEntity entity,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.darkSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _DebtConfirmationSheet(entity: entity),
  ).then((v) => v ?? false);
}

class _DebtConfirmationSheet extends StatelessWidget {
  final DebtCommandEntity entity;

  const _DebtConfirmationSheet({required this.entity});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final uah = (entity.amountCents / 100).toStringAsFixed(2);

    String dateStr;
    if (entity.dueDate != null) {
      dateStr =
          '${entity.dueDate!.day.toString().padLeft(2, '0')}.'
          '${entity.dueDate!.month.toString().padLeft(2, '0')}.'
          '${entity.dueDate!.year}';
    } else {
      dateStr = '+7 днів (за замовчуванням)';
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.darkBorderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              'Перевір дані',
              style: AppTypography.h2(
                context,
                color: AppColors.textPrimary(brightness),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Підтвердіть створення боргового контракту',
              style: AppTypography.bodySmall(
                context,
                color: AppColors.textTertiary(brightness),
              ),
            ),
            const SizedBox(height: 24),

            // Data rows
            _DataRow(
              label: 'Боржник',
              value: entity.debtorName,
              icon: Icons.person_outline,
            ),
            _DataRow(
              label: 'Сума',
              value: '$uah ${_currencySymbol(entity.currency)}',
              icon: Icons.account_balance_wallet_outlined,
              valueColor: AppColors.accent,
            ),
            _DataRow(
              label: 'Дедлайн',
              value: dateStr,
              icon: Icons.event_outlined,
              warning: !entity.hasExplicitDate,
            ),
            if (entity.note != null)
              _DataRow(
                label: 'Нотатка',
                value: entity.note!,
                icon: Icons.note_outlined,
              ),

            if (!entity.hasExplicitDate) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Дата не вказана — встановлено +7 днів',
                        style: AppTypography.caption(
                          context,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Actions — large touch targets (≥48dp)
            AppButton(
              label: '✅ Підтвердити',
              variant: ButtonVariant.primary,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: '❌ Скасувати',
              variant: ButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }

  String _currencySymbol(String code) {
    switch (code) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      default:
        return '₴';
    }
  }
}

class _DataRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;
  final bool warning;

  const _DataRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textTertiary(brightness)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption(
                    context,
                    color: AppColors.textTertiary(brightness),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.body(
                    context,
                    color: valueColor ??
                        (warning
                            ? AppColors.warning
                            : AppColors.textPrimary(brightness)),
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
