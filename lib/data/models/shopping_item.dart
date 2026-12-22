import '../../app/l10n/app_strings.dart';
import 'recipe_ingredient.dart';

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.userId,
    this.ingredientId,
    this.recipeId,
    required this.name,
    this.quantity,
    this.unit = '',
    this.category = 'Other',
    this.isChecked = false,
  });

  final String id;
  final String userId;
  final String? ingredientId;
  final String? recipeId;
  final String name;
  final double? quantity;
  final String unit;
  final String category;
  final bool isChecked;

  String formatQuantity([AppStrings? strings]) {
    if (quantity == null) return '';
    final formatted = RecipeIngredient.formatAmount(quantity!);
    final rawUnit = unit.trim();
    if (rawUnit.isEmpty) return formatted;
    final displayUnit = strings != null ? strings.unitLabel(rawUnit) : rawUnit;
    return '$formatted $displayUnit';
  }

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      ingredientId: json['ingredient_id'] as String?,
      recipeId: json['recipe_id'] as String?,
      name: json['name'] as String,
      quantity: (json['quantity'] as num?)?.toDouble(),
      unit: (json['unit'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'Other',
      isChecked: (json['is_checked'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toInsertJson(String ownerId) {
    return {
      'user_id': ownerId,
      'ingredient_id': ingredientId,
      'recipe_id': recipeId,
      'name': name.trim(),
      'quantity': quantity,
      'unit': unit.trim(),
      'category': category,
      'is_checked': isChecked,
    };
  }

  ShoppingItem copyWith({
    String? id,
    String? userId,
    String? ingredientId,
    String? recipeId,
    String? name,
    double? quantity,
    String? unit,
    String? category,
    bool? isChecked,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      ingredientId: ingredientId ?? this.ingredientId,
      recipeId: recipeId ?? this.recipeId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      category: category ?? this.category,
      isChecked: isChecked ?? this.isChecked,
    );
  }
}
