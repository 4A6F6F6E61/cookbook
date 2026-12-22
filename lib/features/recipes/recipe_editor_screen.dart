import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:una/una.dart';
import 'package:uuid/uuid.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../core/constants/cookbook_constants.dart';
import '../../../core/nutrition/ingredient_parser.dart';
import '../../../core/nutrition/nutrition_calculator.dart';
import '../../../core/widgets/nutrition_summary_card.dart';
import '../../../core/widgets/recipe_image.dart';
import '../../../data/models/ingredient.dart';
import '../../../data/models/recipe.dart';
import '../../../data/models/recipe_ingredient.dart';
import '../../../data/models/recipe_step.dart';
import '../../../data/state/cookbook_store.dart';

class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    required this.store,
    this.initialRecipe,
    super.key,
  });

  final CookbookStore store;
  final Recipe? initialRecipe;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  static const _uuid = Uuid();
  final _formKey = GlobalKey<UnaFormState>();
  final _quickIngredientController = TextEditingController();
  final _newStepTitleController = TextEditingController();
  final _newStepInstructionController = TextEditingController();
  final _imagePicker = ImagePicker();

  late String _title;
  late String _description;
  late String _category;
  late String _cuisine;
  late String _difficulty;
  late int _prepMinutes;
  late int _cookMinutes;
  late int _servings;
  late List<String> _tags;
  late String _notes;

  String? _existingImageUrl;
  String? _existingImagePath;
  Uint8List? _pendingImageBytes;
  String? _pendingImageName;
  bool _removedExistingImage = false;

  late List<RecipeIngredient> _ingredients;
  late List<RecipeStep> _steps;
  int? _newStepMinutes;

  final Set<String> _estimatingRowIds = {};
  bool _saving = false;

  bool get _isEditing => widget.initialRecipe != null;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecipe;
    _title = r?.title ?? '';
    _description = r?.description ?? '';
    _category = r?.category ?? 'Dinner';
    _cuisine = r?.cuisine ?? '';
    _difficulty = r?.difficulty ?? 'medium';
    _prepMinutes = r?.prepTimeMinutes ?? 15;
    _cookMinutes = r?.cookTimeMinutes ?? 20;
    _servings = r?.servings ?? 2;
    _tags = [...(r?.tags ?? const <String>[])];
    _notes = r?.notes ?? '';
    _existingImageUrl = r?.imageUrl;
    _existingImagePath = r?.imagePath;
    _ingredients = [
      for (final item in r?.ingredients ?? const <RecipeIngredient>[])
        item.id.isEmpty ? item.copyWith(id: _uuid.v4()) : item,
    ];
    _steps = [
      for (final step in r?.steps ?? const <RecipeStep>[])
        step.id.isEmpty ? step.copyWith(id: _uuid.v4()) : step,
    ];
  }

  @override
  void dispose() {
    _quickIngredientController.dispose();
    _newStepTitleController.dispose();
    _newStepInstructionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final s = AppStrings.of(context);
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pendingImageBytes = bytes;
        _pendingImageName = picked.name;
        _removedExistingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: Text(
            s.tr('Bild konnte nicht ausgewählt werden', 'Could not pick image'),
          ),
          description: Text(e.toString()),
        ),
      );
    }
  }

  void _clearImage() {
    setState(() {
      _pendingImageBytes = null;
      _pendingImageName = null;
      _removedExistingImage = true;
    });
  }

  void _addQuickIngredient([Ingredient? chosenFromCatalog]) {
    final s = AppStrings.of(context);
    final raw = _quickIngredientController.text.trim();
    if (raw.isEmpty && chosenFromCatalog == null) return;

    if (chosenFromCatalog != null) {
      final parsed = IngredientParser.parse(raw);
      final qty =
          parsed.quantity ?? (chosenFromCatalog.defaultUnit == 'g' ? 100.0 : 1.0);
      final unit =
          parsed.unit.isNotEmpty ? parsed.unit : chosenFromCatalog.defaultUnit;
      setState(() {
        _ingredients.add(
          RecipeIngredient(
            id: _uuid.v4(),
            ingredientId: chosenFromCatalog.id,
            ingredient: chosenFromCatalog,
            name: chosenFromCatalog.localizedName(isGerman: s.isDe),
            quantity: qty,
            unit: unit,
            notes: parsed.notes,
            position: _ingredients.length,
          ),
        );
        _quickIngredientController.clear();
      });
      return;
    }

    final parsed = IngredientParser.parse(raw);
    if (parsed.name.isEmpty) return;
    final matched = IngredientParser.findBestMatch(
      parsed.name,
      widget.store.ingredients,
    );

    setState(() {
      _ingredients.add(
        RecipeIngredient(
          id: _uuid.v4(),
          ingredientId: matched?.id,
          ingredient: matched,
          name: matched?.localizedName(isGerman: s.isDe) ?? parsed.name,
          quantity: parsed.quantity,
          unit: parsed.unit.isNotEmpty
              ? parsed.unit
              : (matched?.defaultUnit ?? ''),
          notes: parsed.notes,
          position: _ingredients.length,
        ),
      );
      _quickIngredientController.clear();
    });
  }

  Future<void> _estimateRowNutrition(int index) async {
    final s = AppStrings.of(context);
    final item = _ingredients[index];
    setState(() => _estimatingRowIds.add(item.id));
    try {
      final result = await widget.store.estimateAndSaveIngredient(
        item.name,
        language: s.languageCode,
      );
      if (!mounted) return;
      setState(() {
        final currentIdx = _ingredients.indexWhere((e) => e.id == item.id);
        if (currentIdx != -1) {
          _ingredients[currentIdx] = _ingredients[currentIdx].copyWith(
            ingredientId: result.ingredient.id,
            ingredient: result.ingredient,
          );
        }
      });
      final localizedName = result.ingredient.localizedName(isGerman: s.isDe);
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.success,
          title: Text(
            s.tr(
              'Nährwerte gefunden für $localizedName',
              'Nutrition matched for $localizedName',
            ),
          ),
          description: Text(
            '${result.ingredient.caloriesPer100g?.round() ?? 0} kcal / 100g (${s.nutritionSourceLabel(result.ingredient.nutritionSource)})',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: Text(
            s.tr(
              '„${item.name}“ konnte nicht geschätzt werden',
              'Could not estimate "${item.name}"',
            ),
          ),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _estimatingRowIds.remove(item.id));
    }
  }

  Future<void> _editIngredientSheet(int index) async {
    final s = AppStrings.of(context);
    final item = _ingredients[index];
    final nameCtrl = TextEditingController(
      text: item.localizedName(isGerman: s.isDe),
    );
    final notesCtrl = TextEditingController(text: item.notes);
    final sectionCtrl = TextEditingController(text: item.section);
    num? qty = item.quantity;
    String unit = item.unit;

    await showUnaSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text(s.tr('Zutat bearbeiten', 'Edit ingredient')),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            UnaButton(
              onPressed: () {
                final nextName = nameCtrl.text.trim();
                if (nextName.isEmpty) return;
                final matched = IngredientParser.findBestMatch(
                  nextName,
                  widget.store.ingredients,
                );
                setState(() {
                  _ingredients[index] = item.copyWith(
                    name: nextName,
                    quantity: qty?.toDouble(),
                    clearQuantity: qty == null,
                    unit: unit,
                    notes: notesCtrl.text.trim(),
                    section: sectionCtrl.text.trim(),
                    ingredientId: matched?.id ?? item.ingredientId,
                    ingredient: matched ?? item.ingredient,
                  );
                });
                Navigator.of(context).pop();
              },
              child: Text(s.update),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaTextField(
                controller: nameCtrl,
                placeholder: Text(s.tr('Name der Zutat', 'Ingredient name')),
              ),
              UnaRow(
                gap: GapSize.sm,
                children: [
                  Expanded(
                    child: UnaNumberField(
                      value: qty,
                      min: 0,
                      max: 10000,
                      step: 1,
                      decimalDigits: 2,
                      semanticLabel: s.tr('Menge', 'Quantity'),
                      onChanged: (v) => setSheetState(() => qty = v),
                    ),
                  ),
                  Expanded(
                    child: UnaSelect<String>(
                      value: CookbookConstants.commonUnits.contains(unit)
                          ? unit
                          : null,
                      placeholder: Text(
                        unit.isEmpty
                            ? s.tr('Einheit', 'Unit')
                            : s.unitLabel(unit),
                      ),
                      onChanged: (v) => setSheetState(() => unit = v ?? ''),
                      options: [
                        for (final u in CookbookConstants.commonUnits)
                          UnaSelectOption(value: u, label: s.unitLabel(u)),
                      ],
                      selectedOptionBuilder: (context, value) =>
                          Text(s.unitLabel(value)),
                    ),
                  ),
                ],
              ),
              UnaTextField(
                controller: notesCtrl,
                placeholder: Text(
                  s.tr(
                    'Hinweis (z. B. fein gewürfelt)',
                    'Prep note (e.g. finely diced)',
                  ),
                ),
              ),
              UnaTextField(
                controller: sectionCtrl,
                placeholder: Text(
                  s.tr(
                    'Abschnitt (optional, z. B. Für die Soße)',
                    'Section (optional, e.g. For the sauce)',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    notesCtrl.dispose();
    sectionCtrl.dispose();
  }

  void _addStep() {
    final instruction = _newStepInstructionController.text.trim();
    if (instruction.isEmpty) return;
    setState(() {
      _steps.add(
        RecipeStep(
          id: _uuid.v4(),
          position: _steps.length,
          title: _newStepTitleController.text.trim(),
          instruction: instruction,
          durationMinutes: _newStepMinutes,
        ),
      );
      _newStepTitleController.clear();
      _newStepInstructionController.clear();
      _newStepMinutes = null;
    });
  }

  Future<void> _editStepSheet(int index) async {
    final s = AppStrings.of(context);
    final step = _steps[index];
    final titleCtrl = TextEditingController(text: step.title);
    final bodyCtrl = TextEditingController(text: step.instruction);
    num? mins = step.durationMinutes;

    await showUnaSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text(
            s.tr('Schritt ${index + 1} bearbeiten', 'Edit step ${index + 1}'),
          ),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            UnaButton(
              onPressed: () {
                final text = bodyCtrl.text.trim();
                if (text.isEmpty) return;
                setState(() {
                  _steps[index] = step.copyWith(
                    title: titleCtrl.text.trim(),
                    instruction: text,
                    durationMinutes: mins?.toInt(),
                    clearDuration: mins == null || mins! <= 0,
                  );
                });
                Navigator.of(context).pop();
              },
              child: Text(s.update),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaTextField(
                controller: titleCtrl,
                placeholder: Text(
                  s.tr('Überschrift (optional)', 'Step heading (optional)'),
                ),
              ),
              UnaTextarea(
                controller: bodyCtrl,
                placeholder: Text(
                  s.tr('Beschreibe diesen Schritt…', 'Describe this step…'),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.tr('Timer (Minuten)', 'Timer (minutes)'),
                    style: UnaTheme.of(context).textTheme.p,
                  ),
                  SizedBox(
                    width: 140,
                    child: UnaNumberField(
                      value: mins,
                      min: 0,
                      max: 600,
                      semanticLabel:
                          s.tr('Timer in Minuten', 'Step timer minutes'),
                      onChanged: (v) => setSheetState(() => mins = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.saveAndValidate()) return;

    final s = AppStrings.of(context);
    final values = form.value;
    final title = (values['title'] as String? ?? '').trim();
    final description = (values['description'] as String? ?? '').trim();
    final cuisine = (values['cuisine'] as String? ?? '').trim();
    final notes = (values['notes'] as String? ?? '').trim();

    setState(() => _saving = true);

    try {
      String? imageUrl = _removedExistingImage ? null : _existingImageUrl;
      String? imagePath = _removedExistingImage ? null : _existingImagePath;

      if (_pendingImageBytes != null) {
        final uploaded = await widget.store.uploadRecipeImage(
          bytes: _pendingImageBytes!,
          fileName: _pendingImageName ?? 'recipe.jpg',
        );
        if (_existingImagePath != null && _existingImagePath!.isNotEmpty) {
          try {
            await widget.store.deleteRecipeImage(_existingImagePath!);
          } catch (_) {}
        }
        imageUrl = uploaded.publicUrl;
        imagePath = uploaded.storagePath;
      } else if (_removedExistingImage &&
          _existingImagePath != null &&
          _existingImagePath!.isNotEmpty) {
        try {
          await widget.store.deleteRecipeImage(_existingImagePath!);
        } catch (_) {}
      }

      final base =
          widget.initialRecipe ?? const Recipe(id: '', userId: '', title: '');

      final draft = base.copyWith(
        title: title,
        description: description,
        category: _category,
        cuisine: cuisine,
        difficulty: _difficulty,
        prepTimeMinutes: _prepMinutes,
        cookTimeMinutes: _cookMinutes,
        servings: _servings,
        imageUrl: imageUrl,
        imagePath: imagePath,
        clearImage: imageUrl == null,
        tags: _tags,
        notes: notes,
      );

      final saved = await widget.store.saveRecipe(
        recipe: draft,
        ingredients: _ingredients,
        steps: _steps,
      );

      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.success,
          title: Text(
            _isEditing
                ? s.tr('Rezept aktualisiert', 'Recipe updated')
                : s.tr('Rezept gespeichert', 'Recipe saved'),
          ),
          description: Text(saved.title),
        ),
      );
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: Text(
            s.tr('Rezept konnte nicht gespeichert werden', 'Could not save recipe'),
          ),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);

    final liveTotal = NutritionCalculator.forIngredients(
      _ingredients,
      catalog: widget.store.ingredients,
    );
    final livePerServing =
        liveTotal.scale(1.0 / (_servings > 0 ? _servings : 1));

    final byId = {for (final i in widget.store.ingredients) i.id: i};
    final byName = NutritionCalculator.buildNameLookup(widget.store.ingredients);

    return UnaScaffold(
      appBar: UnaAppBar(
        title: Text(
          _isEditing
              ? s.tr('Rezept bearbeiten', 'Edit Recipe')
              : s.newRecipe,
        ),
        actions: [
          UnaButton(
            variant: UnaButtonVariant.primary,
            loading: _saving,
            onPressed: _saving ? null : _save,
            child: Text(_isEditing ? s.save : s.publish),
          ),
        ],
      ),
      footer: SafeArea(
        top: false,
        child: UnaPadding.symmetric(
          horizontal: 4,
          vertical: 3,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: UnaRow(
                gap: GapSize.sm,
                children: [
                  UnaButton.outline(
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(s.cancel),
                  ),
                  Expanded(
                    child: UnaButton(
                      expands: true,
                      loading: _saving,
                      leading:
                          const PhosphorIcon(PhosphorIconsRegular.floppyDisk),
                      onPressed: _saving ? null : _save,
                      child: Text(
                        _isEditing ? s.saveChanges : s.saveRecipe,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: UnaPageContainer(
        scrollable: true,
        maxWidth: 880,
        child: UnaForm(
          key: _formKey,
          child: UnaColumn(
            gap: GapSize.xl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaCard(
                title: Text(s.tr('Titelbild', 'Cover Photo')),
                description: Text(
                  s.tr(
                    'Wird direkt im Supabase-Bucket „cookbook-images“ gespeichert.',
                    'Uploaded directly to your Supabase cookbook-images bucket.',
                  ),
                ),
                action: UnaRow(
                  gap: GapSize.xs,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_pendingImageBytes != null ||
                        (!_removedExistingImage &&
                            _existingImageUrl != null &&
                            _existingImageUrl!.isNotEmpty))
                      UnaButton.ghost(
                        size: UnaButtonSize.sm,
                        onPressed: _clearImage,
                        child: Text(s.remove),
                      ),
                    UnaButton.outline(
                      size: UnaButtonSize.sm,
                      leading: const PhosphorIcon(PhosphorIconsRegular.image),
                      onPressed: _pickImage,
                      child: Text(
                        _pendingImageBytes != null ||
                                (!_removedExistingImage &&
                                    _existingImageUrl != null)
                            ? s.tr('Foto ändern', 'Change Photo')
                            : s.tr('Foto hochladen', 'Upload Photo'),
                      ),
                    ),
                  ],
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 8,
                  child: ClipRRect(
                    borderRadius: theme.radii.lg,
                    child: _pendingImageBytes != null
                        ? Image.memory(
                            _pendingImageBytes!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          )
                        : RecipeCoverImage(
                            imageUrl: _removedExistingImage
                                ? null
                                : _existingImageUrl,
                            title: _title.isEmpty
                                ? s.tr('Rezeptvorschau', 'Recipe preview')
                                : _title,
                          ),
                  ),
                ),
              ),

              UnaCard(
                title: Text(s.tr('Rezeptdetails', 'Recipe Details')),
                child: UnaColumn(
                  gap: GapSize.md,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UnaTextFormField(
                      id: 'title',
                      initialValue: _title,
                      label: Text(s.tr('Titel', 'Title')),
                      placeholder: Text(
                        s.tr(
                          'z. B. Zitronen-Kräuter-Lachs aus der Pfanne',
                          'e.g. Lemon Herb Pan-Seared Salmon',
                        ),
                      ),
                      validator: (v) => v.trim().isEmpty
                          ? s.tr(
                              'Bitte gib einen Rezepttitel ein',
                              'Enter a recipe title',
                            )
                          : null,
                    ),
                    UnaTextareaFormField(
                      id: 'description',
                      initialValue: _description,
                      label: Text(
                        s.tr('Kurzbeschreibung', 'Short description'),
                      ),
                      placeholder: Text(
                        s.tr(
                          'Kurze Notiz zu Geschmack, Konsistenz oder Anlass…',
                          'A quick note about flavors, texture, or when to serve it…',
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final categoryField = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.tr('Kategorie', 'Category'),
                              style: theme.textTheme.small,
                            ),
                            const Gap.xs(),
                            UnaSelect<String>(
                              value: _category,
                              onChanged: (v) {
                                if (v != null) setState(() => _category = v);
                              },
                              options: [
                                for (final c
                                    in CookbookConstants.recipeCategories)
                                  UnaSelectOption(
                                    value: c,
                                    label: s.recipeCategory(c),
                                  ),
                              ],
                              selectedOptionBuilder: (context, value) =>
                                  Text(s.recipeCategory(value)),
                            ),
                          ],
                        );
                        final difficultyField = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.tr('Schwierigkeit', 'Difficulty'),
                              style: theme.textTheme.small,
                            ),
                            const Gap.xs(),
                            UnaSegmentedControl<String>(
                              value: _difficulty,
                              onChanged: (v) =>
                                  setState(() => _difficulty = v),
                              segments: [
                                for (final d in CookbookConstants.difficulties)
                                  UnaSegment(
                                    value: d,
                                    label: Text(s.difficultyLabel(d)),
                                  ),
                              ],
                            ),
                          ],
                        );
                        if (constraints.maxWidth < 560) {
                          return UnaColumn(
                            gap: GapSize.md,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [categoryField, difficultyField],
                          );
                        }
                        return UnaRow(
                          gap: GapSize.md,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: categoryField),
                            Expanded(child: difficultyField),
                          ],
                        );
                      },
                    ),
                    UnaTextFormField(
                      id: 'cuisine',
                      initialValue: _cuisine,
                      label: Text(s.tr('Küche (optional)', 'Cuisine (optional)')),
                      placeholder: Text(
                        s.tr(
                          'z. B. Italienisch, Japanisch, Mediterran',
                          'e.g. Italian, Japanese, Mediterranean',
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final prep = _NumberSlot(
                          label: s.tr('Vorbereitung (Min.)', 'Prep (min)'),
                          value: _prepMinutes,
                          min: 0,
                          max: 600,
                          onChanged: (v) => setState(() => _prepMinutes = v),
                        );
                        final cook = _NumberSlot(
                          label: s.tr('Kochzeit (Min.)', 'Cook (min)'),
                          value: _cookMinutes,
                          min: 0,
                          max: 1440,
                          onChanged: (v) => setState(() => _cookMinutes = v),
                        );
                        final serv = _NumberSlot(
                          label: s.servings,
                          value: _servings,
                          min: 1,
                          max: 50,
                          onChanged: (v) => setState(() => _servings = v),
                        );
                        if (constraints.maxWidth < 520) {
                          return UnaColumn(
                            gap: GapSize.sm,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              UnaRow(
                                gap: GapSize.sm,
                                children: [
                                  Expanded(child: prep),
                                  Expanded(child: cook),
                                ],
                              ),
                              serv,
                            ],
                          );
                        }
                        return UnaRow(
                          gap: GapSize.md,
                          children: [
                            Expanded(child: prep),
                            Expanded(child: cook),
                            Expanded(child: serv),
                          ],
                        );
                      },
                    ),
                    UnaColumn(
                      gap: GapSize.xs,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Tags', style: theme.textTheme.small),
                        UnaTagField<String>(
                          values: _tags,
                          placeholder: Text(
                            s.tr(
                              'Tag eingeben und Enter drücken…',
                              'Type a tag and press Enter…',
                            ),
                          ),
                          semanticLabel: s.tr('Rezept-Tags', 'Recipe tags'),
                          labelBuilder: (context, tag) => Text(tag),
                          optionsBuilder: (value) {
                            final q = value.text.trim().toLowerCase();
                            final suggestions = s.suggestedTags;
                            if (q.isEmpty) {
                              return suggestions.where(
                                (t) => !_tags.contains(t),
                              );
                            }
                            return suggestions.where(
                              (t) =>
                                  !_tags.contains(t) &&
                                  t.toLowerCase().contains(q),
                            );
                          },
                          onChanged: (next) => setState(() => _tags = next),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              UnaCard(
                title: Text(s.navIngredients),
                description: Text(
                  s.tr(
                    'Einfach natürlich tippen wie „200g Hähnchenbrust, gewürfelt“ oder „2 EL Olivenöl“. Unbekannte Zutaten lassen sich mit einem Tipp schätzen.',
                    'Type naturally like "200g chicken breast, diced" or pick from the nutrition catalog. Unknown items can be estimated with one tap.',
                  ),
                ),
                child: UnaColumn(
                  gap: GapSize.md,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: UnaAutocomplete<Ingredient>(
                            controller: _quickIngredientController,
                            placeholder: Text(
                              s.tr(
                                'z. B. 200g Lachsfilet, 2 EL Olivenöl, 3 Eier…',
                                'e.g. 200g salmon fillet, 2 tbsp olive oil, 3 eggs…',
                              ),
                            ),
                            clearable: true,
                            optionsBuilder: (value) {
                              final parsed =
                                  IngredientParser.parse(value.text);
                              final q = parsed.name.trim().toLowerCase();
                              if (q.isEmpty) return const [];
                              return widget.store.ingredients
                                  .where((i) => i.matchesQuery(q))
                                  .take(8);
                            },
                            displayStringForOption: (item) =>
                                item.localizedName(isGerman: s.isDe),
                            optionBuilder: (context, item) => Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.localizedName(isGerman: s.isDe),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Gap.sm(),
                                if (item.caloriesPer100g != null)
                                  Text(
                                    '${item.caloriesPer100g!.round()} kcal/100g',
                                    style: theme.textTheme.caption,
                                  ),
                              ],
                            ),
                            onSelected: (item) => _addQuickIngredient(item),
                          ),
                        ),
                        const Gap.sm(),
                        UnaButton(
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.plus),
                          onPressed: () => _addQuickIngredient(),
                          child: Text(s.add),
                        ),
                      ],
                    ),
                    if (_ingredients.isEmpty)
                      UnaEmpty(
                        icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
                        title: Text(
                          s.tr('Noch keine Zutaten', 'No ingredients yet'),
                        ),
                        description: Text(
                          s.tr(
                            'Tippe oben eine Zutat ein — die Nährwerte werden live berechnet.',
                            'Start typing an ingredient above to add it and calculate nutrition live.',
                          ),
                        ),
                      )
                    else
                      UnaReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        onReorder: (from, to) => setState(() {
                          final moved = _ingredients.removeAt(from);
                          _ingredients.insert(to, moved);
                        }),
                        itemSemanticLabel: (i) =>
                            _ingredients[i].localizedName(isGerman: s.isDe),
                        children: [
                          for (var i = 0; i < _ingredients.length; i++)
                            Builder(
                              key: ValueKey(_ingredients[i].id),
                              builder: (context) {
                                final item = _ingredients[i];
                                final resolved =
                                    NutritionCalculator.resolveIngredient(
                                  item,
                                  byId,
                                  byName,
                                );
                                final nutr = NutritionCalculator.forItem(
                                  item,
                                  catalogById: byId,
                                  catalogByName: byName,
                                );
                                final isEstimating =
                                    _estimatingRowIds.contains(item.id);
                                final qtyStr = item.formatQuantity(strings: s);
                                final displayName = item.localizedName(
                                  isGerman: s.isDe,
                                  resolved: resolved,
                                );

                                return UnaListTile(
                                  leading: const UnaReorderableDragHandle(),
                                  title: Text(
                                    qtyStr.isNotEmpty
                                        ? '$qtyStr $displayName'
                                        : displayName,
                                  ),
                                  subtitle: [
                                    if (item.section.isNotEmpty)
                                      '[${item.section}]',
                                    if (item.notes.isNotEmpty) item.notes,
                                    if (nutr != null)
                                      '${nutr.calories.round()} kcal · ${nutr.protein.round()}g P',
                                  ].isNotEmpty
                                      ? Text(
                                          [
                                            if (item.section.isNotEmpty)
                                              '[${item.section}]',
                                            if (item.notes.isNotEmpty)
                                              item.notes,
                                            if (nutr != null)
                                              '${nutr.calories.round()} kcal · ${nutr.protein.round()}g P',
                                          ].join(' · '),
                                        )
                                      : null,
                                  trailing: UnaRow(
                                    gap: GapSize.xs,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (nutr == null)
                                        UnaButton.outline(
                                          size: UnaButtonSize.sm,
                                          loading: isEstimating,
                                          leading: const PhosphorIcon(
                                            PhosphorIconsRegular.sparkle,
                                          ),
                                          onPressed: isEstimating
                                              ? null
                                              : () => _estimateRowNutrition(i),
                                          child: Text(
                                            s.tr('Schätzen', 'Estimate'),
                                          ),
                                        ),
                                      UnaIconButton.ghost(
                                        size: UnaButtonSize.sm,
                                        icon: const PhosphorIcon(
                                          PhosphorIconsRegular.pencilSimple,
                                        ),
                                        semanticLabel:
                                            '${s.edit} $displayName',
                                        onPressed: () =>
                                            _editIngredientSheet(i),
                                      ),
                                      UnaIconButton.ghost(
                                        size: UnaButtonSize.sm,
                                        icon: PhosphorIcon(
                                          PhosphorIconsRegular.trash,
                                          color: scheme.destructive,
                                        ),
                                        semanticLabel:
                                            '${s.remove} $displayName',
                                        onPressed: () => setState(
                                          () => _ingredients.removeAt(i),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                  ],
                ),
              ),

              if (_ingredients.isNotEmpty)
                NutritionSummaryCard(
                  nutrition: livePerServing,
                  title: s.liveNutritionPreview,
                ),

              UnaCard(
                title: Text(s.tr('Zubereitungsschritte', 'Cooking Steps')),
                description: Text(
                  s.tr(
                    'Per Ziehen sortieren. Optionale Timer starten automatisch im Kochmodus.',
                    'Drag to reorder. Optional timers launch automatically in Cook Mode.',
                  ),
                ),
                child: UnaColumn(
                  gap: GapSize.md,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_steps.isNotEmpty)
                      UnaReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        onReorder: (from, to) => setState(() {
                          final moved = _steps.removeAt(from);
                          _steps.insert(to, moved);
                        }),
                        itemSemanticLabel: (i) =>
                            s.tr('Schritt ${i + 1}', 'Step ${i + 1}'),
                        children: [
                          for (var i = 0; i < _steps.length; i++)
                            UnaListTile(
                              key: ValueKey(_steps[i].id),
                              leading: const UnaReorderableDragHandle(),
                              title: Text(
                                _steps[i].title.isNotEmpty
                                    ? '${i + 1}. ${_steps[i].title}'
                                    : s.tr('Schritt ${i + 1}', 'Step ${i + 1}'),
                              ),
                              subtitle: Text(
                                _steps[i].durationMinutes != null &&
                                        _steps[i].durationMinutes! > 0
                                    ? '${_steps[i].instruction} (${_steps[i].durationMinutes} ${s.minShort})'
                                    : _steps[i].instruction,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: UnaRow(
                                gap: GapSize.xs,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  UnaIconButton.ghost(
                                    size: UnaButtonSize.sm,
                                    icon: const PhosphorIcon(
                                      PhosphorIconsRegular.pencilSimple,
                                    ),
                                    semanticLabel: s.tr(
                                      'Schritt ${i + 1} bearbeiten',
                                      'Edit step ${i + 1}',
                                    ),
                                    onPressed: () => _editStepSheet(i),
                                  ),
                                  UnaIconButton.ghost(
                                    size: UnaButtonSize.sm,
                                    icon: PhosphorIcon(
                                      PhosphorIconsRegular.trash,
                                      color: scheme.destructive,
                                    ),
                                    semanticLabel: s.tr(
                                      'Schritt ${i + 1} entfernen',
                                      'Remove step ${i + 1}',
                                    ),
                                    onPressed: () =>
                                        setState(() => _steps.removeAt(i)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    const UnaDivider(margin: EdgeInsets.zero),
                    UnaRow(
                      gap: GapSize.sm,
                      children: [
                        Expanded(
                          child: UnaTextField(
                            controller: _newStepTitleController,
                            placeholder: Text(
                              s.tr(
                                'Schritttitel (optional, z. B. Anbraten)',
                                'Step title (optional, e.g. Sear)',
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 130,
                          child: UnaNumberField(
                            value: _newStepMinutes,
                            min: 0,
                            max: 600,
                            placeholder: Text(s.tr('Timer (M)', 'Timer (m)')),
                            semanticLabel:
                                s.tr('Timer in Minuten', 'Step timer minutes'),
                            onChanged: (v) =>
                                setState(() => _newStepMinutes = v?.toInt()),
                          ),
                        ),
                      ],
                    ),
                    UnaTextarea(
                      controller: _newStepInstructionController,
                      placeholder: Text(
                        s.tr(
                          'Zubereitungsschritt beschreiben…',
                          'Write the cooking instruction…',
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: UnaButton.outline(
                        leading:
                            const PhosphorIcon(PhosphorIconsRegular.plus),
                        onPressed: _addStep,
                        child: Text(s.tr('Schritt hinzufügen', 'Add Step')),
                      ),
                    ),
                  ],
                ),
              ),

              UnaCard(
                title: Text(s.tr('Küchennotizen', 'Chef Notes')),
                child: UnaTextareaFormField(
                  id: 'notes',
                  initialValue: _notes,
                  placeholder: Text(
                    s.tr(
                      'Tipps zur Aufbewahrung, Alternativen oder Beilagen…',
                      'Storage tips, substitutions, or pairing ideas…',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberSlot extends StatelessWidget {
  const _NumberSlot({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return UnaColumn(
      gap: GapSize.xs,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.small),
        UnaNumberField(
          value: value,
          min: min,
          max: max,
          semanticLabel: label,
          onChanged: (v) => onChanged(v?.toInt() ?? min),
        ),
      ],
    );
  }
}
