class RecipeStep {
  const RecipeStep({
    required this.id,
    this.recipeId = '',
    this.position = 0,
    this.title = '',
    required this.instruction,
    this.durationMinutes,
  });

  final String id;
  final String recipeId;
  final int position;
  final String title;
  final String instruction;
  final int? durationMinutes;

  /// Auto-detects a timer from explicit [durationMinutes] or text like "15 minutes" / "10 min".
  int? get detectedTimerMinutes {
    if (durationMinutes != null && durationMinutes! > 0) {
      return durationMinutes;
    }
    final match = RegExp(
      r'(\d+)\s*(?:-\s*\d+\s*)?(?:min(?:ute)?s?)\b',
      caseSensitive: false,
    ).firstMatch(instruction);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  factory RecipeStep.fromJson(Map<String, dynamic> json) {
    return RecipeStep(
      id: json['id'] as String,
      recipeId: (json['recipe_id'] as String?) ?? '',
      position: (json['position'] as int?) ?? 0,
      title: (json['title'] as String?) ?? '',
      instruction: json['instruction'] as String,
      durationMinutes: json['duration_minutes'] as int?,
    );
  }

  Map<String, dynamic> toInsertJson({
    required String recipeId,
    required String userId,
    required int position,
  }) {
    return {
      'recipe_id': recipeId,
      'user_id': userId,
      'position': position,
      'title': title.trim(),
      'instruction': instruction.trim(),
      'duration_minutes': durationMinutes,
    };
  }

  RecipeStep copyWith({
    String? id,
    String? recipeId,
    int? position,
    String? title,
    String? instruction,
    int? durationMinutes,
    bool clearDuration = false,
  }) {
    return RecipeStep(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      position: position ?? this.position,
      title: title ?? this.title,
      instruction: instruction ?? this.instruction,
      durationMinutes:
          clearDuration ? null : (durationMinutes ?? this.durationMinutes),
    );
  }
}
