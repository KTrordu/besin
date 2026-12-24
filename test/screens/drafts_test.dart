import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/l10n/app_l10n_ext.dart';
import 'package:kalori_takip/models/daily_log.dart';
import 'package:kalori_takip/models/form_draft.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/models/recipe.dart';
import 'package:kalori_takip/models/saved_food.dart';
import 'package:kalori_takip/screens/add_edit_meal_screen.dart';
import 'package:kalori_takip/screens/add_meal_group_screen.dart';
import 'package:kalori_takip/screens/dashboard_screen.dart';
import 'package:kalori_takip/screens/foods_screen.dart';
import 'package:kalori_takip/screens/recipe_edit_screen.dart';
import 'package:kalori_takip/screens/saved_food_edit_screen.dart';
import 'package:kalori_takip/screens/use_recipe_sheet.dart';
import 'package:kalori_takip/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

final _monday = DateTime(2026, 6, 1);
final _tuesday = DateTime(2026, 6, 2);

/// A disk on which writing [failing] does not work.
class _Storage extends StorageService {
  String? failing;

  @override
  Future<bool> writeValue(String key, Object value) async =>
      key == failing ? false : super.writeValue(key, value);
}

Meal _meal({double quantity = 1, bool favorite = false}) => Meal(
  id: 'm',
  name: 'Soup',
  calories: 100,
  protein: 1,
  carbs: 1,
  fat: 1,
  quantity: quantity,
  isFavorite: favorite,
  timestamp: _monday,
  mealType: MealType.dinner,
);

final _recipe = Recipe(
  id: 'r',
  name: 'Porridge',
  ingredients: const [
    RecipeIngredient(
      id: 'i1',
      name: 'Oats',
      calories: 300,
      protein: 1,
      carbs: 1,
      fat: 1,
    ),
    RecipeIngredient(
      id: 'i2',
      name: 'Milk',
      calories: 50,
      protein: 1,
      carbs: 1,
      fat: 1,
    ),
  ],
  createdAt: _monday,
);

