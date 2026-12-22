import 'package:flutter_test/flutter_test.dart';
import 'package:sigmath/models/soal_input.dart';
import 'package:sigmath/services/formula_math.dart';

void main() {
  test('Rumus dan data matematika sesuai batas MVP', () {
    for (final c in [-9, -4, 0, 3, 9]) {
      expect(FormulaMath.parseC(FormulaMath.formatFormula(c)), c);
      final data = FormulaMath.computeMathData(c);
      expect(data.vertex, [0, c]);
      expect(data.quiz.answer, [3, 9 + c]);
      for (final point in data.points) {
        expect(point[1], point[0] * point[0] + c);
      }
    }
  });

  test('Rumus di luar cakupan ditolak', () {
    for (final formula in ['y = 2x² + 1', 'y = x² + x', 'y = x² + 10']) {
      expect(() => FormulaMath.parseC(formula), throwsA(isA<ApiException>()));
    }
  });
}
