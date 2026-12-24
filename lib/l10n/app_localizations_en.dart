// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navToday => 'Today';

  @override
  String get navStats => 'Statistics';

  @override
  String get navSettings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved!';

  @override
  String get add => 'Add';

  @override
  String get today => 'Today';

  @override
  String get dashTitle => 'Calorie Tracker';

  @override
  String get calories => 'Calories';

  @override
  String caloriesRemaining(String n) {
    return '$n kcal remaining';
  }

  @override
  String caloriesOver(String n) {
    return '$n kcal over';
  }

  @override
  String get macros => 'Macros';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Carbs';

  @override
  String get fat => 'Fat';

  @override
  String get addMeal => 'Add Meal';

  @override
  String get deleteMealTitle => 'Delete Meal';

  @override
  String get deleteMealConfirm => 'Are you sure you want to delete this meal?';

  @override
  String streakDays(int n) {
    return '$n Day Streak';
  }

  @override
  String streakDaysWeekly(int n) {
    return '$n Day Streak 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return '$n Day Streak 🏆';
  }

  @override
  String get streakRecord => 'Record';

  @override
  String get streakSubtitleGoalNotMet =>
      'Meet today\'s goals to keep your streak!';

  @override
  String get streakSubtitleDay1 => 'Great start! Keep going tomorrow!';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days more days — reach weekly streak!';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return 'Amazing! $days more days — monthly streak!';
  }

  @override
  String get streakSubtitleLegendary =>
      'You have a legendary streak, keep it up! 🎉';

  @override
  String get waterTitle => 'Water Tracker';

  @override
  String get waterGoalReached => 'Daily goal reached! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml remaining';
  }

  @override
  String get cheatDayTitle => 'Today is Cheat Day!';

  @override
  String get cheatDayBannerBody => 'Don\'t worry about macros today, enjoy! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Goals and streak are protected';

  @override
  String get cheatDayInactiveSubtitle =>
      'Take a break without breaking your streak';

  @override
  String get workout => 'Workout';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Legs';

  @override
  String get workoutRest => 'Rest';

  @override
  String get workoutFullBody => 'Full Body';

  @override
  String get workoutNone => 'Not set';

  @override
  String get workoutLight => 'Light Exercise';

  @override
  String get workoutUpperBody => 'Upper Body';

  @override
  String get workoutLowerBody => 'Lower Body';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get mealExtra => 'Extra';

  @override
  String get editMeal => 'Edit Meal';

  @override
  String get longPressRemove => '(long press: remove)';

  @override
  String get barcode => 'Barcode';

  @override
  String get barcodeSearching => 'Searching product database...';

  @override
  String get barcodeScanHint => 'Scan to auto-fill';

  @override
  String get barcodeClear => 'Clear barcode';

  @override
  String get barcodeRescan => 'Rescan';

  @override
  String get barcodeScan => 'Scan';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Loaded from Favorites: Values are based on the saved portion/quantity (Multiplier: $qty).';
  }

  @override
  String get scanRefFromApi =>
      '🌐 API Data: Nutritional values are based on 100g / 100ml reference. Enter the amount in grams.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 API Data: Nutritional values are based on 1 serving ($size). Adjust the multiplier accordingly.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 API Data: Nutritional values are based on 1 serving. Adjust the multiplier accordingly.';

  @override
  String get productNotFound =>
      'Product not found in database, please enter values manually and add to favorites.';

  @override
  String get mealName => 'Meal Name';

  @override
  String get mealNameRequired => 'Meal name cannot be empty';

  @override
  String get category => 'Category';

  @override
  String get quantityLabel => 'Quantity / Serving';

  @override
  String quantityMultiplied(String n) {
    return 'Total values multiplied by ${n}x';
  }

  @override
  String get singleServing => 'Single serving';

  @override
  String get unitServing => 'serving';

  @override
  String get amountG => 'Amount (g)';

  @override
  String get servingGramsLabel => '1 serving = … g';

  @override
  String get valuesForGramsLabel => 'How many g are these values for?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'The values did not change; they will count as the values for $grams g';
  }

  @override
  String get nutritionValuesTotal => 'Nutritional Values (total)';

  @override
  String get valuesFollowAmount => 'The values below change with the amount';

  @override
  String get mealTime => 'Meal Time';

  @override
  String get selectTime => 'Select Time';

  @override
  String get nutritionValues => 'Nutritional Values (1 serving)';

  @override
  String get caloriesKcal => 'Calories (kcal)';

  @override
  String get proteinG => 'Protein (g)';

  @override
  String get carbsG => 'Carbs (g)';

  @override
  String get fatG => 'Fat (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get negativeNotAllowed => 'Negative values not allowed';

  @override
  String fieldRequired(String field) {
    return '$field cannot be empty';
  }

  @override
  String get addToFavorites => 'Add to Favorites';

  @override
  String get addToFavoritesSub => 'Save for quick access';

  @override
  String get saveToFavoritesOnly => 'Save to Favorites / Template Only';

  @override
  String get savedAsTemplate => 'Saved to favorites as template';

  @override
  String get scanBarcode => 'Scan Barcode';

  @override
  String get barcodeFrame => 'Align barcode within frame';

  @override
  String get settings => 'Settings';

  @override
  String get dailyGoals => 'Daily Goals';

  @override
  String get calorieGoal => 'Calorie Goal (kcal)';

  @override
  String get saveGoals => 'Save Goals';

  @override
  String get cannotBeEmpty => 'Cannot be empty';

  @override
  String get invalidValue => 'Invalid value';

  @override
  String get currentWeight => 'Current Weight';

  @override
  String get startWeight => 'Start';

  @override
  String get currentWeightLabel => 'Current';

  @override
  String get weightChange => 'Change';

  @override
  String get todayWeight => 'Today\'s Weight (kg)';

  @override
  String get invalidWeightValue => 'Enter a valid weight value';

  @override
  String get appSettings => 'App Settings';

  @override
  String get showWorkoutTracking => 'Show Workout Tracking';

  @override
  String get showWorkoutTrackingSub =>
      'Shows the workout selector on the Today screen and the Workout tab. Turning it off deletes nothing.';

  @override
  String get macrosToTrack => 'Macros to Track';

  @override
  String get customNutrients => 'Custom Nutrients';

  @override
  String get customNutrientsSub =>
      'Define additional nutrients like Fiber, Sodium';

  @override
  String get newNutrientHint => 'New nutrient name (e.g.: Fiber)';

  @override
  String get streakRules => 'Streak Rules';

  @override
  String get streakRulesSub =>
      'Choose which goals must be met and the flexibility margin to maintain your daily streak.';

  @override
  String streakFlexibility(int pct) {
    return 'Goal Flexibility: $pct%';
  }

  @override
  String get calorieGoalLabel => 'Calorie Goal';

  @override
  String get calorieGoalRequired => 'Calorie goal must be met';

  @override
  String get proteinGoalLabel => 'Protein Goal';

  @override
  String get proteinGoalRequired => 'Protein goal must be met';

  @override
  String get carbsGoalLabel => 'Carbs Goal';

  @override
  String get carbsGoalRequired => 'Carbs goal must be met';

  @override
  String get fatGoalLabel => 'Fat Goal';

  @override
  String get fatGoalRequired => 'Fat goal must be met';

  @override
  String get dataManagement => 'Data Management';

  @override
  String get exportCsv => 'Export All Data (CSV)';

  @override
  String get exporting => 'Exporting...';

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get statsTitle => 'Statistics';

  @override
  String get calorieHistory => 'Calorie History (14 Days)';

  @override
  String get macroHistory => 'Macro History (7 Days)';

  @override
  String get macroPie => 'Daily Macro Distribution';

  @override
  String get weightTracking => 'Weight Tracking';

  @override
  String get noWeightData =>
      'No weight data yet.\nYou can add weight from Settings.';

  @override
  String get weightDataInsufficient =>
      'At least 2 measurements needed for chart.';

  @override
  String get workoutCorrelation => 'Workout – Macro Correlation (30 Days)';

  @override
  String get noWorkoutData =>
      'No workout data.\nSelect workout type from Dashboard.';

  @override
  String get waterStats => 'Water Statistics (30 Days)';

  @override
  String get generalOverview => 'General Overview (30 Days)';

  @override
  String get noNutritionToday => 'No nutrition logged for today.';

  @override
  String totalKcal(String kcal) {
    return 'Total: $kcal kcal';
  }

  @override
  String get dailyAvg => 'Daily Average';

  @override
  String get noData => 'No data';

  @override
  String get daysMetGoal => 'Days Goal Met';

  @override
  String get last30Days => 'Last 30 days';

  @override
  String get last90Days => 'Last 90 days';

  @override
  String get allTime => 'All time';

  @override
  String get avgDailyCalories => 'Avg. Daily Calories';

  @override
  String get avgDailyProtein => 'Avg. Daily Protein';

  @override
  String get avgDailyCarbs => 'Avg. Daily Carbs';

  @override
  String get avgDailyFat => 'Avg. Daily Fat';

  @override
  String avgDailyCustom(String name) {
    return 'Avg. Daily $name';
  }

  @override
  String get excludingCheatDays => 'Excluding cheat days';

  @override
  String tooltipGoal(String value) {
    return 'Goal: $value';
  }

  @override
  String workoutDays(int n) {
    return '($n days)';
  }

  @override
  String daysCount(int n) {
    return '$n days';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / day';
  }

  @override
  String get confirm => 'Confirm';

  @override
  String get backupJson => 'Backup (JSON)';

  @override
  String get backupJsonSub => 'Export all data as a JSON backup file';

  @override
  String get restoreJson => 'Restore (JSON)';

  @override
  String get restoreJsonSub => 'Import data from a JSON backup file';

  @override
  String get backingUp => 'Backing up...';

  @override
  String get restoring => 'Restoring...';

  @override
  String get backupSuccess => 'Backup ready — choose where to save or share';

  @override
  String get restoreSuccess => 'Data restored successfully';

  @override
  String get restoreInvalidFormat =>
      'Invalid backup file. Please select a valid Besin backup.';

  @override
  String get restorePickCancelled => 'No file selected';

  @override
  String backupFailed(String error) {
    return 'Backup failed: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Restore failed: $error';
  }

  @override
  String get restoreConfirmTitle => 'Restore Backup?';

  @override
  String get restoreConfirmBody =>
      'This will overwrite your current data with the backup. A safety copy of the current data is made first.';

  @override
  String get barcodeServiceError =>
      'The food database is not responding right now. Please try again later.';

  @override
  String get networkError =>
      'Network error. Please check your internet connection.';

  @override
  String get csvDate => 'Date';

  @override
  String get csvWorkout => 'Workout';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Water (ml)';

  @override
  String get csvTotalCalories => 'Total Calories';

  @override
  String get csvTotalProtein => 'Total Protein (g)';

  @override
  String get csvTotalCarbs => 'Total Carbs (g)';

  @override
  String get csvTotalFat => 'Total Fat (g)';

  @override
  String get csvMealCategory => 'Meal Category';

  @override
  String get csvMealName => 'Meal Name';

  @override
  String get csvYes => 'Yes';

  @override
  String get csvNo => 'No';

  @override
  String get navFoods => 'My Foods';

  @override
  String get navWorkout => 'Workout';

  @override
  String get foodsFavoritesTab => 'Favorites';

  @override
  String get foodsRecipesTab => 'Recipes';

  @override
  String get categoryGeneral => 'General';

  @override
  String get categoryBreakfastDefault => 'Breakfast';

  @override
  String get categoryProteinDefault => 'Protein';

  @override
  String get categorySnacksDefault => 'Snacks';

  @override
  String get addCategory => 'Add category';

  @override
  String get categoryOrder => 'Category order';

  @override
  String get manualOrder => 'Manual order';

  @override
  String get alphabeticalOrder => 'Alphabetical';

  @override
  String get newestOrder => 'Newest';

  @override
  String get oldestOrder => 'Oldest';

  @override
  String get createSortPreset => 'Create custom order';

  @override
  String get sortPresetName => 'Order name';

  @override
  String get reorderCategories => 'Reorder categories';

  @override
  String get noFoodsInCategory => 'No saved foods in this category';

  @override
  String get renameCategory => 'Rename category';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String get deleteCategoryConfirm =>
      'Foods in this category will move to General.';

  @override
  String get categoryName => 'Category name';

  @override
  String get addFood => 'Add food';

  @override
  String get editFood => 'Edit food';

  @override
  String get deleteFood => 'Delete food';

  @override
  String get deleteFoodConfirm =>
      'This food will be removed from your library.';

  @override
  String get noSavedFoods => 'No saved foods yet';

  @override
  String foodCount(int count) {
    return '$count foods';
  }

  @override
  String get addRecipe => 'Add recipe';

  @override
  String get editRecipe => 'Edit recipe';

  @override
  String get deleteRecipe => 'Delete recipe';

  @override
  String get deleteRecipeConfirm => 'This recipe will be deleted.';

  @override
  String get recipeName => 'Recipe name';

  @override
  String get ingredients => 'Ingredients';

  @override
  String get addIngredient => 'Add ingredient';

  @override
  String get pickFromFoods => 'Pick from my foods';

  @override
  String get useRecipe => 'Use recipe';

  @override
  String get logRecipe => 'Add to day';

  @override
  String get recipeTotal => 'Total';

  @override
  String get noRecipes => 'No recipes yet';

  @override
  String ingredientCount(int count) {
    return '$count ingredients';
  }

  @override
  String get addMealGroup => 'Add meal';

  @override
  String get editMealGroup => 'Edit meal';

  @override
  String get mealGroupName => 'Meal name';

  @override
  String mealGroupItems(int count) {
    return '$count items';
  }

  @override
  String get addItem => 'Add item';

  @override
  String get quickAddFood => 'Add food';

  @override
  String get fromRecipe => 'From recipe';

  @override
  String get addExercise => 'Add exercise';

  @override
  String get exerciseName => 'Exercise name';

  @override
  String get deleteExercise => 'Delete exercise';

  @override
  String get deleteExerciseConfirm =>
      'This exercise and its sets will be deleted.';

  @override
  String get sets => 'Sets';

  @override
  String get reps => 'Reps';

  @override
  String get weightKg => 'Weight (kg)';

  @override
  String get addSet => 'Add set';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'No exercises logged';

  @override
  String get exerciseProgress => 'Progress';

  @override
  String get maxWeightChart => 'Max weight';

  @override
  String get totalVolumeChart => 'Total volume';

  @override
  String get exerciseHistory => 'History';

  @override
  String get notEnoughData =>
      'Not enough data yet — log this exercise on a few different days.';

  @override
  String get savedExercises => 'Saved Exercises';

  @override
  String get saveExerciseTooltip => 'Save exercise';

  @override
  String get unsaveExerciseTooltip => 'Remove from saved';

  @override
  String get exerciseSavedSnack => 'Exercise saved';

  @override
  String setsCount(int count) {
    return '$count sets';
  }

  @override
  String get aiFillTitle => 'Fill with AI';

  @override
  String get aiFillSubtitle => 'Describe or photograph your food';

  @override
  String get aiPromptHint => 'e.g. 2 eggs, 1 slice of white cheese, 1 simit';

  @override
  String get aiPromptHintWithImage =>
      'Optional note (e.g. half portion, ~200 g)';

  @override
  String get aiCamera => 'Camera';

  @override
  String get aiGallery => 'Gallery';

  @override
  String get aiAnalyze => 'Analyze';

  @override
  String get aiAnalyzing => 'Analyzing…';

  @override
  String get aiEstimateBanner =>
      '🤖 AI estimate: values are approximate. Check them before saving.';

  @override
  String get aiPromptEmpty => 'Write a description or add a photo.';

  @override
  String get aiNotFood =>
      'No food was recognized. Try a clearer photo or add a description.';

  @override
  String get aiRateLimited =>
      'Too many requests. Please try again in a minute.';

  @override
  String get aiServiceError =>
      'The AI service is not responding right now. Please try again later.';

  @override
  String get aiImagePickFailed =>
      'Couldn\'t get the photo. Check camera and photo permissions.';

  @override
  String aiItemsAdded(int count) {
    return '$count items added. Review them before saving.';
  }

  @override
  String get restoreTooNew =>
      'This backup was created by a newer version of Besin. Update the app and try again.';

  @override
  String get initErrorBody =>
      'Your data could not be read, but it was not deleted. Do not uninstall the app or clear its data. Export the raw data and keep the file in a safe place.';

  @override
  String get exportRawData => 'Export raw data';

  @override
  String get damagedRecordsTitle => 'Some records could not be read';

  @override
  String damagedRecordsBody(int count) {
    return 'Damaged records left out: $count. Everything else was loaded. Their original form is kept and is included in your JSON backups.';
  }

  @override
  String get weightHistory => 'Weight History';

  @override
  String get addWeight => 'Add Weight';

  @override
  String get editWeight => 'Edit Weight';

  @override
  String get bodyWeightKg => 'Body weight (kg)';

  @override
  String get weightDayTaken =>
      'This day already has a weight. Saving replaces it.';

  @override
  String get deleteWeight => 'Delete Weight';

  @override
  String deleteWeightConfirm(String date) {
    return 'The weight for $date will be deleted.';
  }

  @override
  String get safetyCopies => 'Safety Copies';

  @override
  String get safetyCopiesSub =>
      'Made automatically before a backup is restored. The newest 3 are kept.';

  @override
  String get noSafetyCopies => 'No safety copies yet';

  @override
  String get shareCopy => 'Share copy';

  @override
  String get restoreCopy => 'Restore copy';

  @override
  String restoreCopyConfirm(String date) {
    return 'Your data will go back to the copy from $date. A safety copy of the current data is made first.';
  }

  @override
  String get csvShareSubject => 'My Besin data';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '“$name” will be removed from your saved exercises. Logged workouts stay.';
  }

  @override
  String get remainingNow => 'Left now';

  @override
  String get remainingAfter => 'Left after adding';

  @override
  String amountOver(String amount) {
    return '$amount over';
  }

  @override
  String get draftKept => 'Draft kept';

  @override
  String get draftRestored => 'Unsaved draft restored';

  @override
  String get draftCleared => 'Draft cleared';

  @override
  String get clearDraft => 'Clear';

  @override
  String get undo => 'Undo';

  @override
  String get unfinished => 'Unfinished';

  @override
  String get continueDraft => 'Continue';

  @override
  String get unnamedMeal => 'Unnamed meal';

  @override
  String get unfinishedFood => 'Unfinished food';

  @override
  String get finishFoodFirst => 'Finish or remove the unfinished food first';

  @override
  String get saveFailed =>
      'Could not be saved. Your entries are still in the form.';

  @override
  String get searchFoods => 'Search foods';

  @override
  String get recentFoods => 'Recently eaten';

  @override
  String get frequentFoods => 'Often eaten';

  @override
  String get noFoodsFound => 'No foods found';

  @override
  String get copy => 'Copy';

  @override
  String get copyToWhichDay => 'Copy to which day?';

  @override
  String get fromPreviousDay => 'From yesterday\'s meals';

  @override
  String get changeNotSaved => 'Could not be saved. Nothing was changed.';

  @override
  String mealCopied(String name, String date) {
    return '“$name” copied to $date';
  }

  @override
  String get autoBackup => 'Automatic Backup';

  @override
  String get autoBackupSub => 'Once a day, when you open the app';

  @override
  String get chooseBackupFolder => 'Choose folder';

  @override
  String get chooseBackupFolderHint =>
      'Create a folder called Besin inside Documents and choose it. Android does not allow the phone\'s main folder or the Download folder itself.';

  @override
  String get chooseBackupFolderAgain => 'Choose folder again';

  @override
  String get backupFolder => 'Folder';

  @override
  String get lastAutoBackup => 'Last successful backup';

  @override
  String get autoBackupNone => 'No backup yet';

  @override
  String get autoBackupDone => 'Backup saved';

  @override
  String get autoBackupNoRecords => 'There is nothing to back up yet';

  @override
  String get autoBackupFailed => 'The last backup failed';

  @override
  String get backUpNow => 'Back up now';

  @override
  String get shareLastBackup => 'Share last backup';

  @override
  String get shareLastBackupHint =>
      'This folder is on your phone. If you lose the phone, the backup is lost too, so send it somewhere else now and then.';

  @override
  String get backupFolderMissing => 'The folder no longer exists.';

  @override
  String get backupPermissionLost =>
      'The app can no longer access the folder. It may have been deleted or moved.';

  @override
  String get backupNoSpace => 'There is not enough space on the phone.';

  @override
  String get backupNotVerified =>
      'The file did not match your data after it was written.';

  @override
  String get backupNoPicker => 'No app on this phone can choose a folder.';

  @override
  String get backupOtherProblem =>
      'The backup could not be written to the folder.';

  @override
  String get autoBackupWarning => 'No automatic backup for 3 days';

  @override
  String get autoBackupWarningHint => 'See Automatic Backup in Settings.';

  @override
  String get waterGoalMl => 'Water (ml)';

  @override
  String get waterGlassMl => 'Glass (ml)';

  @override
  String valueBetween(int min, int max) {
    return 'From $min to $max';
  }

  @override
  String get move => 'Move';

  @override
  String get moveToWhichDay => 'Move to which day?';

  @override
  String mealMoved(String name, String date) {
    return '“$name” moved to $date';
  }

  @override
  String get weightMeasurement => 'Measurement';

  @override
  String get weightAverage7 => '7-day average';

  @override
  String get weekSummary => 'Weekly Summary';

  @override
  String get thisWeek => 'This week';

  @override
  String get lastWeek => 'Last week';

  @override
  String get weekEarlier => 'Earlier week';

  @override
  String get weekLater => 'Later week';

  @override
  String get weekAvgWater => 'Avg. daily water';

  @override
  String get weekWeightChange => 'Weight change';

  @override
  String get weekWorkoutDays => 'Workout days';

  @override
  String get weekAveragedDays => 'Days in the average';

  @override
  String get weekSummaryNote =>
      'Averages leave out today, cheat days and days without a record. Days that met the goal follow your streak rule, so cheat days count.';

  @override
  String get replaceFoodTitle => 'Replace saved food?';

  @override
  String replaceFoodBody(String name) {
    return '“$name” is already in your foods with different values. Saving replaces them.';
  }

  @override
  String get replace => 'Replace';

  @override
  String get recipeServings => 'How many servings does it make?';

  @override
  String get recipeServingsHint =>
      'Optional. You can then enter how many servings you ate.';

  @override
  String get eatenAmount => 'How much did you eat?';

  @override
  String eatenInServings(String n) {
    return 'In servings. The whole recipe makes $n.';
  }

  @override
  String get eatenOfRecipe => '1 is the whole recipe, 0.5 is half of it.';

  @override
  String get wholeRecipe => 'All of it';

  @override
  String get dishes => 'Cooked';

  @override
  String get cookRecipe => 'I cooked this';

  @override
  String get cookHint =>
      'Enter what you used today. The recipe itself does not change.';

  @override
  String get cookedWeight => 'Cooked weight';

  @override
  String get cookedWeightHint => 'Optional. You can weigh it later too.';

  @override
  String get bowlsMade => 'How many bowls did it make?';

  @override
  String get bowlsMadeHint =>
      'Optional. Count the whole dish, including what is already eaten.';

  @override
  String get noDishes =>
      'Nothing cooked yet. Tap “I cooked this” on a recipe to start.';

  @override
  String get eatDish => 'Eat';

  @override
  String get weighDish => 'Weigh';

  @override
  String get reweighDish => 'Weigh again';

  @override
  String reweighHint(String left) {
    return 'What is left ($left) is spread over the new weight. Meals you already added do not change.';
  }

  @override
  String get finishDish => 'Finished';

  @override
  String dishFinished(String name) {
    return '“$name” is finished';
  }

  @override
  String get finishedDishes => 'Finished dishes';

  @override
  String get allEaten => 'All eaten';

  @override
  String get deleteDish => 'Delete cooked dish';

  @override
  String get deleteDishConfirm =>
      'This dish will be deleted. Meals you added from it stay as they are.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count bowls',
      one: '$count bowl',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Left: $amount';
  }

  @override
  String get byGrams => 'Grams';

  @override
  String get byBowls => 'Bowls';

  @override
  String get byShare => 'Share';

  @override
  String get gramsNeedWeight =>
      'Grams are off because the dish has not been weighed yet.';

  @override
  String get bowlsNeedCount =>
      'Bowls are off because it is not known how many the dish makes.';

  @override
  String get bowlsEaten => 'How many bowls?';

  @override
  String get shareOfLeft => 'How much of what is left?';

  @override
  String moreThanLeft(String amount) {
    return 'More than is left ($amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Only $amount is left. Add all of it instead?';
  }

  @override
  String get addAllLeft => 'Add what is left';

  @override
  String linkedMealNote(String name) {
    return 'From the cooked dish “$name”. Editing this meal does not change what is left of it.';
  }

  @override
  String get copiedWithoutDish =>
      'Not enough of the dish is left, so the copy was not taken from it.';

  @override
  String get vessels => 'My pots and bowls';

  @override
  String get vesselsHint =>
      'Save the empty weight once, and it is taken off when you weigh.';

  @override
  String get noVessels => 'No pots or bowls yet';

  @override
  String get addVessel => 'Add pot or bowl';

  @override
  String get editVessel => 'Edit pot or bowl';

  @override
  String get vesselName => 'Name';

  @override
  String get vesselWeight => 'Empty weight (g)';

  @override
  String get deleteVessel => 'Delete pot or bowl';

  @override
  String deleteVesselConfirm(String name) {
    return '“$name” will be deleted. Weights you already saved do not change.';
  }

  @override
  String get vessel => 'Pot or bowl';

  @override
  String get noVessel => 'None (net grams)';

  @override
  String get scaleTotal => 'Total on the scale (g)';

  @override
  String get netGrams => 'Net weight (g)';

  @override
  String netResult(String grams) {
    return 'Net: $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Must be more than the empty weight ($grams g)';
  }

  @override
  String get scaleDifference => 'Scale difference';

  @override
  String get scaleDifferenceHint =>
      'Works both ways: adding to the bowl or taking from the pot.';

  @override
  String get scaleBefore => 'Before (g)';

  @override
  String get scaleAfter => 'After (g)';

  @override
  String differenceResult(String grams) {
    return 'Difference: $grams g';
  }

  @override
  String get useDifference => 'Use';
}
