import 'package:flutter/foundation.dart';
import '../models/cooked_dish.dart';
import '../models/food_category.dart';
import '../models/food_category_sort_preset.dart';
import '../models/recipe.dart';
import '../models/saved_food.dart';
import '../models/vessel.dart';
import '../services/storage_service.dart';
import '../utils/change_queue.dart';
import '../utils/name_order.dart';

/// The lists of the food picker that can be folded. Stored by name.
enum FoodList { recent, frequent }

/// Owns the food library: saved foods, their categories, recipes, the dishes
/// cooked from them and the vessels they are weighed in.
/// Persisted separately from the daily nutrition state so library edits
/// don't rebuild dashboard listeners.
class FoodLibraryProvider extends ChangeNotifier {
  final StorageService _storage;

  FoodLibraryProvider({StorageService? storage})
    : _storage = storage ?? StorageService();

  /// Every change runs in here: it writes the new lists first and shows them
  /// only then. One that cannot be written throws and leaves nothing behind.
  final _changes = ChangeQueue();

  bool _isLoading = true;
  List<SavedFood> _foods = [];
  List<FoodCategory> _categories = [];
  List<Recipe> _recipes = [];
  List<CookedDish> _dishes = [];
  List<Vessel> _vessels = [];
  Set<String> _collapsedLists = {};
  List<FoodCategorySortPreset> _categorySortPresets = [];
  FoodCategorySortSelection _categorySortSelection =
      const FoodCategorySortSelection();

  bool get isLoading => _isLoading;
  List<SavedFood> get savedFoods => List.unmodifiable(_foods);
  List<Recipe> get recipes => List.unmodifiable(_recipes);

  /// Newest first.
  List<CookedDish> get dishes => List.unmodifiable(_dishes);
  List<Vessel> get vessels => List.unmodifiable(_vessels);
  List<FoodCategorySortPreset> get categorySortPresets =>
      List.unmodifiable(_categorySortPresets);
  FoodCategorySortSelection get categorySortSelection => _categorySortSelection;

