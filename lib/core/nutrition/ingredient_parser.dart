import '../../data/models/ingredient.dart';

class ParsedIngredientInput {
  const ParsedIngredientInput({
    required this.name,
    this.quantity,
    this.unit = '',
    this.notes = '',
  });

  final String name;
  final double? quantity;
  final String unit;
  final String notes;
}

abstract final class IngredientParser {
  static const Map<String, String> _unitAliases = {
    'g': 'g',
    'gr': 'g',
    'gram': 'g',
    'grams': 'g',
    'kg': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'ml': 'ml',
    'milliliter': 'ml',
    'milliliters': 'ml',
    'millilitre': 'ml',
    'millilitres': 'ml',
    'l': 'l',
    'liter': 'l',
    'liters': 'l',
    'litre': 'l',
    'litres': 'l',
    'tbsp': 'tbsp',
    'tbs': 'tbsp',
    'tablespoon': 'tbsp',
    'tablespoons': 'tbsp',
    'tsp': 'tsp',
    'teaspoon': 'tsp',
    'teaspoons': 'tsp',
    'cup': 'cup',
    'cups': 'cup',
    'oz': 'oz',
    'ounce': 'oz',
    'ounces': 'oz',
    'lb': 'lb',
    'lbs': 'lb',
    'pound': 'lb',
    'pounds': 'lb',
    'pc': 'pcs',
    'pcs': 'pcs',
    'piece': 'pcs',
    'pieces': 'pcs',
    'clove': 'clove',
    'cloves': 'clove',
    'slice': 'slice',
    'slices': 'slice',
    'pinch': 'pinch',
    'pinches': 'pinch',
    'bunch': 'bunch',
    'bunches': 'bunch',
    'can': 'can',
    'cans': 'can',
  };

  static final Map<String, double> _unicodeFractions = {
    '¼': 0.25,
    '½': 0.5,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 0.125,
  };

  /// Parses natural ingredient lines such as:
  /// - "200g chicken breast, diced"
  /// - "1.5 tbsp olive oil"
  /// - "1/2 cup rolled oats"
  /// - "2 cloves garlic (minced)"
  /// - "3 eggs"
  static ParsedIngredientInput parse(String raw) {
    var text = raw.trim();
    if (text.isEmpty) {
      return const ParsedIngredientInput(name: '');
    }

    // Extract notes after comma or inside trailing parentheses
    var notes = '';
    final parenMatch = RegExp(r'\(([^)]+)\)\s*$').firstMatch(text);
    if (parenMatch != null) {
      notes = parenMatch.group(1)!.trim();
      text = text.substring(0, parenMatch.start).trim();
    } else if (text.contains(',')) {
      final idx = text.indexOf(',');
      notes = text.substring(idx + 1).trim();
      text = text.substring(0, idx).trim();
    }

    double? quantity;
    var unit = '';

    // Normalize leading unicode fractions (e.g., "1 ½" or "½")
    for (final entry in _unicodeFractions.entries) {
      if (text.contains(entry.key)) {
        text = text.replaceAll(entry.key, ' ${entry.value} ').trim();
      }
    }

    // Match leading mixed number ("1 1/2"), fraction ("1/2"), or decimal ("200" / "1.5" / "1,5")
    final qtyRegex = RegExp(
      r'^(?:(\d+)\s+(\d+)\s*/\s*(\d+)|(\d+)\s*/\s*(\d+)|(\d+(?:[.,]\d+)?))\s*(.*)$',
    );
    final qtyMatch = qtyRegex.firstMatch(text);
    if (qtyMatch != null) {
      if (qtyMatch.group(1) != null) {
        final whole = double.parse(qtyMatch.group(1)!);
        final numPart = double.parse(qtyMatch.group(2)!);
        final denPart = double.parse(qtyMatch.group(3)!);
        if (denPart != 0) quantity = whole + numPart / denPart;
      } else if (qtyMatch.group(4) != null) {
        final numPart = double.parse(qtyMatch.group(4)!);
        final denPart = double.parse(qtyMatch.group(5)!);
        if (denPart != 0) quantity = numPart / denPart;
      } else if (qtyMatch.group(6) != null) {
        quantity = double.tryParse(qtyMatch.group(6)!.replaceAll(',', '.'));
      }
      text = (qtyMatch.group(7) ?? '').trim();
    }

    // Match unit token at the start of remaining text (supports "200g ..." or "2 tbsp ...")
    if (text.isNotEmpty) {
      final tokenMatch = RegExp(r'^([a-zA-Z]+)\.?(?:\s+(.*))?$').firstMatch(text);
      if (tokenMatch != null) {
        final candidate = tokenMatch.group(1)!.toLowerCase();
        final rest = (tokenMatch.group(2) ?? '').trim();
        final normalizedUnit = _unitAliases[candidate];
        if (normalizedUnit != null && rest.isNotEmpty) {
          unit = normalizedUnit;
          text = rest;
        }
      }
    }

    // Strip leading "of " (e.g. "1 cup of milk" -> "milk")
    if (text.toLowerCase().startsWith('of ')) {
      text = text.substring(3).trim();
    }

    // Default unit for bare countable numbers like "3 eggs"
    if (quantity != null && unit.isEmpty) {
      unit = 'pcs';
    }

    final displayName = text.isEmpty ? raw.trim() : _capitalize(text);
    return ParsedIngredientInput(
      name: displayName,
      quantity: quantity,
      unit: unit,
      notes: notes,
    );
  }

  /// Finds the closest matching [Ingredient] in [catalog] (exact, singular/plural, or prefix).
  static Ingredient? findBestMatch(String query, List<Ingredient> catalog) {
    final normalized = _cleanForMatch(query);
    if (normalized.isEmpty) return null;

    // 1. Exact normalized match
    for (final item in catalog) {
      if (_cleanForMatch(item.name) == normalized) return item;
    }

    // 2. Singularized exact match (e.g., "eggs" -> "egg", "tomatoes" -> "tomato")
    final singular = _singularize(normalized);
    for (final item in catalog) {
      if (_singularize(_cleanForMatch(item.name)) == singular) return item;
    }

    // 3. Base name before parentheses (e.g., "pasta" -> "Pasta (Dry)")
    for (final item in catalog) {
      final base = _cleanForMatch(item.name.split('(').first);
      if (base == normalized || _singularize(base) == singular) {
        return item;
      }
    }

    return null;
  }

  static String _cleanForMatch(String input) {
    return input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _singularize(String word) {
    if (word.endsWith('ies') && word.length > 4) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (word.endsWith('oes') && word.length > 4) {
      return word.substring(0, word.length - 2);
    }
    if (word.endsWith('es') && word.length > 4 && !word.endsWith('ees')) {
      return word.substring(0, word.length - 2);
    }
    if (word.endsWith('s') && word.length > 3 && !word.endsWith('ss')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  static String _capitalize(String input) {
    if (input.isEmpty) return input;
    return input[0].toUpperCase() + input.substring(1);
  }
}