void main() {
  late DateTime now;
  late TestApp app;
  late _Storage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 6, 1, 12);
    storage = _Storage();
    app = await TestApp.create(clock: () => now, storage: storage);
  });

  /// Kills the app and starts it again from what is on the disk.
  Future<void> restart(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    SharedPreferences.resetStatic();
    storage = _Storage();
    app = await TestApp.create(clock: () => now, storage: storage);
  }

  Future<List<dynamic>> stored() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString('form_drafts') ?? '[]') as List;
  }

  Future<void> back(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await t.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester t, {
    String name = 'Egg',
    String calories = '78',
  }) async {
    await t.enterText(field(en.mealName), name);
    await t.enterText(field(en.caloriesKcal), calories);
    for (final label in [en.proteinG, en.carbsG, en.fatG]) {
      await t.enterText(field(label), '1');
    }
    await t.pump();
  }

  /// The dashboard animates forever, so pumpAndSettle would never return.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> openDashboard(WidgetTester t) async {
    await app.pump(t, const SizedBox());
    Navigator.of(t.element(find.byType(SizedBox).first)).push(
      MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
    );
    await settle(t);
  }

  /// The first ingredient of a recipe being logged.
  final firstAmount = find.widgetWithText(TextField, en.quantityLabel).first;

  List<Meal> mealsOf(DateTime day) => app.nutrition.dailyLogOf(day).meals;

  // ── Leaving and coming back ───────────────────

  testWidgets('going back keeps the whole form and says so', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.open(t, const AddEditMealScreen());
    await fill(t, calories: '78,5');
    await t.enterText(field(en.quantityLabel), '1,5');
    await t.enterText(field(en.extraNutrientG('Fiber')), '3');
    await tapText(t, MealType.lunch.l10nName(en));
    await tapText(t, en.addToFavorites);
    await back(t);
    expect(find.text(en.draftKept), findsOneWidget);
    expect(mealsOf(_monday), isEmpty);

    await app.open(t, const AddEditMealScreen());
    expect(find.text(en.draftRestored), findsOneWidget);
    expect(fieldText(t, en.caloriesKcal), '78,5');
    expect(fieldText(t, en.quantityLabel), '1,5');
    await tapText(t, en.add);
    final meal = mealsOf(_monday).single;
    expect(meal.name, 'Egg');
    expect(meal.calories, 78.5 * 1.5);
    expect(meal.extraNutrients, {'Fiber': 4.5});
    expect(meal.mealType, MealType.lunch);
    expect(app.library.savedFoods.single.calories, 78.5);
  });

  testWidgets('a draft survives a restart without going back', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await t.pump(const Duration(seconds: 1));
    await restart(t);
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), 'Egg');
    expect(fieldText(t, en.caloriesKcal), '78');
  });

  testWidgets('going to the background writes at once', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    expect(await stored(), isEmpty);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(await stored(), hasLength(1));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('an untouched form leaves no draft', (t) async {
    await app.nutrition.addCustomNutrient('Fiber');
    await app.nutrition.addMeal(_meal());
    for (final screen in [
      const AddEditMealScreen(),
      AddEditMealScreen(meal: _meal()),
      const AddMealGroupScreen(),
      Scaffold(body: UseRecipeSheet(recipe: _recipe)),
      const RecipeEditScreen(),
      const SavedFoodEditScreen(),
    ]) {
      await app.open(t, screen);
      await t.pump(const Duration(seconds: 1));
      await back(t);
      expect(find.text(en.draftKept), findsNothing);
      expect(await stored(), isEmpty);
    }
  });

  testWidgets('the exact number behind a rounded text survives', (t) async {
    final meal = _meal().copyWith(calories: 100 / 3);
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.enterText(field(en.mealName), 'Stew');
    await back(t);
    await restart(t);
    await app.open(t, AddEditMealScreen(meal: meal));
    expect(fieldText(t, en.caloriesKcal), '33.33');
    await tapText(t, en.save);
    expect(mealsOf(_monday).single.calories, 100 / 3);
    expect(mealsOf(_monday).single.name, 'Stew');
  });

  testWidgets('recipe, saved food and recipe use come back too', (t) async {
    await app.library.addRecipe(_recipe);
    await app.open(t, RecipeEditScreen(recipe: _recipe));
    await t.tap(find.byIcon(Icons.close).last);
    await t.pump();
    await back(t);
    await app.open(t, const SavedFoodEditScreen());
    await fill(t, name: 'Rice');
    await tapText(t, en.categoryGeneral);
    await tapText(t, en.categoryProteinDefault);
    await back(t);
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: _recipe)));
    await t.enterText(firstAmount, '2,5');
    await back(t);
    await restart(t);

    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: _recipe)));
    await tapText(t, en.logRecipe);
    expect(mealsOf(_monday).single.items.first.quantity, 2.5);
    await app.open(t, const SavedFoodEditScreen());
    await tapText(t, en.add);
    expect(app.library.savedFoods.single.name, 'Rice');
    expect(app.library.savedFoods.single.categoryId, isNotNull);
    await app.open(t, RecipeEditScreen(recipe: _recipe));
    await tapText(t, en.save);
    expect(app.library.recipes.single.ingredients.single.name, 'Oats');
    expect(await stored(), isEmpty);
  });

  // ── Clearing ──────────────────────────────────

  testWidgets('clearing can be undone', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await back(t);
    await app.open(t, const AddEditMealScreen());
    await tapText(t, en.clearDraft);
    expect(fieldText(t, en.mealName), isEmpty);
    expect(await stored(), isEmpty);
    await tapText(t, en.undo);
    expect(fieldText(t, en.mealName), 'Egg');
    expect(await stored(), hasLength(1));

    await tapText(t, en.clearDraft);
    await back(t);
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
    expect(find.text(en.draftRestored), findsNothing);
  });

  // ── Days ──────────────────────────────────────

  testWidgets("yesterday's draft stays with yesterday", (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await back(t);
    now = DateTime(2026, 6, 2, 9);
    await app.nutrition.refreshToday();
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
    await fill(t, name: 'Toast');
    await back(t);
    expect(await stored(), hasLength(2));

    await openDashboard(t);
    expect(find.text('Egg'), findsOneWidget);
    expect(find.text('Toast'), findsOneWidget);
    expect(find.text('1 June 2026'), findsOneWidget);
    expect(find.text('2 June 2026'), findsNothing);
    // Newest first, so the last one is yesterday's.
    await t.tap(find.text(en.continueDraft).last);
    await settle(t);
    await t.ensureVisible(find.widgetWithText(FilledButton, en.add));
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await settle(t);
    expect(mealsOf(_monday).single.name, 'Egg');
    expect(mealsOf(_tuesday), isEmpty);
    expect(find.text(en.continueDraft), findsOneWidget);

    await t.tap(find.widgetWithText(TextButton, en.delete));
    await settle(t);
    expect(find.text(en.unfinished), findsNothing);
    expect(await stored(), isEmpty);
  });

  testWidgets('a recipe draft can be continued after the recipe is deleted', (
    t,
  ) async {
    await app.library.addRecipe(_recipe);
    await app.open(t, Scaffold(body: UseRecipeSheet(recipe: _recipe)));
    await t.enterText(firstAmount, '2');
    await back(t);
    await app.library.deleteRecipe('r');
    await openDashboard(t);
    await t.tap(find.text(en.continueDraft));
    await settle(t);
    await t.tap(find.text(en.logRecipe));
    await settle(t);
    expect(mealsOf(_monday).single.calories, 650);
  });

  // ── Unfinished food of a group ────────────────

  testWidgets('an unfinished food in a group survives a restart', (t) async {
    await app.open(t, const AddMealGroupScreen());
    await t.enterText(find.byType(TextField).first, 'Lunch');
    await tapText(t, en.addItem);
    await t.enterText(field(en.mealName), 'Rice');
    await t.enterText(field(en.quantityLabel), '2,5');
    await back(t); // only the sheet
    expect(find.text(en.unfinishedFood), findsOneWidget);
    await back(t);
    await restart(t);

    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.unfinishedFood);
    expect(fieldText(t, en.mealName), 'Rice');
    expect(fieldText(t, en.quantityLabel), '2,5');
    await t.enterText(field(en.caloriesKcal), '100');
    await tapText(t, en.save);
    expect(find.text(en.unfinishedFood), findsNothing);
    await tapText(t, en.add);
    final meal = mealsOf(_monday).single;
    expect(meal.name, 'Lunch');
    expect(meal.items.single.name, 'Rice');
    expect(meal.calories, 250);
  });

  testWidgets('a group is not saved without its unfinished food', (t) async {
    const item = MealItem(
      id: 'i',
      name: 'Rice',
      calories: 100,
      protein: 1,
      carbs: 1,
      fat: 1,
    );
    await app.open(
      t,
      const AddMealGroupScreen(initialName: 'Lunch', initialItems: [item]),
    );
    await tapText(t, 'Rice');
    await back(t); // nothing changed
    expect(find.text(en.unfinishedFood), findsNothing);
    await tapText(t, 'Rice');
    await t.enterText(field(en.caloriesKcal), '150');
    await back(t);
    await tapText(t, en.add);
    expect(find.text(en.finishFoodFirst), findsOneWidget);
    expect(mealsOf(_monday), isEmpty);

    await t.tap(find.byTooltip(en.delete));
    await t.pumpAndSettle();
    await tapText(t, en.add);
    expect(mealsOf(_monday).single.calories, 100);
  });

  testWidgets('a picked food is not lost when its form closes', (t) async {
    await app.library.addSavedFood(
      SavedFood(
        id: 'f',
        name: 'Oats',
        calories: 400,
        protein: 1,
        carbs: 1,
        fat: 1,
        createdAt: _monday,
      ),
    );
    await app.open(t, const AddMealGroupScreen());
    await tapText(t, en.pickFromFoods);
    await tapText(t, en.categoryGeneral);
    await tapText(t, 'Oats');
    await back(t);
    await tapText(t, en.unfinishedFood);
    expect(fieldText(t, en.caloriesKcal), '400');
  });

  // ── Saving ────────────────────────────────────

  testWidgets('a saved form leaves no draft, not even a pending one', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await t.pump(const Duration(seconds: 1));
    expect(await stored(), hasLength(1));
    // A change that is still waiting to be written when the form is saved.
    await t.enterText(field(en.caloriesKcal), '80');
    await tapText(t, en.add);
    await t.pump(const Duration(seconds: 2));
    expect(mealsOf(_monday).single.calories, 80);
    expect(find.text(en.draftKept), findsNothing);
    expect(await stored(), isEmpty);

    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
  });

  testWidgets('saving to favorites only also removes the draft', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await t.pump(const Duration(seconds: 1));
    await tapText(t, en.saveToFavoritesOnly);
    expect(app.library.savedFoods, hasLength(1));
    expect(await stored(), isEmpty);
  });

  testWidgets('the draft stays when the meal cannot be written', (t) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await t.pump(const Duration(seconds: 1));
    storage.failing = 'daily_logs';
    await tapText(t, en.add);
    expect(find.text(en.saveFailed), findsOneWidget);
    expect(mealsOf(_monday), isEmpty);
    expect(await stored(), hasLength(1));

    storage.failing = null;
    await tapText(t, 'OK');
    await tapText(t, en.add);
    expect(mealsOf(_monday), hasLength(1));
    expect(await stored(), isEmpty);
  });

  testWidgets('closing right after saving does not add the meal twice', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await t.pump(const Duration(seconds: 1));
    final before = (await SharedPreferences.getInstance()).getString(
      'form_drafts',
    )!;
    await tapText(t, en.add);
    // The app was killed before the draft could be removed.
    (await SharedPreferences.getInstance()).setString('form_drafts', before);
    await restart(t);
    expect(mealsOf(_monday), hasLength(1));
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
    expect(await stored(), isEmpty);
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
  });

  /// Saves the open form with [button], then brings its draft back as if it had
  /// not been removed.
  Future<void> saveButKeepDraft(
    WidgetTester t,
    String key,
    String button,
  ) async {
    await t.pump(const Duration(seconds: 1));
    final draft = app.drafts[key]!;
    await tapText(t, button);
    await app.drafts.put(draft);
  }

  testWidgets('the draft of a meal that is already logged is dropped', (
    t,
  ) async {
    await app.open(t, const AddEditMealScreen());
    await fill(t);
    await saveButKeepDraft(t, 'meal|2026-06-01|', en.add);
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
    expect(find.text(en.draftRestored), findsNothing);
    expect(await stored(), isEmpty);
    await fill(t, name: 'Toast');
    await tapText(t, en.add);
    expect(mealsOf(_monday).map((m) => m.name), ['Egg', 'Toast']);
  });

  testWidgets('the draft of a recipe that is already logged is dropped', (
    t,
  ) async {
    final screen = Scaffold(body: UseRecipeSheet(recipe: _recipe));
    await app.open(t, screen);
    await t.enterText(firstAmount, '2');
    await saveButKeepDraft(t, 'recipeMeal|2026-06-01|r', en.logRecipe);
    await app.open(t, screen);
    expect(find.text(en.draftRestored), findsNothing);
    await tapText(t, en.logRecipe);
    expect(mealsOf(_monday).map((m) => m.calories), [650, 350]);
  });

  testWidgets('drafts of an already saved recipe and food are dropped', (
    t,
  ) async {
    await app.open(t, const SavedFoodEditScreen());
    await fill(t, name: 'Rice');
    await saveButKeepDraft(t, 'savedFood||', en.add);
    await app.open(t, const SavedFoodEditScreen());
    expect(fieldText(t, en.mealName), isEmpty);
    expect(await stored(), isEmpty);
    await back(t);

    await app.open(t, const RecipeEditScreen());
    await t.enterText(find.byType(TextField).first, 'Pilaf');
    await tapText(t, en.pickFromFoods);
    await tapText(t, en.categoryGeneral);
    await tapText(t, 'Rice');
    await tapText(t, en.save);
    await saveButKeepDraft(t, 'recipe||', en.add);
    await app.open(t, const RecipeEditScreen());
    expect(find.text('Pilaf'), findsNothing);
    expect(await stored(), isEmpty);
  });

  // ── Edited meals that are gone ────────────────

  testWidgets('an edit whose meal is gone is saved as a new meal', (t) async {
    final meal = _meal(quantity: 2);
    await app.nutrition.addMeal(meal);
    await app.open(t, AddEditMealScreen(meal: meal));
    await t.enterText(field(en.caloriesKcal), '300');
    await back(t);
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);

    // As after restoring a backup: gone without the user deleting it.
    await app.nutrition.deleteMeal('m');
    await openDashboard(t);
    await t.tap(find.text(en.continueDraft));
    await settle(t);
    await t.ensureVisible(find.widgetWithText(FilledButton, en.add));
    await t.tap(find.widgetWithText(FilledButton, en.add));
    await settle(t);
    final saved = mealsOf(_monday).single;
    expect(saved.name, 'Soup');
    expect(saved.calories, 300); // typed as the total, not per serving
    expect(saved.quantity, 2);
    expect(await stored(), isEmpty);
  });

  testWidgets('deleting a meal deletes the draft of its edit', (t) async {
    Future<void> leaveEdit() async {
      await app.nutrition.addMeal(_meal());
      await app.open(t, AddEditMealScreen(meal: _meal()));
      await t.enterText(field(en.caloriesKcal), '300');
      await back(t);
      expect(await stored(), hasLength(1));
    }

    await leaveEdit();
    await app.open(t, AddEditMealScreen(meal: _meal()));
    await t.tap(find.byIcon(Icons.delete_outline));
    await t.pumpAndSettle();
    await tapText(t, en.delete);
    expect(mealsOf(_monday), isEmpty);
    expect(await stored(), isEmpty);

    await leaveEdit();
    await openDashboard(t);
    await t.tap(find.byType(PopupMenuButton<String>));
    await settle(t);
    await t.tap(find.text(en.delete));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, en.delete));
    await settle(t);
    expect(mealsOf(_monday), isEmpty);
    expect(await stored(), isEmpty);
  });

  testWidgets('deleting a recipe deletes the draft of its edit', (t) async {
    await app.library.addRecipe(_recipe);
    await app.open(t, RecipeEditScreen(recipe: _recipe));
    await t.enterText(find.byType(TextField).first, 'Gruel');
    await back(t);
    expect(await stored(), hasLength(1));
    await app.open(t, const FoodsScreen());
    await tapText(t, en.foodsRecipesTab);
    await tapText(t, en.delete);
    await tapText(t, en.delete);
    expect(app.library.recipes, isEmpty);
    expect(await stored(), isEmpty);
  });

  // ── Loading ───────────────────────────────────

  FormDraft draft(String name, DateTime updatedAt, {DateTime? day}) =>
      FormDraft(
        kind: DraftKind.meal,
        day: day ?? _monday,
        newId: 'new_$name',
        updatedAt: updatedAt,
        state: {'name': name},
      );

  Future<void> startWith(String drafts) async {
    SharedPreferences.setMockInitialValues({'form_drafts': drafts});
    app = await TestApp.create(clock: () => now, storage: _Storage());
  }

  test('a damaged draft is skipped, the others load', () async {
    await startWith(
      jsonEncode([
        {'kind': 'meal'},
        'nonsense',
        draft('good', now).toJson(),
      ]),
    );
    expect(app.drafts.unfinishedMeals(app.nutrition).single.name, 'good');
    await startWith('{not json');
    expect(app.drafts.unfinishedMeals(app.nutrition), isEmpty);
    expect(app.storage.takeNewlyDamagedCount(), 0);
  });

  testWidgets('a form opens empty when its draft is unusable', (t) async {
    await startWith(jsonEncode([draft('half', now).toJson()]));
    await app.open(t, const AddEditMealScreen());
    expect(fieldText(t, en.mealName), isEmpty);
    expect(find.text(en.draftRestored), findsNothing);
    expect(await stored(), isEmpty);
  });

  test('drafts older than 7 days are deleted at startup', () async {
    await startWith(
      jsonEncode([
        draft(
          'old',
          now.subtract(const Duration(days: 7, minutes: 1)),
        ).toJson(),
        draft(
          'recent',
          now.subtract(const Duration(days: 6, hours: 23)),
          day: _tuesday,
        ).toJson(),
      ]),
    );
    expect(app.drafts.unfinishedMeals(app.nutrition).single.name, 'recent');
    expect(await stored(), hasLength(1));
  });

  test('drafts stay out of the backup', () async {
    await startWith(jsonEncode([draft('secret', now).toJson()]));
    expect(jsonEncode(app.storage.buildBackupMap()), isNot(contains('secret')));
  });

  test('a failed write leaves the day as it was', () async {
    await app.nutrition.addMeal(_meal());
    storage.failing = 'daily_logs';
    await expectLater(
      app.nutrition.updateMeal(_meal().copyWith(calories: 5)),
      throwsStateError,
    );
    await expectLater(app.nutrition.deleteMeal('m'), throwsStateError);
    final DailyLog log = app.nutrition.dailyLogOf(_monday);
    expect(log.meals.single.calories, 100);
  });
}
