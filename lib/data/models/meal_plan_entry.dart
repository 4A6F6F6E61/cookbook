class MealPlanEntry {
  const MealPlanEntry({
    required this.id,
    required this.userId,
    required this.recipeId,
    required this.plannedDate,
    this.mealType = 'dinner',
    this.servings = 2,
    this.notes = '',
  });

  final String id;
  final String userId;
  final String recipeId;
  final DateTime plannedDate;
  final String mealType;
  final int servings;
  final String notes;

  String get dateKey =>
      '${plannedDate.year.toString().padLeft(4, '0')}-${plannedDate.month.toString().padLeft(2, '0')}-${plannedDate.day.toString().padLeft(2, '0')}';

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    final parsed = DateTime.parse(json['planned_date'] as String);
    return MealPlanEntry(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      recipeId: json['recipe_id'] as String,
      plannedDate: DateTime(parsed.year, parsed.month, parsed.day),
      mealType: (json['meal_type'] as String?) ?? 'dinner',
      servings: (json['servings'] as int?) ?? 2,
      notes: (json['notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toInsertJson(String ownerId) {
    return {
      'user_id': ownerId,
      'recipe_id': recipeId,
      'planned_date': dateKey,
      'meal_type': mealType,
      'servings': servings,
      'notes': notes.trim(),
    };
  }
}
