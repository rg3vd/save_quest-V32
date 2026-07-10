/// F16 — GenerateSeedGoalsUseCase.
///
/// Wraps [SeedDataGenerator] with Riverpod provider. Called from
/// QuickStartScreen when user selects gaming goals to create.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/seed_data_generator.dart';
import '../providers/providers.dart';

class GenerateSeedGoalsUseCase {
  final SeedDataGenerator _generator;

  GenerateSeedGoalsUseCase(this._generator);

  /// Create selected seed goals (or all 8 if none selected).
  Future<SeedGenerationResult> call({
    Set<String>? selectedIds,
    bool seedPriceHistory = true,
  }) {
    return _generator.generateGamingGoals(
      selectedIds: selectedIds,
      seedPriceHistory: seedPriceHistory,
    );
  }

  /// Check if seed goals already exist.
  Future<bool> hasSeedGoals() => _generator.hasSeedGoals();

  /// Delete all seed goals (for settings "reset demo").
  Future<void> deleteAll() => _generator.deleteAllSeedGoals();
}

/// Riverpod provider.
final generateSeedGoalsUseCaseProvider = Provider<GenerateSeedGoalsUseCase>((ref) {
  final db = ref.watch(databaseProvider);
  return GenerateSeedGoalsUseCase(SeedDataGenerator(db));
});
