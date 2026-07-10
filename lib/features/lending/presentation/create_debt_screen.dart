/// E24 — Create Debt Contract Screen.
///
/// Form: debtor name, amount, due date.
/// Real-time validation. Glitch effect on submit.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/providers/l10n.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/surface_card.dart';
import 'widgets/cyber_text_field.dart';

class CreateDebtScreen extends ConsumerStatefulWidget {
  const CreateDebtScreen({super.key});

  @override
  ConsumerState<CreateDebtScreen> createState() => _CreateDebtScreenState();
}

class _CreateDebtScreenState extends ConsumerState<CreateDebtScreen> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime? _dueDate;
  bool _isSubmitting = false;

  String? _nameError;
  String? _amountError;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _validateName() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty
          ? 'Введіть ім\'я боржника'
          : null;
    });
  }

  void _validateAmount() {
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));
    setState(() {
      _amountError = (amount == null || amount <= 0)
          ? 'Введіть коректну суму'
          : null;
    });
  }

  bool get _isValid =>
      _nameError == null &&
      _amountError == null &&
      _nameController.text.trim().isNotEmpty &&
      double.tryParse(_amountController.text.replaceAll(',', '.')) != null;

  Future<void> _submit() async {
    _validateName();
    _validateAmount();
    if (!_isValid) return;

    setState(() => _isSubmitting = true);

    // In production: call createDebtUseCase here.
    // For now just navigate back.
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      context.go('/lending');
    }
  }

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
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary(brightness), size: 20),
                  onPressed: () => context.go('/lending'),
                ),
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                locale == 'en' ? 'New Contract' : 'Новий контракт',
                style: AppTypography.h1(
                  context,
                  color: AppColors.textPrimary(brightness),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                locale == 'en'
                    ? 'Create a debt record'
                    : 'Створіть запис про борг',
                style: AppTypography.body(
                  context,
                  color: AppColors.textSecondary(brightness),
                ),
              ),
              const SizedBox(height: 32),

              // Form
              SurfaceCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Debtor name
                    CyberTextField(
                      controller: _nameController,
                      label: locale == 'en' ? 'Debtor name' : 'Ім\'я боржника',
                      hint: locale == 'en' ? 'e.g. Максим' : 'напр. Максим',
                      errorText: _nameError,
                      keyboardType: TextInputType.name,
                    ),
                    const SizedBox(height: 20),

                    // Amount
                    CyberTextField(
                      controller: _amountController,
                      label: locale == 'en' ? 'Amount (₴)' : 'Сума (₴)',
                      hint: '0',
                      errorText: _amountError,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^[\d.,]+$')),
                      ],
                      suffixText: '₴',
                    ),
                    const SizedBox(height: 20),

                    // Due date
                    Text(
                      locale == 'en' ? 'Due date' : 'Дата повернення',
                      style: AppTypography.caption(
                        context,
                        color: AppColors.textSecondary(brightness),
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              _dueDate ?? DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (picked != null) setState(() => _dueDate = picked);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.border(brightness)),
                          color: brightness == Brightness.dark
                              ? AppColors.darkSurfaceMuted
                              : AppColors.lightSurfaceMuted,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColors.accent),
                            const SizedBox(width: 10),
                            Text(
                              _dueDate != null
                                  ? '${_dueDate!.day.toString().padLeft(2, '0')}.'
                                      '${_dueDate!.month.toString().padLeft(2, '0')}.'
                                      '${_dueDate!.year}'
                                  : (locale == 'en'
                                      ? 'Select date'
                                      : 'Оберіть дату'),
                              style: AppTypography.body(
                                context,
                                color: _dueDate != null
                                    ? AppColors.textPrimary(brightness)
                                    : AppColors.textTertiary(brightness),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Quick date buttons
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _QuickDateButton(
                          label: '+7 днів',
                          onTap: () => setState(() => _dueDate =
                              DateTime.now().add(const Duration(days: 7))),
                        ),
                        const SizedBox(width: 8),
                        _QuickDateButton(
                          label: '+30 днів',
                          onTap: () => setState(() => _dueDate =
                              DateTime.now().add(const Duration(days: 30))),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Note
                    CyberTextField(
                      controller: _noteController,
                      label: locale == 'en' ? 'Note (optional)' : 'Нотатка (опц.)',
                      hint: locale == 'en' ? 'e.g. for coffee' : 'напр. на каву',
                      maxLines: 2,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Submit button
              AppButton(
                label: locale == 'en' ? 'Create Contract' : 'Створити контракт',
                variant: ButtonVariant.primary,
                isLoading: _isSubmitting,
                onPressed: _submit,
              )
                  .animate(
                    target: _isValid ? 0 : 1,
                  )
                  .shimmer(
                    duration: 600.ms,
                    color: AppColors.accent.withValues(alpha: 0.3),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickDateButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickDateButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Text(
          label,
          style: AppTypography.caption(context, color: AppColors.accent),
        ),
      ),
    );
  }
}
