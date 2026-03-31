import 'dart:math';

class AIHelper {
  static List<double> embed(String text) {
    text = text.toLowerCase();

    List<double> vec = List.filled(60, 0);

    for (int i = 0; i < text.length; i++) {
      int index = text.codeUnitAt(i) % 60;
      vec[index] += 1;
    }

    return vec;
  }

  static List<double> parse(String s) {
    return s
        .replaceAll('[', '')
        .replaceAll(']', '')
        .split(',')
        .map((e) => double.tryParse(e.trim()) ?? 0)
        .toList();
  }

  static double similarity(List<double> a, List<double> b) {
    double dot = 0, na = 0, nb = 0;

    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }

    return dot / (sqrt(na) * sqrt(nb) + 0.0001);
  }
}