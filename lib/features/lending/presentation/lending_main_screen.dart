/// E23 — Lending Main Screen.
///
/// TabBar: Активні | Повершені | Прострочені.
/// List of HoloContractCard. FAB "Додати борг".
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/providers/l10n.dart';
import '../domain/lending_entities.dart';
import 'widgets/holo_contract_card.dart';

// Stub provider — in production this would come from Drift via a
// lending repository. For now we expose an empty list so the UI
// compiles and shows the empty state.
final lendingDebtsProvider = StateProvider<List<DebtCardData>>((ref) => const []);

class LendingMainScreen extends ConsumerStatefulWidget {
  const LendingMainScreen({super.key});

  @override
  ConsumerState<LendingMainScreen> createState() => _LendingMainScreenState();
}

class _LendingMainScreenState extends ConsumerState<LendingMainScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final locale = ref.watch(localeProvider);
    final allDebts = ref.watch(lendingDebtsProvider);

    final active = allDebts.where((d) => d.status == DebtStatus.active).toList();
    final paid = allDebts.where((d) => d.status == DebtStatus.paid).toList();
    final overdue =
        allDebts.where((d) => d.status == DebtStatus.overdue).toList();

    return Scaffold(
      backgroundColor: AppColors.background(brightness),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/lending/create'),
        backgroundColor: AppColors.accent,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          locale == 'en' ? 'Add Debt' : 'Додати борг',
          style: AppTypography.body(context, color: Colors.white)
              .copyWith(fontWeight: FontWeight.w600),
        ),
      ).animate().scale(duration: 300.ms, delay: 400.ms),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textPrimary(brightness), size: 20),
                    onPressed: () => context.go('/dashboard'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    locale == 'en' ? 'Debt Contracts' : 'Боргові контракти',
                    style: AppTypography.h1(
                      context,
                      color: AppColors.textPrimary(brightness),
                    ),
                  ),
                ],
              ),
            ),

            // TabBar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: TabBar(
                controller: _tabController,
                indicatorColor: AppColors.accent,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.accent,
                unselectedLabelColor: AppColors.textTertiary(brightness),
                labelStyle: AppTypography.body(context)
                    .copyWith(fontWeight: FontWeight.w600),
                tabs: [
                  Tab(text: locale == 'en' ? 'Active ($active)' : 'Активні ($active)'),
                  Tab(text: locale == 'en' ? 'Paid ($paid)' : 'Повернені ($paid)'),
                  Tab(text: locale == 'en' ? 'Overdue ($overdue)' : 'Прострочені ($overdue)'),
                ],
              ),
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _DebtList(debts: active),
                  _DebtList(debts: paid),
                  _DebtList(debts: overdue),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DebtList extends ConsumerWidget {
  final List<DebtCardData> debts;

  const _DebtList({required this.debts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;
    final locale = ref.watch(localeProvider);

    if (debts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: AppColors.textTertiary(brightness),
            ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 800.ms).then().scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.05, 1.05),
                  duration: 1200.ms,
                ),
            const SizedBox(height: 16),
            Text(
              locale == 'en'
                  ? 'No active contracts'
                  : 'Немає активних контрактів',
              style: AppTypography.body(
                context,
                color: AppColors.textTertiary(brightness),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 80),
      itemCount: debts.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: HoloContractCard(
            data: debts[index],
            onTap: () => context.go('/lending/${debts[index].id}'),
          ),
        );
      },
    );
  }
}
