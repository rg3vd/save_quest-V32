/// E26 — Debt Details Screen (Holographic Passport).
///
/// Status badge, countdown timer, payment timeline, actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/providers/l10n.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/surface_card.dart';
import '../domain/lending_entities.dart';
import 'widgets/countdown_timer.dart';
import 'widgets/holo_contract_card.dart';

class DebtDetailsScreen extends ConsumerWidget {
  final String debtId;

  const DebtDetailsScreen({super.key, required this.debtId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;
    final locale = ref.watch(localeProvider);

    // Stub: in production, load from Drift via provider.
    // For now, show a placeholder with the UI layout.
    final data = DebtCardData(
      id: debtId,
      debtorName: 'Максим',
      amountCents: 50000,
      dueDate: DateTime.now().add(const Duration(days: 5, hours: 12)),
      status: DebtStatus.active,
      note: 'На каву',
      paidAmountCents: 20000,
    );

    return Scaffold(
      backgroundColor: AppColors.background(brightness),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary(brightness), size: 20),
                  onPressed: () => context.go('/lending'),
                ),
              ),

              // Status badge (large)
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.1),
                    border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.4), width: 2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, color: AppColors.accent, size: 32),
                      const SizedBox(height: 4),
                      Text(
                        'АКТИВНИЙ',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .fadeIn(duration: 500.ms)
                    .then()
                    .scale(begin: const Offset(1.0, 1.0), end: const Offset(1.03, 1.03), duration: 1500.ms),
              ),

              const SizedBox(height: 16),

              // Debtor name
              Center(
                child: Text(
                  data.debtorName,
                  style: AppTypography.h1(
                    context,
                    color: AppColors.textPrimary(brightness),
                  ),
                ),
              ),
              const SizedBox(height: 4),

              // Amount
              Center(
                child: Text(
                  '${data.amountUah.toStringAsFixed(0)} ₴',
                  style: AppTypography.metric(
                    context,
                    color: AppColors.accent,
                  ).copyWith(fontSize: 36),
                ),
              ),
              if (data.paidAmountCents > 0) ...[
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'Залишилось: ${data.remainingUah.toStringAsFixed(0)} ₴',
                    style: AppTypography.body(
                      context,
                      color: AppColors.textSecondary(brightness),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Countdown timer
              if (data.dueDate != null)
                Center(child: CountdownTimer(dueDate: data.dueDate!)),

              const SizedBox(height: 24),

              // Progress bar
              if (data.paidAmountCents > 0) ...[
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locale == 'en' ? 'Progress' : 'Прогрес',
                        style: AppTypography.caption(
                          context,
                          color: AppColors.textSecondary(brightness),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: data.progress.clamp(0.0, 1.0),
                          backgroundColor: brightness == Brightness.dark
                              ? AppColors.darkSurfaceMuted
                              : AppColors.lightSurfaceMuted,
                          valueColor:
                              AlwaysStoppedAnimation(AppColors.accent),
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(data.progress * 100).toInt()}% '
                        '(${data.paidUah.toStringAsFixed(0)} / ${data.amountUah.toStringAsFixed(0)} ₴)',
                        style: AppTypography.caption(
                          context,
                          color: AppColors.textTertiary(brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Note
              if (data.note != null) ...[
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.note_outlined,
                          size: 18, color: AppColors.textTertiary(brightness)),
                      const SizedBox(width: 8),
                      Text(
                        data.note!,
                        style: AppTypography.body(
                          context,
                          color: AppColors.textSecondary(brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Actions
              AppButton(
                label: locale == 'en' ? 'Add Payment' : 'Додати платіж',
                variant: ButtonVariant.primary,
                onPressed: () => context.go('/lending/$debtId/payment'),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: locale == 'en' ? 'Close Contract' : 'Закрити контракт',
                variant: ButtonVariant.secondary,
                onPressed: () {
                  // In production: closeDebtUseCase.call(debtId)
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
