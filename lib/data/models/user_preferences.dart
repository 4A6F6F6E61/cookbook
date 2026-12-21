class UserPreferences {
  const UserPreferences({
    this.dailyCaloriesGoal = 2200,
    this.dailyProteinGoal = 140,
    this.dailyCarbsGoal = 240,
    this.dailyFatGoal = 70,
    this.preferredUnitSystem = 'metric',
  });

  final int dailyCaloriesGoal;
  final int dailyProteinGoal;
  final int dailyCarbsGoal;
  final int dailyFatGoal;
  final String preferredUnitSystem;

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      dailyCaloriesGoal: (json['daily_calories_goal'] as int?) ?? 2200,
      dailyProteinGoal: (json['daily_protein_goal'] as int?) ?? 140,
      dailyCarbsGoal: (json['daily_carbs_goal'] as int?) ?? 240,
      dailyFatGoal: (json['daily_fat_goal'] as int?) ?? 70,
      preferredUnitSystem:
          (json['preferred_unit_system'] as String?) ?? 'metric',
    );
  }

  Map<String, dynamic> toUpsertJson(String userId) {
    return {
      'user_id': userId,
      'daily_calories_goal': dailyCaloriesGoal,
      'daily_protein_goal': dailyProteinGoal,
      'daily_carbs_goal': dailyCarbsGoal,
      'daily_fat_goal': dailyFatGoal,
      'preferred_unit_system': preferredUnitSystem,
    };
  }

  UserPreferences copyWith({
    int? dailyCaloriesGoal,
    int? dailyProteinGoal,
    int? dailyCarbsGoal,
    int? dailyFatGoal,
    String? preferredUnitSystem,
  }) {
    return UserPreferences(
      dailyCaloriesGoal: dailyCaloriesGoal ?? this.dailyCaloriesGoal,
      dailyProteinGoal: dailyProteinGoal ?? this.dailyProteinGoal,
      dailyCarbsGoal: dailyCarbsGoal ?? this.dailyCarbsGoal,
      dailyFatGoal: dailyFatGoal ?? this.dailyFatGoal,
      preferredUnitSystem: preferredUnitSystem ?? this.preferredUnitSystem,
    );
  }
}
