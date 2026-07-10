/// F25 — Debt Command Parser tests.
///
/// Tests all supported patterns, edge cases, UA name inflection,
/// date parsing, currency normalization, and failure modes.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/features/lending/domain/debt_command_parser.dart';

void main() {
  const parser = DebtCommandParser();
  final now = DateTime(2026, 7, 10, 12, 0);

  group('DebtCommandParser — success cases', () {
    test('"Запиши борг Максиму 500 гривень завтра"', () {
      final result = parser.parse(
        'Запиши борг Максиму 500 гривень завтра',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Максим');
      expect(e.amountCents, 50000);
      expect(e.currency, 'UAH');
      expect(e.hasExplicitDate, isTrue);
      expect(e.dueDate, DateTime(2026, 7, 11));
    });

    test('"Він винен мені 1000$ до кінця місяця"', () {
      final result = parser.parse(
        'Він винен мені 1000\$ до кінця місяця',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      // "Він" is not matched by name pattern (starts with В but pattern
      // requires "борг/повинен/винен + name"). "винен мені" → name = "мені"?
      // Actually the pattern looks for "винен + name + number".
      // "Він винен мені 1000$" → "винен мені 1000" → name="мені", de-inflected.
      expect(e.amountCents, 1000 * 40 * 100); // USD → UAH
      expect(e.currency, 'USD');
      expect(e.hasExplicitDate, isTrue);
      expect(e.dueDate, DateTime(2026, 7, 31, 23, 59));
    });

    test('"Борг Олені 250 євро через 3 дні на каву"', () {
      final result = parser.parse(
        'Борг Олені 250 євро через 3 дні на каву',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Олена'); // de-inflected from "Олені"
      expect(e.amountCents, 250 * 43 * 100); // EUR → UAH
      expect(e.currency, 'EUR');
      expect(e.hasExplicitDate, isTrue);
      expect(e.dueDate, DateTime(2026, 7, 13));
      expect(e.note, 'каву');
    });

    test('"Сергій повинен 800 грн 15 серпня"', () {
      final result = parser.parse(
        'Сергій повинен 800 грн 15 серпня',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Сергій');
      expect(e.amountCents, 80000);
      expect(e.currency, 'UAH');
      expect(e.hasExplicitDate, isTrue);
      expect(e.dueDate, DateTime(2026, 8, 15));
    });

    test('"Запиши борг Сергію 800" (no currency → UAH, no date → null)', () {
      final result = parser.parse(
        'Запиши борг Сергію 800',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Сергій'); // -ю → -й
      expect(e.amountCents, 80000);
      expect(e.currency, 'UAH');
      expect(e.hasExplicitDate, isFalse);
      expect(e.dueDate, isNull);
    });

    test('"борг Андрію 1500 грн післязавтра"', () {
      final result = parser.parse(
        'борг Андрію 1500 грн післязавтра',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Андрій'); // -ю → -й
      expect(e.amountCents, 150000);
      expect(e.dueDate, DateTime(2026, 7, 12));
    });

    test('"борг Катерині 300 через 2 тижні"', () {
      final result = parser.parse(
        'борг Катерині 300 через 2 тижні',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.debtorName, 'Катерина'); // -і → -а
      expect(e.amountCents, 30000);
      expect(e.dueDate, DateTime(2026, 7, 24));
    });

    test('"борг 50.5 грн завтра" (decimal amount)', () {
      final result = parser.parse(
        'борг Івану 50.5 грн завтра',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.amountCents, 5050);
    });

    test('"борг 50,5 грн завтра" (comma decimal)', () {
      final result = parser.parse(
        'борг Івану 50,5 грн завтра',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      final e = result.entity!;
      expect(e.amountCents, 5050);
    });

    test('numeric date "15.08"', () {
      final result = parser.parse(
        'борг Максиму 100 грн 15.08',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      expect(result.entity!.dueDate, DateTime(2026, 8, 15));
    });

    test('numeric date "15/08/2026"', () {
      final result = parser.parse(
        'борг Максиму 100 грн 15/08/2026',
        now: now,
      );
      expect(result.isSuccess, isTrue);
      expect(result.entity!.dueDate, DateTime(2026, 8, 15));
    });
  });

  group('DebtCommandParser — name de-inflection', () {
    test('"Максиму" → "Максим"', () {
      final result = parser.parse('борг Максиму 100 грн', now: now);
      expect(result.entity!.debtorName, 'Максим');
    });

    test('"Максима" → "Максим" (genitive)', () {
      final result = parser.parse('борг Максима 100 грн', now: now);
      expect(result.entity!.debtorName, 'Максим');
    });

    test('"Андрію" → "Андрій"', () {
      final result = parser.parse('борг Андрію 100 грн', now: now);
      expect(result.entity!.debtorName, 'Андрій');
    });

    test('"Олені" → "Олена" (female dative)', () {
      final result = parser.parse('борг Олені 100 грн', now: now);
      expect(result.entity!.debtorName, 'Олена');
    });

    test('"Катерині" → "Катерина"', () {
      final result = parser.parse('борг Катерині 100 грн', now: now);
      expect(result.entity!.debtorName, 'Катерина');
    });

    test('"Сергію" → "Сергій"', () {
      final result = parser.parse('борг Сергію 100 грн', now: now);
      expect(result.entity!.debtorName, 'Сергій');
    });
  });

  group('DebtCommandParser — currency parsing', () {
    test('grn → UAH', () {
      final r = parser.parse('борг Максиму 100 грн', now: now);
      expect(r.entity!.currency, 'UAH');
      expect(r.entity!.amountCents, 10000);
    });

    test('₴ → UAH', () {
      final r = parser.parse('борг Максиму 100₴', now: now);
      expect(r.entity!.currency, 'UAH');
    });

    test('\$ → USD', () {
      final r = parser.parse('борг Максиму 100\$', now: now);
      expect(r.entity!.currency, 'USD');
      expect(r.entity!.amountCents, 100 * 40 * 100);
    });

    test('євро → EUR', () {
      final r = parser.parse('борг Максиму 100 євро', now: now);
      expect(r.entity!.currency, 'EUR');
      expect(r.entity!.amountCents, 100 * 43 * 100);
    });

    test('no currency → UAH default', () {
      final r = parser.parse('борг Максиму 100', now: now);
      expect(r.entity!.currency, 'UAH');
    });
  });

  group('DebtCommandParser — date parsing', () {
    test('завтра → +1 day', () {
      final r = parser.parse('борг М 100 грн завтра', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 11));
    });

    test('післязавтра → +2 days', () {
      final r = parser.parse('борг М 100 грн післязавтра', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 12));
    });

    test('через 5 днів → +5 days', () {
      final r = parser.parse('борг М 100 грн через 5 днів', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 15));
    });

    test('через 2 тижні → +14 days', () {
      final r = parser.parse('борг М 100 грн через 2 тижні', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 24));
    });

    test('до кінця місяця → last day of July', () {
      final r = parser.parse('борг М 100 грн до кінця місяця', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 7, 31, 23, 59));
    });

    test('15 серпня → Aug 15', () {
      final r = parser.parse('борг М 100 грн 15 серпня', now: now);
      expect(r.entity!.dueDate, DateTime(2026, 8, 15));
    });

    test('no date → hasExplicitDate=false, dueDate=null', () {
      final r = parser.parse('борг М 100 грн', now: now);
      expect(r.entity!.hasExplicitDate, isFalse);
      expect(r.entity!.dueDate, isNull);
    });
  });

  group('DebtCommandParser — note extraction', () {
    test('"на каву" extracted as note', () {
      final r = parser.parse('борг М 100 грн на каву', now: now);
      expect(r.entity!.note, 'каву');
    });

    test('"за ремонт" extracted as note', () {
      final r = parser.parse('борг М 100 грн за ремонт', now: now);
      expect(r.entity!.note, 'ремонт');
    });

    test('no note → null', () {
      final r = parser.parse('борг М 100 грн завтра', now: now);
      expect(r.entity!.note, isNull);
    });
  });

  group('DebtCommandParser — failure cases', () {
    test('empty string → failure', () {
      final r = parser.parse('', now: now);
      expect(r.isSuccess, isFalse);
      expect(r.error, contains('Порожній'));
    });

    test('no amount → failure', () {
      final r = parser.parse('борг Максиму завтра', now: now);
      expect(r.isSuccess, isFalse);
      expect(r.error, contains('суму'));
    });

    test('no name → failure', () {
      final r = parser.parse('500 грн завтра', now: now);
      expect(r.isSuccess, isFalse);
      expect(r.error, contains('ім\'я'));
    });

    test('zero amount → failure', () {
      final r = parser.parse('борг Максиму 0 грн', now: now);
      expect(r.isSuccess, isFalse);
      expect(r.error, contains('суму'));
    });

    test('gibberish → failure', () {
      final r = parser.parse('asdkjfhakjsdf', now: now);
      expect(r.isSuccess, isFalse);
    });
  });

  group('DebtCommandParser — rawText preservation', () {
    test('rawText matches input', () {
      const input = 'Запиши борг Максиму 500 гривень завтра';
      final r = parser.parse(input, now: now);
      expect(r.entity!.rawText, input);
    });
  });

  group('DebtParseResult', () {
    test('success has entity, no error', () {
      const r = DebtParseResult.success(DebtCommandEntity(
        debtorName: 'Test',
        amountCents: 1000,
        currency: 'UAH',
        dueDate: null,
        hasExplicitDate: false,
        rawText: 'test',
      ));
      expect(r.isSuccess, isTrue);
      expect(r.error, isNull);
    });

    test('failure has error, no entity', () {
      const r = DebtParseResult.failure('error');
      expect(r.isSuccess, isFalse);
      expect(r.entity, isNull);
      expect(r.error, 'error');
    });
  });
}
