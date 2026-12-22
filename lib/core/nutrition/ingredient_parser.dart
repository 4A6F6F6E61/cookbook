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
    // Metric & English
    'g': 'g',
    'gr': 'g',
    'gram': 'g',
    'grams': 'g',
    'gramm': 'g',
    'kg': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'kilogramm': 'kg',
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
    'el': 'tbsp',
    'esslöffel': 'tbsp',
    'essloeffel': 'tbsp',
    'tsp': 'tsp',
    'teaspoon': 'tsp',
    'teaspoons': 'tsp',
    'tl': 'tsp',
    'teelöffel': 'tsp',
    'teeloeffel': 'tsp',
    'cup': 'cup',
    'cups': 'cup',
    'tasse': 'cup',
    'tassen': 'cup',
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
    'stk': 'pcs',
    'stück': 'pcs',
    'stueck': 'pcs',
    'clove': 'clove',
    'cloves': 'clove',
    'zehe': 'clove',
    'zehen': 'clove',
    'slice': 'slice',
    'slices': 'slice',
    'scheibe': 'slice',
    'scheiben': 'slice',
    'pinch': 'pinch',
    'pinches': 'pinch',
    'prise': 'pinch',
    'prisen': 'pinch',
    'bunch': 'bunch',
    'bunches': 'bunch',
    'bund': 'bunch',
    'can': 'can',
    'cans': 'can',
    'dose': 'can',
    'dosen': 'can',
  };

  static final Map<String, double> _unicodeFractions = {
    '¼': 0.25,
    '½': 0.5,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 0.125,
  };

  /// Parses natural German or English ingredient lines such as:
  /// - "200g Hähnchenbrust, gewürfelt" / "200g chicken breast, diced"
  /// - "2 EL Olivenöl" / "1.5 tbsp olive oil"
  /// - "2 Zehen Knoblauch (gehackt)" / "2 cloves garlic (minced)"
  /// - "3 Eier" / "3 eggs"
  static ParsedIngredientInput parse(String raw) {
    var text = raw.trim();
    if (text.isEmpty) {
      return const ParsedIngredientInput(name: '');
    }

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

    for (final entry in _unicodeFractions.entries) {
      if (text.contains(entry.key)) {
        text = text.replaceAll(entry.key, ' ${entry.value} ').trim();
      }
    }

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

    if (text.isNotEmpty) {
      final tokenMatch =
          RegExp(r'^([a-zA-ZäöüÄÖÜß]+)\.?(?:\s+(.*))?$').firstMatch(text);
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

    final lower = text.toLowerCase();
    if (lower.startsWith('of ')) {
      text = text.substring(3).trim();
    } else if (lower.startsWith('von ')) {
      text = text.substring(4).trim();
    }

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

  /// Finds the closest matching [Ingredient] in [catalog] across English and German names.
  static Ingredient? findBestMatch(String query, List<Ingredient> catalog) {
    final normalized = _cleanForMatch(query);
    if (normalized.isEmpty) return null;

    final singular = _singularize(normalized);

    bool matchesCandidate(String candidateRaw) {
      final candidate = _cleanForMatch(candidateRaw);
      if (candidate == normalized) return true;
      if (_singularize(candidate) == singular) return true;
      final base = _cleanForMatch(candidateRaw.split('(').first);
      if (base == normalized || _singularize(base) == singular) return true;
      return false;
    }

    // 1. Exact match on either EN or DE name
    for (final item in catalog) {
      if (_cleanForMatch(item.name) == normalized ||
          (item.nameDe != null && _cleanForMatch(item.nameDe!) == normalized)) {
        return item;
      }
    }

    // 2. Singularized or parenthetical-stripped match on EN or DE
    for (final item in catalog) {
      if (matchesCandidate(item.name) ||
          (item.nameDe != null && matchesCandidate(item.nameDe!))) {
        return item;
      }
    }

    return null;
  }

  static String _cleanForMatch(String input) {
    return input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _singularize(String word) {
    // Common German culinary plurals
    const irregular = {
      'eier': 'ei',
      'äpfel': 'apfel',
      'kartoffeln': 'kartoffel',
      'zwiebeln': 'zwiebel',
      'tomaten': 'tomate',
      'karotten': 'karotte',
      'möhren': 'karotte',
      'möhre': 'karotte',
      'gurken': 'gurke',
      'zitronen': 'zitrone',
      'limetten': 'limette',
      'bananen': 'banane',
      'auberginen': 'aubergine',
      'frühlingszwiebeln': 'frühlingszwiebel',
      'süßkartoffeln': 'süßkartoffel',
      'avocados': 'avocado',
      'erdbeeren': 'erdbeeren',
      'blaubeeren': 'blaubeeren',
      'heidelbeeren': 'blaubeeren',
      'nudeln': 'nudeln',
    };
    if (irregular.containsKey(word)) return irregular[word]!;

    // English plurals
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
