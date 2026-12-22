// Model data blueprint sesuai kontrak API Sigmath.
// Digunakan oleh layanan simulasi dan layanan HTTP.

class QuizData {
  const QuizData({required this.x, required this.answer});

  final int x;
  final List<int> answer; // [x, y]

  factory QuizData.fromJson(Map<String, dynamic> json) {
    return QuizData(
      x: json['x'] as int,
      answer: (json['answer'] as List).map((e) => e as int).toList(),
    );
  }

  Map<String, dynamic> toJson() => {'x': x, 'answer': answer};
}

class MathData {
  const MathData({
    required this.c,
    this.exampleX = 1,
    required this.points,
    required this.vertex,
    required this.symmetryX,
    required this.quiz,
  });

  final int c;
  final int exampleX;
  int get exampleY => exampleX * exampleX + c;

  MathData withExample(int x) => MathData(
    c: c,
    exampleX: x,
    points: points,
    vertex: vertex,
    symmetryX: symmetryX,
    quiz: quiz,
  );

  final List<List<int>> points;
  final List<int> vertex;
  final int symmetryX;
  final QuizData quiz;

  factory MathData.fromJson(Map<String, dynamic> json) {
    return MathData(
      c: json['c'] as int,
      exampleX: json['example_x'] as int? ?? 1,
      points: (json['points'] as List)
          .map((p) => (p as List).map((e) => e as int).toList())
          .toList(),
      vertex: (json['vertex'] as List).map((e) => e as int).toList(),
      symmetryX: json['symmetry_x'] as int,
      quiz: QuizData.fromJson(json['quiz'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
    'c': c,
    'example_x': exampleX,
    'points': points,
    'vertex': vertex,
    'symmetry_x': symmetryX,
    'quiz': quiz.toJson(),
  };
}

class BlueprintScene {
  BlueprintScene({
    required this.id,
    required this.narration,
    required this.screenText,
  });

  final String id;
  String narration;
  String screenText;

  factory BlueprintScene.fromJson(Map<String, dynamic> json) {
    return BlueprintScene(
      id: json['id'] as String,
      narration: json['narration'] as String,
      screenText: json['screen_text'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'narration': narration,
    'screen_text': screenText,
  };

  BlueprintScene copyWith({String? narration, String? screenText}) {
    return BlueprintScene(
      id: id,
      narration: narration ?? this.narration,
      screenText: screenText ?? this.screenText,
    );
  }
}

class Blueprint {
  const Blueprint({
    required this.id,
    required this.revision,
    required this.formula,
    required this.objective,
    required this.math,
    required this.scenes,
  });

  final String id;
  final int revision;
  final String formula;
  final String objective;
  final MathData math;
  final List<BlueprintScene> scenes;

  factory Blueprint.fromJson(Map<String, dynamic> json) {
    return Blueprint(
      id: json['id'] as String,
      revision: json['revision'] as int,
      formula: json['formula'] as String,
      objective: json['objective'] as String,
      math: MathData.fromJson(json['math'] as Map<String, dynamic>),
      scenes: (json['scenes'] as List)
          .map((s) => BlueprintScene.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  Blueprint copyWith({
    int? revision,
    MathData? math,
    List<BlueprintScene>? scenes,
  }) {
    return Blueprint(
      id: id,
      revision: revision ?? this.revision,
      formula: formula,
      objective: objective,
      math: math ?? this.math,
      scenes: scenes ?? this.scenes,
    );
  }
}
