import '../models/blueprint.dart';
import '../models/soal_input.dart';

/// Menormalisasi dan memvalidasi rumus sesuai SRS bagian 2 dan 5:
/// hanya mendukung bentuk y = x^2 + c dengan c bulat dari -9 sampai 9.
class FormulaMath {
  FormulaMath._();

  /// Menerima variasi penulisan seperti "y = x^2 - 4", "x² − 4", "x²".
  /// Mengembalikan nilai c, atau melempar [ApiException] jika tidak didukung.
  static int parseC(String rawFormula) {
    final normalized = rawFormula
        .replaceAll('²', '^2')
        .replaceAll('−', '-')
        .replaceAll(' ', '')
        .toLowerCase();

    // Buang sisi "y=" bila ada.
    final withoutY = normalized.startsWith('y=')
        ? normalized.substring(2)
        : normalized;

    // Bentuk yang didukung: x^2, x^2+c, x^2-c.
    final match = RegExp(r'^x\^2([+-]\d{1,2})?$').firstMatch(withoutY);
    if (match == null) {
      throw const ApiException(
        code: 'UNSUPPORTED_FORMULA',
        message:
            'Gunakan bentuk y = x² + c dengan c bilangan bulat −9 sampai 9.',
      );
    }

    final cGroup = match.group(1);
    final c = cGroup == null ? 0 : int.parse(cGroup);
    if (c < -9 || c > 9) {
      throw const ApiException(
        code: 'UNSUPPORTED_FORMULA',
        message:
            'Gunakan bentuk y = x² + c dengan c bilangan bulat −9 sampai 9.',
      );
    }
    return c;
  }

  /// Menghitung data matematika deterministik dari nilai c, sesuai SRS 5.
  static MathData computeMathData(int c) {
    const xs = [-2, -1, 0, 1, 2];
    final points = xs.map((x) => [x, x * x + c]).toList();
    return MathData(
      c: c,
      points: points,
      vertex: [0, c],
      symmetryX: 0,
      quiz: QuizData(x: 3, answer: [3, 9 + c]),
    );
  }

  static String substitutionNarration(int c, int x) {
    final operation = c < 0
        ? 'Setelah dikurangi ${c.abs()}'
        : c > 0
        ? 'Setelah ditambah $c'
        : 'Karena tidak ada konstanta tambahan';
    return 'Untuk x = $x, kuadrat nilai x adalah ${x * x}. '
        '$operation, nilai y adalah ${x * x + c}.';
  }

  static String formatFormula(int c) {
    if (c == 0) return 'y = x²';
    final sign = c > 0 ? '+' : '−';
    return 'y = x² $sign ${c.abs()}';
  }
}
