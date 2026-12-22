class Ingredient {
  const Ingredient({
    required this.id,
    this.userId,
    required this.name,
    this.nameDe,
    required this.category,
    required this.defaultUnit,
    required this.gramsPerUnit,
    this.caloriesPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.fiberPer100g,
    this.nutritionSource = 'user',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? userId;
  final String name;
  final String? nameDe;
  final String category;
  final String defaultUnit;
  final double gramsPerUnit;
  final double? caloriesPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final double? fiberPer100g;
  final String nutritionSource;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isGlobal => userId == null;
  bool get hasNutrition => caloriesPer100g != null;
  String get normalizedName => name.trim().toLowerCase();
  String get normalizedNameDe =>
      (nameDe != null && nameDe!.trim().isNotEmpty ? nameDe! : name)
          .trim()
          .toLowerCase();

  String localizedName({required bool isGerman}) {
    if (isGerman && nameDe != null && nameDe!.trim().isNotEmpty) {
      return nameDe!.trim();
    }
    return name;
  }

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        (nameDe?.toLowerCase().contains(q) ?? false) ||
        category.toLowerCase().contains(q);
  }

  String get sourceLabel => switch (nutritionSource) {
        'usda_seed' => 'USDA',
        'ai_estimated' => 'AI Est.',
        'open_food_facts' => 'OpenFoodFacts',
        _ => 'Custom',
      };

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      name: json['name'] as String,
      nameDe: json['name_de'] as String?,
      category: (json['category'] as String?) ?? 'Other',
      defaultUnit: (json['default_unit'] as String?) ?? 'g',
      gramsPerUnit: (json['grams_per_unit'] as num?)?.toDouble() ?? 100.0,
      caloriesPer100g: (json['calories_per_100g'] as num?)?.toDouble(),
      proteinPer100g: (json['protein_per_100g'] as num?)?.toDouble(),
      carbsPer100g: (json['carbs_per_100g'] as num?)?.toDouble(),
      fatPer100g: (json['fat_per_100g'] as num?)?.toDouble(),
      fiberPer100g: (json['fiber_per_100g'] as num?)?.toDouble(),
      nutritionSource: (json['nutrition_source'] as String?) ?? 'user',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toInsertJson(String ownerId) {
    return {
      'user_id': ownerId,
      'name': name.trim(),
      'name_de': nameDe?.trim().isEmpty == true ? null : nameDe?.trim(),
      'category': category,
      'default_unit': defaultUnit,
      'grams_per_unit': gramsPerUnit,
      'calories_per_100g': caloriesPer100g,
      'protein_per_100g': proteinPer100g,
      'carbs_per_100g': carbsPer100g,
      'fat_per_100g': fatPer100g,
      'fiber_per_100g': fiberPer100g,
      'nutrition_source': nutritionSource,
    };
  }

  Ingredient copyWith({
    String? id,
    String? userId,
    String? name,
    String? nameDe,
    String? category,
    String? defaultUnit,
    double? gramsPerUnit,
    double? caloriesPer100g,
    double? proteinPer100g,
    double? carbsPer100g,
    double? fatPer100g,
    double? fiberPer100g,
    String? nutritionSource,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Ingredient(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      nameDe: nameDe ?? this.nameDe,
      category: category ?? this.category,
      defaultUnit: defaultUnit ?? this.defaultUnit,
      gramsPerUnit: gramsPerUnit ?? this.gramsPerUnit,
      caloriesPer100g: caloriesPer100g ?? this.caloriesPer100g,
      proteinPer100g: proteinPer100g ?? this.proteinPer100g,
      carbsPer100g: carbsPer100g ?? this.carbsPer100g,
      fatPer100g: fatPer100g ?? this.fatPer100g,
      fiberPer100g: fiberPer100g ?? this.fiberPer100g,
      nutritionSource: nutritionSource ?? this.nutritionSource,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
