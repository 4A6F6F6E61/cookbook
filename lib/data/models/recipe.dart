import 'recipe_ingredient.dart';
import 'recipe_step.dart';

class Recipe {
  const Recipe({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.category = 'Dinner',
    this.cuisine = '',
    this.difficulty = 'medium',
    this.prepTimeMinutes = 15,
    this.cookTimeMinutes = 20,
    this.servings = 2,
    this.imageUrl,
    this.imagePath,
    this.tags = const [],
    this.isFavorite = false,
    this.rating,
    this.timesCooked = 0,
    this.lastCookedAt,
    this.sourceUrl,
    this.notes = '',
    this.ingredients = const [],
    this.steps = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String cuisine;
  final String difficulty;
  final int prepTimeMinutes;
  final int cookTimeMinutes;
  final int servings;
  final String? imageUrl;
  final String? imagePath;
  final List<String> tags;
  final bool isFavorite;
  final int? rating;
  final int timesCooked;
  final DateTime? lastCookedAt;
  final String? sourceUrl;
  final String notes;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get totalTimeMinutes => prepTimeMinutes + cookTimeMinutes;

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final rawIngredients = (json['recipe_ingredients'] as List<dynamic>?) ?? [];
    final ingredients = rawIngredients
        .whereType<Map<String, dynamic>>()
        .map(RecipeIngredient.fromJson)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    final rawSteps = (json['recipe_steps'] as List<dynamic>?) ?? [];
    final steps = rawSteps
        .whereType<Map<String, dynamic>>()
        .map(RecipeStep.fromJson)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    return Recipe(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'Dinner',
      cuisine: (json['cuisine'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'medium',
      prepTimeMinutes: (json['prep_time_minutes'] as int?) ?? 15,
      cookTimeMinutes: (json['cook_time_minutes'] as int?) ?? 20,
      servings: (json['servings'] as int?) ?? 2,
      imageUrl: json['image_url'] as String?,
      imagePath: json['image_path'] as String?,
      tags: ((json['tags'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      isFavorite: (json['is_favorite'] as bool?) ?? false,
      rating: json['rating'] as int?,
      timesCooked: (json['times_cooked'] as int?) ?? 0,
      lastCookedAt: json['last_cooked_at'] != null
          ? DateTime.tryParse(json['last_cooked_at'] as String)
          : null,
      sourceUrl: json['source_url'] as String?,
      notes: (json['notes'] as String?) ?? '',
      ingredients: ingredients,
      steps: steps,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toUpsertJson(String ownerId) {
    return {
      'user_id': ownerId,
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'cuisine': cuisine.trim(),
      'difficulty': difficulty,
      'prep_time_minutes': prepTimeMinutes,
      'cook_time_minutes': cookTimeMinutes,
      'servings': servings,
      'image_url': imageUrl,
      'image_path': imagePath,
      'tags': tags,
      'is_favorite': isFavorite,
      'rating': rating,
      'times_cooked': timesCooked,
      'last_cooked_at': lastCookedAt?.toIso8601String(),
      'source_url': sourceUrl?.trim().isEmpty == true ? null : sourceUrl?.trim(),
      'notes': notes.trim(),
    };
  }

  Recipe copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? cuisine,
    String? difficulty,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    int? servings,
    String? imageUrl,
    bool clearImage = false,
    String? imagePath,
    List<String>? tags,
    bool? isFavorite,
    int? rating,
    bool clearRating = false,
    int? timesCooked,
    DateTime? lastCookedAt,
    String? sourceUrl,
    String? notes,
    List<RecipeIngredient>? ingredients,
    List<RecipeStep>? steps,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Recipe(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      cuisine: cuisine ?? this.cuisine,
      difficulty: difficulty ?? this.difficulty,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      servings: servings ?? this.servings,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      tags: tags ?? this.tags,
      isFavorite: isFavorite ?? this.isFavorite,
      rating: clearRating ? null : (rating ?? this.rating),
      timesCooked: timesCooked ?? this.timesCooked,
      lastCookedAt: lastCookedAt ?? this.lastCookedAt,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      notes: notes ?? this.notes,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
