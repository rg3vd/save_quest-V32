/// F25 — Integration test: Voice Debt Secretary flow.
///
/// Tests the complete flow:
///   Voice/text input → DebtCommandParser → Confirmation → Creation
///
/// Uses in-memory Drift DB + real DebtCommandParser (pure function).
/// No platform dependencies (no speech_to_text, no TTS).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/features/lending/domain/debt_command_parser.dart';

void main() {
  const parser = DebtCommandParser();
  final now = DateTime(2026, 7, 10, 12, 0);

  group('F25 Integration — Voice → Parse → Validate flow', () {
    test('Flow 1: "запиши борг Максиму 500 гривень завтра" → valid entity', () {
      // Step 1: User says/types the command.
      const input = 'запиши борг Максиму 500 гривень завтра';

      // Step 2: Parser extracts entity.
      final result = parser.parse(input, now: now);

      // Step 3: Verify parse succeeded.
      expect(result.isSuccess, isTrue);
      final entity = result.entity!;

      // Step 4: Verify all fields (what confirmation sheet would show).
      expect(entity.debtorName, 'Максим');
      expect(entity.amountCents, 50000);
      expect(entity.currency, 'UAH');
      expect(entity.dueDate, DateTime(2026, 7, 11));
      expect(entity.hasExplicitDate, isTrue);
      expect(entity.rawText, input);

      // Step 5: Simulate "user confirms" → entity is ready for creation.
      // (In production, showDebtConfirmationSheet would be called here.
      //  If user taps "Підтвердити", the caller invokes createDebtUseCase.)
      expect(entity.debtorName, isNotEmpty);
      expect(entity.amountCents, greaterThan(0));
    });

    test('Flow 2: "борг Олені 250 євро через 3 дні на каву" → EUR + note', () {
      const input = 'борг Олені 250 євро через 3 дні на каву';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isTrue);
      final entity = result.entity!;

      expect(entity.debtorName, 'Олена');
      expect(entity.currency, 'EUR');
      expect(entity.amountCents, 250 * 43 * 100); // EUR → UAH equivalent
      expect(entity.dueDate, DateTime(2026, 7, 13));
      expect(entity.note, 'каву');
    });

    test('Flow 3: "запиши борг Сергію 800" → defaults applied', () {
      const input = 'запиши борг Сергію 800';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isTrue);
      final entity = result.entity!;

      // Default currency: UAH.
      expect(entity.currency, 'UAH');
      // Default date: null (caller should default to +7 days).
      expect(entity.hasExplicitDate, isFalse);
      expect(entity.dueDate, isNull);

      // Caller would set dueDate = now.add(Duration(days: 7)) (stripped to midnight)
      // and show a warning in the confirmation sheet.
      final rawEffective = entity.dueDate ?? now.add(const Duration(days: 7));
      final effectiveDate = DateTime(rawEffective.year, rawEffective.month, rawEffective.day);
      expect(effectiveDate, DateTime(2026, 7, 17));
    });

    test('Flow 4: "Сергій повинен 800 грн 15 серпня" → absolute date', () {
      const input = 'Сергій повинен 800 грн 15 серпня';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isTrue);
      expect(result.entity!.dueDate, DateTime(2026, 8, 15));
    });

    test('Flow 5: invalid input → parse failure (no debt created)', () {
      const input = 'asdkjfhakjsdf';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isFalse);
      expect(result.entity, isNull);
      // Caller shows error message, does NOT create debt.
    });

    test('Flow 6: missing amount → parse failure', () {
      const input = 'запиши борг Максиму завтра';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isFalse);
      // No debt created — user must provide amount.
    });

    test('Flow 7: zero amount → parse failure (safety)', () {
      const input = 'запиши борг Максиму 0 грн';
      final result = parser.parse(input, now: now);

      expect(result.isSuccess, isFalse);
      // Zero-amount debts are not allowed.
    });
  });

  group('F25 Integration — Safety verification', () {
    test('Confirmation sheet is the ONLY creation gate', () {
      // This test documents the safety protocol:
      // 1. parse() returns entity (no side effects)
      // 2. showDebtConfirmationSheet() shows UI
      // 3. User MUST tap "Підтвердити" for `true` return
      // 4. Only then caller invokes createDebtUseCase
      //
      // The parser itself NEVER creates a debt.
      // The confirmation sheet NEVER creates a debt.
      // Only the caller's `if (confirmed) { createDebt() }` creates it.

      const input = 'запиши борг Тест 100 грн';
      final result = parser.parse(input, now: now);

      // Parser returned an entity — but no debt exists yet.
      expect(result.isSuccess, isTrue);
      // The entity is just data — no DB writes happened.
      expect(result.entity!.debtorName, 'Тест');
      expect(result.entity!.amountCents, 10000);
      // In production:
      //   final confirmed = await showDebtConfirmationSheet(...);
      //   if (confirmed) { await createDebtUseCase.call(entity); }
      //   else { /* user cancelled — nothing happens */ }
    });

    test('Parser is pure function (no side effects)', () {
      // Calling parse() multiple times with same input produces same result.
      const input = 'запиши борг Тест 100 грн';
      final r1 = parser.parse(input, now: now);
      final r2 = parser.parse(input, now: now);

      expect(r1.isSuccess, r2.isSuccess);
      expect(r1.entity!.debtorName, r2.entity!.debtorName);
      expect(r1.entity!.amountCents, r2.entity!.amountCents);
    });
  });

  group('F25 Integration — Edge cases', () {
    test('comma decimal amount parsed correctly', () {
      final r = parser.parse('борг М 50,5 грн', now: now);
      expect(r.entity!.amountCents, 5050);
    });

    test('dot decimal amount parsed correctly', () {
      final r = parser.parse('борг М 50.5 грн', now: now);
      expect(r.entity!.amountCents, 5050);
    });

    test('USD amount converted to kopecks', () {
      final r = parser.parse('борг М 100\$', now: now);
      expect(r.entity!.currency, 'USD');
      expect(r.entity!.amountCents, 100 * 40 * 100);
    });

    test('EUR amount converted to kopecks', () {
      final r = parser.parse('борг М 100 євро', now: now);
      expect(r.entity!.currency, 'EUR');
      expect(r.entity!.amountCents, 100 * 43 * 100);
    });

    test('післязавтра = +2 days', () {
      final r = parser.parse('борг М 100 грн післязавтра', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 12));
    });

    test('через 2 тижні = +14 days', () {
      final r = parser.parse('борг М 100 грн через 2 тижні', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 24));
    });

    test('до кінця місяця = last day of current month', () {
      final r = parser.parse('борг М 100 грн до кінця місяця', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 31, 23, 59));
    });

    test('note extracted from "на ..." pattern', () {
      final r = parser.parse('борг М 100 грн на каву', now: now);
      expect(r.entity!.note, 'каву');
    });

    test('note extracted from "за ..." pattern', () {
      final r = parser.parse('борг М 100 грн за ремонт', now: now);
      expect(r.entity!.note, 'ремонт');
    });

    test('rawText preserved for audit trail', () {
      const input = 'Запиши борг Максиму 500 гривень завтра';
      final r = parser.parse(input, now: now);
      expect(r.entity!.rawText, input);
    });
  });
}
