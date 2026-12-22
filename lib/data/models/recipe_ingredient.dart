import '../../app/l10n/app_strings.dart';
import 'ingredient.dart';

class RecipeIngredient {
  const RecipeIngredient({
    required this.id,
    this.recipeId = '',
    this.ingredientId,
    required this.name,
    this.quantity,
    this.unit = '',
    this.notes = '',
    this.section = '',
    this.position = 0,
    this.ingredient,
  });

  final String id;
  final String recipeId;
  final String? ingredientId;
  final String name;
  final double? quantity;
  final String unit;
  final String notes;
  final String section;
  final int position;
  final Ingredient? ingredient;

  String localizedName({required bool isGerman, Ingredient? resolved}) {
    final ref = ingredient ?? resolved;
    if (ref != null) {
      return ref.localizedName(isGerman: isGerman);
    }
    return name;
  }

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    final linked = json['ingredient'] is Map<String, dynamic>
        ? Ingredient.fromJson(json['ingredient'] as Map<String, dynamic>)
        : null;
    return RecipeIngredient(
      id: json['id'] as String,
      recipeId: (json['recipe_id'] as String?) ?? '',
      ingredientId: json['ingredient_id'] as String?,
      name: json['name'] as String,
      quantity: (json['quantity'] as num?)?.toDouble(),
      unit: (json['unit'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      section: (json['section'] as String?) ?? '',
      position: (json['position'] as int?) ?? 0,
      ingredient: linked,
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
      'ingredient_id': ingredientId,
      'name': name.trim(),
      'quantity': quantity,
      'unit': unit.trim(),
      'notes': notes.trim(),
      'section': section.trim(),
      'position': position,
    };
  }

  RecipeIngredient copyWith({
    String? id,
    String? recipeId,
    String? ingredientId,
    bool clearIngredientId = false,
    String? name,
    double? quantity,
    bool clearQuantity = false,
    String? unit,
    String? notes,
    String? section,
    int? position,
    Ingredient? ingredient,
    bool clearIngredient = false,
  }) {
    return RecipeIngredient(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      ingredientId:
          clearIngredientId ? null : (ingredientId ?? this.ingredientId),
      name: name ?? this.name,
      quantity: clearQuantity ? null : (quantity ?? this.quantity),
      unit: unit ?? this.unit,
      notes: notes ?? this.notes,
      section: section ?? this.section,
      position: position ?? this.position,
      ingredient: clearIngredient ? null : (ingredient ?? this.ingredient),
    );
  }

  String formatQuantity({double scale = 1.0, AppStrings? strings}) {
    if (quantity == null) return '';
    final scaled = quantity! * scale;
    final formatted = formatAmount(scaled);
    final rawUnit = unit.trim();
    if (rawUnit.isEmpty) return formatted;
    final displayUnit = strings != null ? strings.unitLabel(rawUnit) : rawUnit;
    return '$formatted $displayUnit';
  }

  static String formatAmount(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    final frac = value - value.floor();
    final whole = value.floor();
    String? niceFrac;
    if ((frac - 0.25).abs() < 0.04) niceFrac = '¼';
    if ((frac - 0.33).abs() < 0.04) niceFrac = '⅓';
    if ((frac - 0.5).abs() < 0.04) niceFrac = '½';
    if ((frac - 0.67).abs() < 0.04) niceFrac = '⅔';
    if ((frac - 0.75).abs() < 0.04) niceFrac = '¾';
    if (niceFrac != null) {
      return whole == 0 ? niceFrac : '$whole $niceFrac';
    }
    if (value >= 10) return value.toStringAsFixed(1).replaceAll('.0', '');
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
