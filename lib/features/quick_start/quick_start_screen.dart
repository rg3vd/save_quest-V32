/// F16 — Quick Start Screen (E02b).
///
/// Grid-view of gaming seed goals. User selects 1+ goals →
/// taps "Створити мої цілі" → goals are created in Drift.
///
/// Cyberpunk style, touch targets ≥48dp, UA/EN localization.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/data/seed_data_generator.dart';
import '../../core/data/generate_seed_goals_usecase.dart';
import '../../core/providers/l10n.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/surface_card.dart';

class QuickStartScreen extends ConsumerStatefulWidget {
  const QuickStartScreen({super.key});

  @override
  ConsumerState<QuickStartScreen> createState() => _QuickStartScreenState();
}

class _QuickStartScreenState extends ConsumerState<QuickStartScreen> {
  final Set<String> _selectedIds = {};
  bool _isCreating = false;

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedIds.addAll(gamingSeedGoals.map((g) => g.id));
    });
  }

  void _deselectAll() {
    setState(() {
      _selectedIds.clear();
    });
  }

  Future<void> _createGoals() async {
    setState(() => _isCreating = true);
    try {
      final useCase = ref.read(generateSeedGoalsUseCaseProvider);
      await useCase.call(
        selectedIds: _selectedIds,
        seedPriceHistory: true,
      );

      if (mounted) {
        context.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppColors.background(brightness),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new_rounded,
                            color: AppColors.textPrimary(brightness), size: 20),
                        onPressed: () => context.go('/welcome'),
                      ),
                      // Select all / deselect
                      TextButton(
                        onPressed: _selectedIds.length == gamingSeedGoals.length
                            ? _deselectAll
                            : _selectAll,
                        child: Text(
                          _selectedIds.length == gamingSeedGoals.length
                              ? (locale == 'en' ? 'Deselect all' : 'Скинути')
                              : (locale == 'en' ? 'Select all' : 'Вибрати все'),
                          style: AppTypography.body(
                            context,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    locale == 'en' ? 'Quick Start' : 'Швидкий старт',
                    style: AppTypography.h1(
                      context,
                      color: AppColors.textPrimary(brightness),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    locale == 'en'
                        ? 'Choose gaming goals to start saving for'
                        : 'Оберіть ігрові цілі для заощаджень',
                    style: AppTypography.body(
                      context,
                      color: AppColors.textSecondary(brightness),
                    ),
                  ),
                ],
              ),
            ),

            // Grid of seed goals
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.1,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: gamingSeedGoals.length,
                itemBuilder: (context, index) {
                  final seed = gamingSeedGoals[index];
                  final isSelected = _selectedIds.contains(seed.id);
                  return _SeedGoalCard(
                    seed: seed,
                    isSelected: isSelected,
                    onTap: () => _toggleSelection(seed.id),
                  );
                },
              ),
            ),

            // Bottom action bar
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (_selectedIds.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        locale == 'en'
                            ? '${_selectedIds.length} goals selected'
                            : 'Обрано ${_selectedIds.length} цілей',
                        style: AppTypography.caption(
                          context,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  AppButton(
                    label: locale == 'en'
                        ? 'Create my goals'
                        : 'Створити мої цілі',
                    variant: ButtonVariant.primary,
                    isLoading: _isCreating,
                    onPressed: _selectedIds.isEmpty ? null : _createGoals,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _isCreating
                        ? null
                        : () => context.go('/onboarding-a'),
                    child: Text(
                      locale == 'en'
                          ? 'Set up custom goals instead'
                          : 'Налаштувати цілі вручну',
                      style: AppTypography.bodySmall(
                        context,
                        color: AppColors.textTertiary(brightness),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Individual seed goal card in the grid.
class _SeedGoalCard extends StatelessWidget {
  final SeedGoal seed;
  final bool isSelected;
  final VoidCallback onTap;

  const _SeedGoalCard({
    required this.seed,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final color = Color(int.parse('FF${seed.accentColor.substring(1)}', radix: 16));

    return GestureDetector(
      onTap: onTap,
      child: SurfaceCard(
        padding: const EdgeInsets.all(16),
        borderColor: isSelected ? color : null,
        borderWidth: isSelected ? 2 : 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Emoji
            Text(seed.emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            // Name
            Text(
              seed.nameUa,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(
                context,
                color: AppColors.textPrimary(brightness),
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            // Target amount
            Text(
              '${seed.targetUah.toStringAsFixed(0)} ₴',
              style: AppTypography.caption(
                context,
                color: color,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Selection indicator
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? color : Colors.transparent,
                border: Border.all(
                  color: isSelected ? color : AppColors.border(brightness),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