  List<FoodCategory> get categories {
    final sorted = [..._categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return List.unmodifiable(sorted);
  }

  List<FoodCategory> sortedCategories(
    String Function(FoodCategory category) displayName, {
    String languageCode = 'en',
  }) {
    final sorted = [..._categories];
    switch (_categorySortSelection.mode) {
      case FoodCategorySortMode.manual:
        sorted.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      case FoodCategorySortMode.alphabetical:
        sorted.sort(
          (a, b) => compareNames(displayName(a), displayName(b), languageCode),
        );
      case FoodCategorySortMode.newest:
        sorted.sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));
      case FoodCategorySortMode.oldest:
        sorted.sort((a, b) => a.createdAtMillis.compareTo(b.createdAtMillis));
      case FoodCategorySortMode.preset:
        final preset = _presetById(_categorySortSelection.presetId);
        if (preset == null) {
          sorted.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          break;
        }
        final positions = <String, int>{
          for (var i = 0; i < preset.categoryIds.length; i++)
            preset.categoryIds[i]: i,
        };
        sorted.sort((a, b) {
          final aIndex = positions[a.id] ?? preset.categoryIds.length;
          final bIndex = positions[b.id] ?? preset.categoryIds.length;
          final order = aIndex.compareTo(bIndex);
          return order != 0 ? order : a.sortOrder.compareTo(b.sortOrder);
        });
    }
    return List.unmodifiable(sorted);
  }

  Future<void> init() async {
    await _storage.ensureInitialized();
    // Own growable copies — never mutate lists handed out by storage.
    _foods = List.of(await _storage.loadSavedFoods());

    // Seed default categories only on true first run (key never written).
    final storedCategories = await _storage.loadFoodCategories();
    if (storedCategories == null) {
      _categories = FoodCategory.defaults();
      await _tryToStore(() => _storage.saveFoodCategories(_categories));
    } else {
      _categories = List.of(storedCategories);
    }
    _categorySortPresets = List.of(
      await _storage.loadFoodCategorySortPresets(),
    );
    _categorySortSelection = await _storage.loadFoodCategorySortSelection();
    if (_categorySortSelection.mode == FoodCategorySortMode.preset &&
        _presetById(_categorySortSelection.presetId) == null) {
      _categorySortSelection = const FoodCategorySortSelection();
      await _tryToStore(
        () => _storage.saveFoodCategorySortSelection(_categorySortSelection),
      );
    }

    _recipes = List.of(await _storage.loadRecipes());
    _dishes = await _storage.loadCookedDishes();
    _vessels = await _storage.loadVessels();
    _collapsedLists = _storage.loadCollapsedFoodLists().toSet();
    await _migrateLegacyFavorites();
    _isLoading = false;
    notifyListeners();
  }

  /// For defaults filled in while loading: the app opens without them stored,
  /// and fills them in again the next time.
  static Future<void> _tryToStore(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {}
  }

  /// Converts pre-library favorites (`List<Meal>` under 'favorite_meals') into
  /// SavedFoods in the "General" bucket. Idempotent: keyed off the legacy
  /// key's presence, which is cleared after a successful save. Re-importing
  /// an old backup rewrites the legacy key, so the next init re-migrates.
  Future<void> _migrateLegacyFavorites() async {
    final legacy = await _storage.loadFavoriteMeals();
    if (legacy.isEmpty) return;
    final existingIds = _foods.map((f) => f.id).toSet();
    for (final meal in legacy) {
      if (existingIds.contains(meal.id)) continue;
      _foods.add(
        SavedFood(
          id: meal.id,
          name: meal.name,
          calories: meal.calories,
          protein: meal.protein,
          carbs: meal.carbs,
          fat: meal.fat,
          barcode: meal.barcode,
          extraNutrients: meal.extraNutrients,
          categoryId: null,
          createdAt: meal.timestamp,
        ),
      );
    }
    await _storage.saveSavedFoods(_foods);
    await _storage.clearLegacyFavorites();
  }

  // ── Saved foods ───────────────────────────────

  /// The foods of a category; null is "General". Foods whose category no longer
  /// exists count as General, or they could not be reached at all.
  List<SavedFood> foodsInCategory(String? categoryId) {
    if (categoryId != null) {
      return _foods.where((f) => f.categoryId == categoryId).toList();
    }
    final known = {for (final c in _categories) c.id};
    return _foods.where((f) => !known.contains(f.categoryId)).toList();
  }

  SavedFood? savedFoodByBarcode(String barcode) {
    for (final f in _foods) {
      if (f.barcode == barcode) return f;
    }
    return null;
  }

  /// The saved food that [food] would replace, or null when there is none or
  /// its values stay the same.
  SavedFood? foodReplacedBy(SavedFood food) {
    final existing = _sameName(food.name);
    if (existing == null) return null;
    return _sameValues(existing, _merged(existing, food)) ? null : existing;
  }

  SavedFood? _sameName(String name) {
    for (final f in _foods) {
      if (f.name.toLowerCase() == name.toLowerCase()) return f;
    }
    return null;
  }

  /// What is stored when [food] replaces [existing]. It keeps the stored id and
  /// createdAt, so that recipe provenance links stay valid.
  static SavedFood _merged(SavedFood existing, SavedFood food) => SavedFood(
    id: existing.id,
    name: food.name,
    calories: food.calories,
    protein: food.protein,
    carbs: food.carbs,
    fat: food.fat,
    barcode: food.barcode?.isNotEmpty == true ? food.barcode : existing.barcode,
    extraNutrients: food.extraNutrients,
    // Not the old one: the new values may be for another serving.
    servingGrams: food.servingGrams,
    categoryId: food.categoryId ?? existing.categoryId,
    createdAt: existing.createdAt,
  );

  static bool _sameValues(SavedFood a, SavedFood b) {
    // One serving is worked out from the totals, which is not exact.
    bool same(double? x, double? y) =>
        x == null || y == null ? x == y : (x - y).abs() < 1e-6;
    return same(a.calories, b.calories) &&
        same(a.protein, b.protein) &&
        same(a.carbs, b.carbs) &&
        same(a.fat, b.fat) &&
        same(a.servingGrams, b.servingGrams) &&
        a.barcode == b.barcode &&
        a.categoryId == b.categoryId &&
        {...a.extraNutrients.keys, ...b.extraNutrients.keys}.every(
          (k) => same(a.extraNutrients[k] ?? 0, b.extraNutrients[k] ?? 0),
        );
  }

  /// A food with the same name (ignoring case) is replaced instead of getting
  /// a near-identical sibling. Ask first, see [foodReplacedBy].
  Future<void> addSavedFood(SavedFood food) => _changes.run(() {
    final existing = _sameName(food.name);
    return _store(
      foods: existing == null
          ? [..._foods, food]
          : [
              for (final f in _foods)
                identical(f, existing) ? _merged(existing, food) : f,
            ],
    );
  });

  /// Stores the given lists together and shows them, or throws with nothing
  /// changed. Only for use inside [_changes].
  Future<void> _store({
    List<SavedFood>? foods,
    List<FoodCategory>? categories,
    List<FoodCategorySortPreset>? presets,
    FoodCategorySortSelection? selection,
  }) async {
    await _storage.saveLibrary(
      foods: foods,
      categories: categories,
      presets: presets,
      selection: selection,
    );
    _foods = foods ?? _foods;
    _categories = categories ?? _categories;
    _categorySortPresets = presets ?? _categorySortPresets;
    _categorySortSelection = selection ?? _categorySortSelection;
    notifyListeners();
  }

  Future<void> updateSavedFood(SavedFood food) => _changes.run(() async {
    if (!_foods.any((f) => f.id == food.id)) return;
    await _store(foods: [for (final f in _foods) f.id == food.id ? food : f]);
  });

  Future<void> deleteSavedFood(String id) => _changes.run(
    () => _store(
      foods: [
        for (final f in _foods)
          if (f.id != id) f,
      ],
    ),
  );

  // ── Categories ────────────────────────────────

  Future<void> addCategory(String name) => _changes.run(() {
    final nextOrder = _categories.isEmpty
        ? 0
        : _categories.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) +
              1;
    final now = DateTime.now().millisecondsSinceEpoch;
    return _store(
      categories: [
        ..._categories,
        FoodCategory(
          id: 'cat_$now',
          name: name,
          sortOrder: nextOrder,
          createdAtMillis: now,
        ),
      ],
    );
  });

  Future<void> renameCategory(String id, String name) => _changes.run(() async {
    if (!_categories.any((c) => c.id == id)) return;
    await _store(
      categories: [
        for (final c in _categories) c.id == id ? c.copyWith(name: name) : c,
      ],
    );
  });

  /// Deletes a category; its foods fall back to the "General" bucket.
  Future<void> deleteCategory(String id) => _changes.run(
    () => _store(
      foods: _foods.any((f) => f.categoryId == id)
          ? [
              for (final f in _foods)
                f.categoryId == id ? f.copyWith(categoryId: null) : f,
            ]
          : null,
      categories: [
        for (final c in _categories)
          if (c.id != id) c,
      ],
      presets: [
        for (final p in _categorySortPresets)
          FoodCategorySortPreset(
            id: p.id,
            name: p.name,
            categoryIds: p.categoryIds.where((item) => item != id).toList(),
          ),
      ],
    ),
  );

  FoodCategorySortPreset? _presetById(String? id) {
    if (id == null) return null;
    for (final preset in _categorySortPresets) {
      if (preset.id == id) return preset;
    }
    return null;
  }

  Future<void> selectCategorySort(FoodCategorySortSelection selection) =>
      _changes.run(() => _store(selection: selection));

  Future<void> reorderCategories(List<String> categoryIds) =>
      _changes.run(() async {
        if (_categorySortSelection.mode == FoodCategorySortMode.preset) {
          final id = _categorySortSelection.presetId;
          if (_presetById(id) == null) return;
          await _store(
            presets: [
              for (final p in _categorySortPresets)
                p.id == id
                    ? FoodCategorySortPreset(
                        id: p.id,
                        name: p.name,
                        categoryIds: List.of(categoryIds),
                      )
                    : p,
            ],
          );
          return;
        }
        await _store(
          categories: [
            for (final c in _categories)
              categoryIds.contains(c.id)
                  ? c.copyWith(sortOrder: categoryIds.indexOf(c.id))
                  : c,
          ],
          selection: const FoodCategorySortSelection(),
        );
      });

  Future<void> addCategorySortPreset(String name, List<String> categoryIds) =>
      _changes.run(() {
        final preset = FoodCategorySortPreset(
          id: 'category_sort_${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          categoryIds: List.of(categoryIds),
        );
        return _store(
          presets: [..._categorySortPresets, preset],
          selection: FoodCategorySortSelection(
            mode: FoodCategorySortMode.preset,
            presetId: preset.id,
          ),
        );
      });

  Future<void> deleteCategorySortPreset(String id) => _changes.run(
    () => _store(
      presets: [
        for (final p in _categorySortPresets)
          if (p.id != id) p,
      ],
      selection: _categorySortSelection.presetId == id
          ? const FoodCategorySortSelection()
          : null,
    ),
  );

  // ── Food picker ───────────────────────────────

  bool isCollapsed(FoodList list) => _collapsedLists.contains(list.name);

  /// Folds or unfolds [list] wherever foods are picked.
  Future<void> toggleCollapsed(FoodList list) => _changes.run(() async {
    final lists = {..._collapsedLists};
    if (!lists.remove(list.name)) lists.add(list.name);
    await _storage.saveCollapsedFoodLists(lists.toList());
    _collapsedLists = lists;
    notifyListeners();
  });

  // ── Recipes ───────────────────────────────────

  Future<void> addRecipe(Recipe recipe) =>
      _changes.run(() => _storeRecipes([..._recipes, recipe]));

  Future<void> updateRecipe(Recipe recipe) => _changes.run(() async {
    if (!_recipes.any((r) => r.id == recipe.id)) return;
    await _storeRecipes([
      for (final r in _recipes) r.id == recipe.id ? recipe : r,
    ]);
  });

  Future<void> deleteRecipe(String id) => _changes.run(
    () => _storeRecipes([
      for (final r in _recipes)
        if (r.id != id) r,
    ]),
  );

  Future<void> _storeRecipes(List<Recipe> recipes) async {
    await _storage.saveRecipes(recipes);
    _recipes = recipes;
    notifyListeners();
  }

  // ── Cooked dishes ─────────────────────────────

  CookedDish? dishById(String id) =>
      _dishes.where((d) => d.id == id).firstOrNull;

  /// A dish with the same id is replaced: saving a form twice adds one dish.
  Future<void> addDish(CookedDish dish) => _changes.run(
    () => _storeDishes([
      dish,
      for (final d in _dishes)
        if (d.id != dish.id) d,
    ]),
  );

  /// Changes the dish as it is by then, so that nothing done meanwhile is lost.
  Future<void> updateDish(
    String id,
    CookedDish Function(CookedDish dish) change,
  ) => _changes.run(() async {
    if (dishById(id) == null) return;
    await _storeDishes([
      for (final d in _dishes) d.id == id ? change(d) : d,
    ]);
  });

  /// The meals taken from it stay as they are.
  Future<void> deleteDish(String id) => _changes.run(
    () => _storeDishes([
      for (final d in _dishes)
        if (d.id != id) d,
    ]),
  );

  Future<void> _storeDishes(List<CookedDish> dishes) async {
    await _storage.saveCookedDishes(dishes);
    _dishes = dishes;
    notifyListeners();
  }

  // ── Vessels ───────────────────────────────────

  /// Adds [vessel], or replaces the one with its id.
  Future<void> saveVessel(Vessel vessel) => _changes.run(
    () => _storeVessels(
      _vessels.any((v) => v.id == vessel.id)
          ? [for (final v in _vessels) v.id == vessel.id ? vessel : v]
          : [..._vessels, vessel],
    ),
  );

  Future<void> deleteVessel(String id) => _changes.run(
    () => _storeVessels([
      for (final v in _vessels)
        if (v.id != id) v,
    ]),
  );

  Future<void> _storeVessels(List<Vessel> vessels) async {
    await _storage.saveVessels(vessels);
    _vessels = vessels;
    notifyListeners();
  }
}
