/// Batch 11 — Intent parser tests.
///
/// Pure-function tests for [IntentParser]. No I/O, no mocks.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/intent_parser.dart';

void main() {
  const parser = IntentParser();

  group('IntentParser — AddDepositIntent', () {
    test('"додай 500 на PS5" → AddDepositIntent(500, "PS5")', () {
      final intent = parser.parse('додай 500 на PS5');
      expect(intent, isA<AddDepositIntent>());
      final dep = intent as AddDepositIntent;
      expect(dep.amount, 500);
      expect(dep.goalName, 'ps5');
    });

    test('"додай 500 грн на PS5" strips currency suffix', () {
      final intent = parser.parse('додай 500 грн на PS5');
      expect(intent, isA<AddDepositIntent>());
      final dep = intent as AddDepositIntent;
      expect(dep.amount, 500);
      expect(dep.goalName, 'ps5');
    });

    test('"Додай 1000.50 на Монітор" handles decimals', () {
      final intent = parser.parse('Додай 1000.50 на Монітор');
      expect(intent, isA<AddDepositIntent>());
      final dep = intent as AddDepositIntent;
      expect(dep.amount, 1000.50);
      expect(dep.goalName, 'монітор');
    });

    test('"додай 1000,50 на монітор" handles comma decimals', () {
      final intent = parser.parse('додай 1000,50 на монітор');
      expect(intent, isA<AddDepositIntent>());
      final dep = intent as AddDepositIntent;
      expect(dep.amount, 1000.50);
    });

    test('preserves rawText', () {
      final intent = parser.parse('Додай 500 на PS5');
      expect(intent.rawText, 'Додай 500 на PS5');
    });
  });

  group('IntentParser — PriceForecastIntent', () {
    test('"прогноз ціни PS5" → PriceForecastIntent', () {
      final intent = parser.parse('прогноз ціни PS5');
      expect(intent, isA<PriceForecastIntent>());
      expect((intent as PriceForecastIntent).goalName, 'ps5');
    });

    test('"яка ціна PS5" → PriceForecastIntent (alias)', () {
      final intent = parser.parse('яка ціна PS5');
      expect(intent, isA<PriceForecastIntent>());
    });

    test('"покажи прогноз PS5" → PriceForecastIntent (alias)', () {
      final intent = parser.parse('покажи прогноз PS5');
      expect(intent, isA<PriceForecastIntent>());
    });

    test('"прогноз для монітор" → PriceForecastIntent', () {
      final intent = parser.parse('прогноз для монітор');
      expect(intent, isA<PriceForecastIntent>());
      expect((intent as PriceForecastIntent).goalName, 'монітор');
    });
  });

  group('IntentParser — ReadSavingsIntent', () {
    test('"скільки я накопичив"', () {
      expect(parser.parse('скільки я накопичив'), isA<ReadSavingsIntent>());
    });

    test('"який мій баланс"', () {
      expect(parser.parse('який мій баланс'), isA<ReadSavingsIntent>());
    });

    test('"баланс"', () {
      expect(parser.parse('баланс'), isA<ReadSavingsIntent>());
    });
  });

  group('IntentParser — ReadStreakIntent', () {
    test('"яка моя серія"', () {
      expect(parser.parse('яка моя серія'), isA<ReadStreakIntent>());
    });

    test('"який стрік"', () {
      expect(parser.parse('який стрік'), isA<ReadStreakIntent>());
    });
  });

  group('IntentParser — UpdateGoalTargetIntent', () {
    test('"встанови ціль 25000 на PS5"', () {
      final intent = parser.parse('встанови ціль 25000 на PS5');
      expect(intent, isA<UpdateGoalTargetIntent>());
      final upd = intent as UpdateGoalTargetIntent;
      expect(upd.amount, 25000);
      expect(upd.goalName, 'ps5');
    });
  });

  group('IntentParser — AddPriceIntent', () {
    test('"додай ціну 18500 для PS5"', () {
      final intent = parser.parse('додай ціну 18500 для PS5');
      expect(intent, isA<AddPriceIntent>());
      final price = intent as AddPriceIntent;
      expect(price.price, 18500);
      expect(price.goalName, 'ps5');
      expect(price.storeName, isNull);
    });

    test('"додай ціну 18500 для PS5 розетка" captures store', () {
      final intent = parser.parse('додай ціну 18500 для PS5 розетка');
      expect(intent, isA<AddPriceIntent>());
      final price = intent as AddPriceIntent;
      expect(price.price, 18500);
      expect(price.storeName, 'розетка');
    });
  });

  group('IntentParser — CancelIntent', () {
    test('"скасуй"', () {
      expect(parser.parse('скасуй'), isA<CancelIntent>());
    });

    test('"стоп"', () {
      expect(parser.parse('стоп'), isA<CancelIntent>());
    });

    test('"відміна"', () {
      expect(parser.parse('відміна'), isA<CancelIntent>());
    });
  });

  group('IntentParser — HelpIntent', () {
    test('"допомога"', () {
      expect(parser.parse('допомога'), isA<HelpIntent>());
    });

    test('"що ти вмієш"', () {
      expect(parser.parse('що ти вмієш'), isA<HelpIntent>());
    });
  });

  group('IntentParser — UnknownIntent', () {
    test('empty string → UnknownIntent', () {
      expect(parser.parse(''), isA<UnknownIntent>());
    });

    test('gibberish → UnknownIntent', () {
      expect(parser.parse('asdkjfhaskjdfh'), isA<UnknownIntent>());
    });

    test('preserves rawText for unknown', () {
      final intent = parser.parse('абракадабра');
      expect(intent.rawText, 'абракадабра');
    });
  });

  group('IntentParser — edge cases', () {
    test('case insensitive', () {
      expect(parser.parse('ДОДАЙ 500 НА PS5'), isA<AddDepositIntent>());
      expect(parser.parse('Додай 500 На Ps5'), isA<AddDepositIntent>());
    });

    test('extra spaces collapsed', () {
      expect(parser.parse('додай   500   на   PS5'), isA<AddDepositIntent>());
    });

    test('₴ symbol stripped', () {
      final intent = parser.parse('додай 500₴ на PS5');
      expect(intent, isA<AddDepositIntent>());
      expect((intent as AddDepositIntent).amount, 500);
    });
  });
}
