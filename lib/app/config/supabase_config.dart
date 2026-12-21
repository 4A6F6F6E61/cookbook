abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ugeaobcrrhwqmvlpwmpw.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_XYC10qjxJD7ryTFMVUBLUQ_rr6_gPkd',
  );

  static const String schema = 'cookbook';
  static const String recipeImagesBucket = 'cookbook-images';
  static const String estimateNutritionFunction = 'estimate-nutrition';
}
