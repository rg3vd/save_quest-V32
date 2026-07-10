/// E27 — Add Payment Screen.
///
/// Preset buttons (25/50/75/100%), manual input, preview.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/providers/l10n.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/surface_card.dart';
import 'widgets/cyber_text_field.dart';

class AddPaymentScreen extends ConsumerStatefulWidget {
  final String debtId;

  const AddPaymentScreen({super.key, required this.debtId});

  @override
  ConsumerState<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends ConsumerState<AddPaymentScreen> {
  final _amountController = TextEditingController();
  final int _remainingCents = 30000; // stub: 300 ₴ remaining
  final int _totalCents = 50000; // stub: 500 ₴ total
  int _selectedPreset = 0; // 0=none, 25, 50, 75, 100

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _applyPreset(int percent) {
    final amount = (_totalCents * percent / 100).round();
    setState(() {
      _selectedPreset = percent;
      _amountController.text = (amount / 100).toStringAsFixed(2);
    });
  }

  int get _paymentCents {
    final amount =
        double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0;
    return (amount * 100).round();
  }

  int get _afterPayment =>
      (_remainingCents - _paymentCents).clamp(0, 999999999);

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppColors.background(brightness),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary(brightness), size: 20),
                  onPressed: () => context.go('/lending/${widget.debtId}'),
                ),
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                locale == 'en' ? 'Add Payment' : 'Додати платіж',
                style: AppTypography.h1(
                  context,
                  color: AppColors.textPrimary(brightness),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${locale == 'en' ? 'Remaining' : 'Залишилось'}: '
                '${(_remainingCents / 100).toStringAsFixed(0)} ₴',
                style: AppTypography.body(
                  context,
                  color: AppColors.textSecondary(brightness),
                ),
              ),
              const SizedBox(height: 32),

              // Preset buttons
              SurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locale == 'en' ? 'Quick select' : 'Швидкий вибір',
                      style: AppTypography.caption(
                        context,
                        color: AppColors.textSecondary(brightness),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [25, 50, 75, 100].map((p) {
                        final isSelected = _selectedPreset == p;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _PresetButton(
                              label: '$p%',
                              isSelected: isSelected,
                              onTap: () => _applyPreset(p),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Manual amount
              CyberTextField(
                controller: _amountController,
                label: locale == 'en' ? 'Payment amount' : 'Сума платежу',
                hint: '0.00',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^[\d.,]+$')),
                ],
                suffixText: '₴',
              ),

              const SizedBox(height: 20),

              // Preview
              if (_amountController.text.isNotEmpty)
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        locale == 'en' ? 'After payment:' : 'Після платежу:',
                        style: AppTypography.body(
                          context,
                          color: AppColors.textSecondary(brightness),
                        ),
                      ),
                      Text(
                        '${(_afterPayment / 100).toStringAsFixed(0)} ₴',
                        style: AppTypography.metric(
                          context,
                          color: _afterPayment == 0
                              ? AppColors.success
                              : AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 200.ms),

              const SizedBox(height: 32),

              // Submit
              AppButton(
                label: locale == 'en'
                    ? 'Confirm Payment'
                    : 'Підтвердити платіж',
                variant: ButtonVariant.primary,
                onPressed: _paymentCents > 0 && _paymentCents <= _remainingCents
                    ? () {
                        HapticFeedback.heavyImpact();
                        // In production: addPaymentUseCase.call(debtId, amount)
                        context.go('/lending/${widget.debtId}');
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Платіж $label від залишку',
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 48, // ≥48dp touch target
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.border(Theme.of(context).brightness),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTypography.body(
                context,
                color: isSelected ? AppColors.accent : AppColors.textSecondary(Theme.of(context).brightness),
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
