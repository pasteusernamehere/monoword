import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/orp_calculator.dart';

void main() {
  group('OrpCalculator', () {
    test('short words (1-3 chars) use center character', () {
      expect(OrpCalculator.calculate('I'), 0);
      expect(OrpCalculator.calculate('is'), 1); // or 0, depending on strategy
      expect(OrpCalculator.calculate('the'), 1);
    });
    
    test('medium words (4-7 chars) use slightly left of center', () {
      expect(OrpCalculator.calculate('word'), 2);
      expect(OrpCalculator.calculate('reader'), 3);
      expect(OrpCalculator.calculate('speed'), 2);
    });
    
    test('long words (8+ chars) use approximately 40% from left', () {
      expect(OrpCalculator.calculate('recognition'), 4);
      expect(OrpCalculator.calculate('application'), 4);
      expect(OrpCalculator.calculate('extraordinarily'), 6);
    });
    
    test('handles punctuation without affecting ORP', () {
      // ORP should be based on word length, not including trailing punctuation
      final withPeriod = OrpCalculator.calculate('word.');
      final withoutPeriod = OrpCalculator.calculate('word');
      expect(withPeriod, withoutPeriod);
    });
  });
}
