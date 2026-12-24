// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get navToday => 'Aujourd\'hui';

  @override
  String get navStats => 'Statistiques';

  @override
  String get navSettings => 'Paramètres';

  @override
  String get cancel => 'Annuler';

  @override
  String get delete => 'Supprimer';

  @override
  String get edit => 'Modifier';

  @override
  String get save => 'Enregistrer';

  @override
  String get saved => 'Enregistré !';

  @override
  String get add => 'Ajouter';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get dashTitle => 'Suivi Calorique';

  @override
  String get calories => 'Calories';

  @override
  String caloriesRemaining(String n) {
    return '$n kcal restantes';
  }

  @override
  String caloriesOver(String n) {
    return '$n kcal dépassées';
  }

  @override
  String get macros => 'Macros';

  @override
  String get protein => 'Protéines';

  @override
  String get carbs => 'Glucides';

  @override
  String get fat => 'Lipides';

  @override
  String get addMeal => 'Ajouter un repas';

  @override
  String get deleteMealTitle => 'Supprimer le repas';

  @override
  String get deleteMealConfirm =>
      'Êtes-vous sûr de vouloir supprimer ce repas ?';

  @override
  String streakDays(int n) {
    return 'Série de $n jours';
  }

  @override
  String streakDaysWeekly(int n) {
    return 'Série de $n jours 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return 'Série de $n jours 🏆';
  }

  @override
  String get streakRecord => 'Record';

  @override
  String get streakSubtitleGoalNotMet =>
      'Atteignez vos objectifs aujourd\'hui pour maintenir votre série !';

  @override
  String get streakSubtitleDay1 => 'Super départ ! Continuez demain !';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days jours de plus — série hebdomadaire !';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return 'Incroyable ! $days jours de plus — série mensuelle !';
  }

  @override
  String get streakSubtitleLegendary =>
      'Vous avez une série légendaire, continuez ! 🎉';

  @override
  String get waterTitle => 'Suivi de l\'eau';

  @override
  String get waterGoalReached => 'Objectif quotidien atteint ! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml restants';
  }

  @override
  String get cheatDayTitle => 'C\'est un Cheat Day !';

  @override
  String get cheatDayBannerBody =>
      'Ne vous souciez pas des macros aujourd\'hui, profitez-en ! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Objectifs et série protégés';

  @override
  String get cheatDayInactiveSubtitle =>
      'Faites une pause sans briser votre série';

  @override
  String get workout => 'Entraînement';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Jambes';

  @override
  String get workoutRest => 'Repos';

  @override
  String get workoutFullBody => 'Corps entier';

  @override
  String get workoutNone => 'Non défini';

  @override
  String get workoutLight => 'Exercice léger';

  @override
  String get workoutUpperBody => 'Haut du corps';

  @override
  String get workoutLowerBody => 'Bas du corps';

  @override
  String get mealBreakfast => 'Petit-déjeuner';

  @override
  String get mealLunch => 'Déjeuner';

  @override
  String get mealDinner => 'Dîner';

  @override
  String get mealSnack => 'Collation';

  @override
  String get mealExtra => 'Extra';

  @override
  String get editMeal => 'Modifier le repas';

  @override
  String get longPressRemove => '(appui long : supprimer)';

  @override
  String get barcode => 'Code-barres';

  @override
  String get barcodeSearching => 'Recherche dans la base de données...';

  @override
  String get barcodeScanHint => 'Scanner pour remplir automatiquement';

  @override
  String get barcodeClear => 'Effacer le code-barres';

  @override
  String get barcodeRescan => 'Rescanner';

  @override
  String get barcodeScan => 'Scanner';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Chargé depuis les favoris : Valeurs basées sur la portion/quantité sauvegardée (Multiplicateur : $qty).';
  }

  @override
  String get scanRefFromApi =>
      '🌐 Données API : Valeurs nutritionnelles basées sur 100g / 100ml. Saisissez la quantité en grammes.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 Données API : Valeurs nutritionnelles basées sur 1 portion ($size). Ajustez le multiplicateur en conséquence.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 Données API : Valeurs nutritionnelles basées sur 1 portion. Ajustez le multiplicateur en conséquence.';

  @override
  String get productNotFound =>
      'Produit introuvable dans la base de données. Saisissez les valeurs manuellement et ajoutez aux favoris.';

  @override
  String get mealName => 'Nom du repas';

  @override
  String get mealNameRequired => 'Le nom du repas ne peut pas être vide';

  @override
  String get category => 'Catégorie';

  @override
  String get quantityLabel => 'Quantité / Portion';

  @override
  String quantityMultiplied(String n) {
    return 'Valeurs totales multipliées par ${n}x';
  }

  @override
  String get singleServing => 'Portion unique';

  @override
  String get unitServing => 'portion';

  @override
  String get amountG => 'Quantité (g)';

  @override
  String get servingGramsLabel => '1 portion = … g';

  @override
  String get valuesForGramsLabel => 'Pour combien de g sont ces valeurs ?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'Les valeurs n\'ont pas changé, elles compteront pour $grams g';
  }

  @override
  String get nutritionValuesTotal => 'Valeurs nutritionnelles (total)';

  @override
  String get valuesFollowAmount =>
      'Les valeurs ci-dessous changent avec la quantité';

  @override
  String get mealTime => 'Heure du repas';

  @override
  String get selectTime => 'Choisir l\'heure';

  @override
  String get nutritionValues => 'Valeurs nutritionnelles (1 portion)';

  @override
  String get caloriesKcal => 'Calories (kcal)';

  @override
  String get proteinG => 'Protéines (g)';

  @override
  String get carbsG => 'Glucides (g)';

  @override
  String get fatG => 'Lipides (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Entrez un nombre valide';

  @override
  String get negativeNotAllowed =>
      'Les valeurs négatives ne sont pas autorisées';

  @override
  String fieldRequired(String field) {
    return '$field ne peut pas être vide';
  }

  @override
  String get addToFavorites => 'Ajouter aux favoris';

  @override
  String get addToFavoritesSub => 'Enregistrer pour un accès rapide';

  @override
  String get saveToFavoritesOnly =>
      'Enregistrer dans les favoris / modèle uniquement';

  @override
  String get savedAsTemplate => 'Enregistré dans les favoris comme modèle';

  @override
  String get scanBarcode => 'Scanner le code-barres';

  @override
  String get barcodeFrame => 'Alignez le code-barres dans le cadre';

  @override
  String get settings => 'Paramètres';

  @override
  String get dailyGoals => 'Objectifs quotidiens';

  @override
  String get calorieGoal => 'Objectif calorique (kcal)';

  @override
  String get saveGoals => 'Enregistrer les objectifs';

  @override
  String get cannotBeEmpty => 'Ne peut pas être vide';

  @override
  String get invalidValue => 'Valeur invalide';

  @override
  String get currentWeight => 'Poids actuel';

  @override
  String get startWeight => 'Départ';

  @override
  String get currentWeightLabel => 'Actuel';

  @override
  String get weightChange => 'Variation';

  @override
  String get todayWeight => 'Poids du jour (kg)';

  @override
  String get invalidWeightValue => 'Entrez une valeur de poids valide';

  @override
  String get appSettings => 'Paramètres de l\'application';

  @override
  String get showWorkoutTracking => 'Afficher le suivi d\'entraînement';

  @override
  String get showWorkoutTrackingSub =>
      'Affiche le sélecteur d\'entraînement sur l\'écran du jour et l\'onglet Entraînement. La désactivation ne supprime rien.';

  @override
  String get macrosToTrack => 'Macros à suivre';

  @override
  String get customNutrients => 'Nutriments personnalisés';

  @override
  String get customNutrientsSub =>
      'Définissez des nutriments supplémentaires comme les fibres, le sodium';

  @override
  String get newNutrientHint => 'Nouveau nutriment (ex : Fibres)';

  @override
  String get streakRules => 'Règles de série';

  @override
  String get streakRulesSub =>
      'Choisissez les objectifs à atteindre et la marge de flexibilité pour maintenir votre série.';

  @override
  String streakFlexibility(int pct) {
    return 'Flexibilité : $pct%';
  }

  @override
  String get calorieGoalLabel => 'Objectif calorique';

  @override
  String get calorieGoalRequired => 'L\'objectif calorique doit être atteint';

  @override
  String get proteinGoalLabel => 'Objectif protéines';

  @override
  String get proteinGoalRequired => 'L\'objectif protéines doit être atteint';

  @override
  String get carbsGoalLabel => 'Objectif glucides';

  @override
  String get carbsGoalRequired => 'L\'objectif glucides doit être atteint';

  @override
  String get fatGoalLabel => 'Objectif lipides';

  @override
  String get fatGoalRequired => 'L\'objectif lipides doit être atteint';

  @override
  String get dataManagement => 'Gestion des données';

  @override
  String get exportCsv => 'Exporter toutes les données (CSV)';

  @override
  String get exporting => 'Exportation en cours...';

  @override
  String exportFailed(String error) {
    return 'Échec de l\'exportation : $error';
  }

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get calorieHistory => 'Historique calorique (14 jours)';

  @override
  String get macroHistory => 'Historique des macros (7 jours)';

  @override
  String get macroPie => 'Répartition des macros du jour';

  @override
  String get weightTracking => 'Suivi du poids';

  @override
  String get noWeightData =>
      'Aucune donnée de poids.\nAjoutez votre poids dans les paramètres.';

  @override
  String get weightDataInsufficient =>
      'Au moins 2 mesures nécessaires pour le graphique.';

  @override
  String get workoutCorrelation =>
      'Entraînement – Corrélation macros (30 jours)';

  @override
  String get noWorkoutData =>
      'Aucune donnée d\'entraînement.\nSélectionnez un type depuis le tableau de bord.';

  @override
  String get waterStats => 'Statistiques eau (30 jours)';

  @override
  String get generalOverview => 'Vue d\'ensemble (30 jours)';

  @override
  String get noNutritionToday => 'Aucun repas enregistré aujourd\'hui.';

  @override
  String totalKcal(String kcal) {
    return 'Total : $kcal kcal';
  }

  @override
  String get dailyAvg => 'Moyenne quotidienne';

  @override
  String get noData => 'Pas de données';

  @override
  String get daysMetGoal => 'Jours avec objectif atteint';

  @override
  String get last30Days => '30 derniers jours';

  @override
  String get last90Days => '90 derniers jours';

  @override
  String get allTime => 'Tout';

  @override
  String get avgDailyCalories => 'Moy. calories / jour';

  @override
  String get avgDailyProtein => 'Moy. protéines / jour';

  @override
  String get avgDailyCarbs => 'Moy. glucides / jour';

  @override
  String get avgDailyFat => 'Moy. lipides / jour';

  @override
  String avgDailyCustom(String name) {
    return 'Moy. $name / jour';
  }

  @override
  String get excludingCheatDays => 'Cheat days exclus';

  @override
  String tooltipGoal(String value) {
    return 'Objectif : $value';
  }

  @override
  String workoutDays(int n) {
    return '($n jours)';
  }

  @override
  String daysCount(int n) {
    return '$n jours';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / jour';
  }

  @override
  String get confirm => 'Confirmer';

  @override
  String get backupJson => 'Sauvegarder (JSON)';

  @override
  String get backupJsonSub => 'Exporter toutes les données en fichier JSON';

  @override
  String get restoreJson => 'Restaurer (JSON)';

  @override
  String get restoreJsonSub =>
      'Importer des données depuis un fichier de sauvegarde JSON';

  @override
  String get backingUp => 'Sauvegarde en cours...';

  @override
  String get restoring => 'Restauration en cours...';

  @override
  String get backupSuccess =>
      'Sauvegarde prête — choisissez où enregistrer ou partager';

  @override
  String get restoreSuccess => 'Données restaurées avec succès';

  @override
  String get restoreInvalidFormat =>
      'Fichier de sauvegarde invalide. Sélectionnez une sauvegarde Besin valide.';

  @override
  String get restorePickCancelled => 'Aucun fichier sélectionné';

  @override
  String backupFailed(String error) {
    return 'Échec de la sauvegarde : $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Échec de la restauration : $error';
  }

  @override
  String get restoreConfirmTitle => 'Restaurer la sauvegarde ?';

  @override
  String get restoreConfirmBody =>
      'Vos données actuelles seront remplacées par la sauvegarde. Une copie de sécurité des données actuelles est créée avant.';

  @override
  String get barcodeServiceError =>
      'La base de données alimentaire ne répond pas pour le moment. Réessayez plus tard.';

  @override
  String get networkError =>
      'Erreur réseau. Vérifiez votre connexion Internet.';

  @override
  String get csvDate => 'Date';

  @override
  String get csvWorkout => 'Entraînement';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Eau (ml)';

  @override
  String get csvTotalCalories => 'Calories totales';

  @override
  String get csvTotalProtein => 'Protéines totales (g)';

  @override
  String get csvTotalCarbs => 'Glucides totaux (g)';

  @override
  String get csvTotalFat => 'Lipides totaux (g)';

  @override
  String get csvMealCategory => 'Catégorie de repas';

  @override
  String get csvMealName => 'Nom du repas';

  @override
  String get csvYes => 'Oui';

  @override
  String get csvNo => 'Non';

  @override
  String get navFoods => 'Mes Aliments';

  @override
  String get navWorkout => 'Entraînement';

  @override
  String get foodsFavoritesTab => 'Favoris';

  @override
  String get foodsRecipesTab => 'Recettes';

  @override
  String get categoryGeneral => 'Général';

  @override
  String get categoryBreakfastDefault => 'Petit-déjeuner';

  @override
  String get categoryProteinDefault => 'Protéine';

  @override
  String get categorySnacksDefault => 'Collations';

  @override
  String get addCategory => 'Ajouter une catégorie';

  @override
  String get categoryOrder => 'Ordre des catégories';

  @override
  String get manualOrder => 'Ordre manuel';

  @override
  String get alphabeticalOrder => 'Alphabétique';

  @override
  String get newestOrder => 'Plus récentes';

  @override
  String get oldestOrder => 'Plus anciennes';

  @override
  String get createSortPreset => 'Créer un ordre personnalisé';

  @override
  String get sortPresetName => 'Nom de l’ordre';

  @override
  String get reorderCategories => 'Réorganiser les catégories';

  @override
  String get noFoodsInCategory =>
      'Aucun aliment enregistré dans cette catégorie';

  @override
  String get renameCategory => 'Renommer la catégorie';

  @override
  String get deleteCategory => 'Supprimer la catégorie';

  @override
  String get deleteCategoryConfirm =>
      'Les aliments de cette catégorie seront déplacés vers Général.';

  @override
  String get categoryName => 'Nom de la catégorie';

  @override
  String get addFood => 'Ajouter un aliment';

  @override
  String get editFood => 'Modifier l’aliment';

  @override
  String get deleteFood => 'Supprimer l’aliment';

  @override
  String get deleteFoodConfirm =>
      'Cet aliment sera retiré de votre bibliothèque.';

  @override
  String get noSavedFoods => 'Aucun aliment enregistré pour l’instant';

  @override
  String foodCount(int count) {
    return '$count aliments';
  }

  @override
  String get addRecipe => 'Ajouter une recette';

  @override
  String get editRecipe => 'Modifier la recette';

  @override
  String get deleteRecipe => 'Supprimer la recette';

  @override
  String get deleteRecipeConfirm => 'Cette recette sera supprimée.';

  @override
  String get recipeName => 'Nom de la recette';

  @override
  String get ingredients => 'Ingrédients';

  @override
  String get addIngredient => 'Ajouter un ingrédient';

  @override
  String get pickFromFoods => 'Choisir parmi mes aliments';

  @override
  String get useRecipe => 'Utiliser la recette';

  @override
  String get logRecipe => 'Ajouter au jour';

  @override
  String get recipeTotal => 'Total';

  @override
  String get noRecipes => 'Aucune recette pour l’instant';

  @override
  String ingredientCount(int count) {
    return '$count ingrédients';
  }

  @override
  String get addMealGroup => 'Ajouter un repas';

  @override
  String get editMealGroup => 'Modifier le repas';

  @override
  String get mealGroupName => 'Nom du repas';

  @override
  String mealGroupItems(int count) {
    return '$count éléments';
  }

  @override
  String get addItem => 'Ajouter un élément';

  @override
  String get quickAddFood => 'Ajouter un aliment';

  @override
  String get fromRecipe => 'À partir d’une recette';

  @override
  String get addExercise => 'Ajouter un exercice';

  @override
  String get exerciseName => 'Nom de l’exercice';

  @override
  String get deleteExercise => 'Supprimer l’exercice';

  @override
  String get deleteExerciseConfirm =>
      'Cet exercice et ses séries seront supprimés.';

  @override
  String get sets => 'Séries';

  @override
  String get reps => 'Réps';

  @override
  String get weightKg => 'Poids (kg)';

  @override
  String get addSet => 'Ajouter une série';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'Aucun exercice enregistré';

  @override
  String get exerciseProgress => 'Progression';

  @override
  String get maxWeightChart => 'Poids max';

  @override
  String get totalVolumeChart => 'Volume total';

  @override
  String get exerciseHistory => 'Historique';

  @override
  String get notEnoughData =>
      'Pas encore assez de données — enregistrez cet exercice sur plusieurs jours.';

  @override
  String get savedExercises => 'Exercices enregistrés';

  @override
  String get saveExerciseTooltip => 'Enregistrer l\'exercice';

  @override
  String get unsaveExerciseTooltip => 'Retirer des enregistrés';

  @override
  String get exerciseSavedSnack => 'Exercice enregistré';

  @override
  String setsCount(int count) {
    return '$count séries';
  }

  @override
  String get aiFillTitle => 'Remplir avec l\'IA';

  @override
  String get aiFillSubtitle => 'Décrivez ou photographiez votre repas';

  @override
  String get aiPromptHint => 'ex. 2 œufs, 1 tranche de fromage blanc, 1 simit';

  @override
  String get aiPromptHintWithImage =>
      'Note facultative (ex. demi-portion, ~200 g)';

  @override
  String get aiCamera => 'Appareil photo';

  @override
  String get aiGallery => 'Galerie';

  @override
  String get aiAnalyze => 'Analyser';

  @override
  String get aiAnalyzing => 'Analyse en cours…';

  @override
  String get aiEstimateBanner =>
      '🤖 Estimation IA : les valeurs sont approximatives. Vérifiez-les avant d\'enregistrer.';

  @override
  String get aiPromptEmpty => 'Écrivez une description ou ajoutez une photo.';

  @override
  String get aiNotFood =>
      'Aucun aliment reconnu. Essayez une photo plus nette ou ajoutez une description.';

  @override
  String get aiRateLimited => 'Trop de requêtes. Réessayez dans une minute.';

  @override
  String get aiServiceError =>
      'Le service IA ne répond pas pour le moment. Réessayez plus tard.';

  @override
  String get aiImagePickFailed =>
      'Impossible d\'obtenir la photo. Vérifiez les autorisations appareil photo et photos.';

  @override
  String aiItemsAdded(int count) {
    return '$count aliments ajoutés. Vérifiez-les avant d\'enregistrer.';
  }

  @override
  String get restoreTooNew =>
      'Cette sauvegarde a été créée avec une version plus récente de Besin. Mettez l\'application à jour et réessayez.';

  @override
  String get initErrorBody =>
      'Vos données n\'ont pas pu être lues, mais elles n\'ont pas été supprimées. Ne désinstallez pas l\'application et n\'effacez pas ses données. Exportez les données brutes et conservez le fichier en lieu sûr.';

  @override
  String get exportRawData => 'Exporter les données brutes';

  @override
  String get damagedRecordsTitle =>
      'Certains enregistrements n\'ont pas pu être lus';

  @override
  String damagedRecordsBody(int count) {
    return 'Enregistrements endommagés ignorés : $count. Tout le reste a été chargé. Leur forme d\'origine est conservée et incluse dans vos sauvegardes JSON.';
  }

  @override
  String get weightHistory => 'Historique du poids';

  @override
  String get addWeight => 'Ajouter un poids';

  @override
  String get editWeight => 'Modifier le poids';

  @override
  String get bodyWeightKg => 'Poids corporel (kg)';

  @override
  String get weightDayTaken =>
      'Un poids existe déjà pour ce jour. L\'enregistrement le remplacera.';

  @override
  String get deleteWeight => 'Supprimer le poids';

  @override
  String deleteWeightConfirm(String date) {
    return 'Le poids du $date sera supprimé.';
  }

  @override
  String get safetyCopies => 'Copies de sécurité';

  @override
  String get safetyCopiesSub =>
      'Créées automatiquement avant une restauration. Les 3 plus récentes sont conservées.';

  @override
  String get noSafetyCopies => 'Aucune copie de sécurité';

  @override
  String get shareCopy => 'Partager la copie';

  @override
  String get restoreCopy => 'Restaurer la copie';

  @override
  String restoreCopyConfirm(String date) {
    return 'Vos données reviendront à la copie du $date. Une copie de sécurité des données actuelles est créée avant.';
  }

  @override
  String get csvShareSubject => 'Mes données Besin';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '« $name » sera retiré de vos exercices enregistrés. Les entraînements notés sont conservés.';
  }

  @override
  String get remainingNow => 'Reste actuel';

  @override
  String get remainingAfter => 'Reste après ajout';

  @override
  String amountOver(String amount) {
    return '$amount en trop';
  }

  @override
  String get draftKept => 'Brouillon conservé';

  @override
  String get draftRestored => 'Brouillon non enregistré restauré';

  @override
  String get draftCleared => 'Brouillon effacé';

  @override
  String get clearDraft => 'Effacer';

  @override
  String get undo => 'Annuler';

  @override
  String get unfinished => 'Inachevé';

  @override
  String get continueDraft => 'Continuer';

  @override
  String get unnamedMeal => 'Repas sans nom';

  @override
  String get unfinishedFood => 'Aliment inachevé';

  @override
  String get finishFoodFirst =>
      'Terminez ou supprimez d’abord l’aliment inachevé';

  @override
  String get saveFailed =>
      'Échec de l’enregistrement. Votre saisie est toujours dans le formulaire.';

  @override
  String get searchFoods => 'Rechercher un aliment';

  @override
  String get recentFoods => 'Mangés récemment';

  @override
  String get frequentFoods => 'Mangés souvent';

  @override
  String get noFoodsFound => 'Aucun aliment trouvé';

  @override
  String get copy => 'Copier';

  @override
  String get copyToWhichDay => 'Copier vers quel jour ?';

  @override
  String get fromPreviousDay => 'Depuis les repas d\'hier';

  @override
  String get changeNotSaved =>
      'Enregistrement impossible. Rien n\'a été modifié.';

  @override
  String mealCopied(String name, String date) {
    return '« $name » copié : $date';
  }

  @override
  String get autoBackup => 'Sauvegarde automatique';

  @override
  String get autoBackupSub => 'Une fois par jour, à l\'ouverture de l\'app';

  @override
  String get chooseBackupFolder => 'Choisir un dossier';

  @override
  String get chooseBackupFolderHint =>
      'Créez un dossier nommé Besin dans Documents et choisissez-le. Android n\'autorise ni le dossier principal du téléphone ni le dossier Download lui-même.';

  @override
  String get chooseBackupFolderAgain => 'Choisir à nouveau le dossier';

  @override
  String get backupFolder => 'Dossier';

  @override
  String get lastAutoBackup => 'Dernière sauvegarde réussie';

  @override
  String get autoBackupNone => 'Aucune sauvegarde';

  @override
  String get autoBackupDone => 'Sauvegarde enregistrée';

  @override
  String get autoBackupNoRecords => 'Il n\'y a encore rien à sauvegarder';

  @override
  String get autoBackupFailed => 'La dernière sauvegarde a échoué';

  @override
  String get backUpNow => 'Sauvegarder maintenant';

  @override
  String get shareLastBackup => 'Partager la dernière sauvegarde';

  @override
  String get shareLastBackupHint =>
      'Ce dossier se trouve sur votre téléphone. Si vous le perdez, la sauvegarde l\'est aussi ; envoyez-la ailleurs de temps en temps.';

  @override
  String get backupFolderMissing => 'Le dossier n\'existe plus.';

  @override
  String get backupPermissionLost =>
      'L\'app n\'a plus accès au dossier. Il a peut-être été supprimé ou déplacé.';

  @override
  String get backupNoSpace => 'Il n\'y a pas assez d\'espace sur le téléphone.';

  @override
  String get backupNotVerified =>
      'Le fichier écrit ne correspondait pas à vos données.';

  @override
  String get backupNoPicker =>
      'Aucune app de ce téléphone ne permet de choisir un dossier.';

  @override
  String get backupOtherProblem =>
      'La sauvegarde n\'a pas pu être écrite dans le dossier.';

  @override
  String get autoBackupWarning =>
      'Aucune sauvegarde automatique depuis 3 jours';

  @override
  String get autoBackupWarningHint =>
      'Voir Sauvegarde automatique dans les paramètres.';

  @override
  String get waterGoalMl => 'Eau (ml)';

  @override
  String get waterGlassMl => 'Verre (ml)';

  @override
  String valueBetween(int min, int max) {
    return 'De $min à $max';
  }

  @override
  String get move => 'Déplacer';

  @override
  String get moveToWhichDay => 'Déplacer vers quel jour ?';

  @override
  String mealMoved(String name, String date) {
    return '« $name » déplacé : $date';
  }

  @override
  String get weightMeasurement => 'Mesure';

  @override
  String get weightAverage7 => 'Moyenne sur 7 jours';

  @override
  String get weekSummary => 'Résumé de la semaine';

  @override
  String get thisWeek => 'Cette semaine';

  @override
  String get lastWeek => 'Semaine dernière';

  @override
  String get weekEarlier => 'Semaine précédente';

  @override
  String get weekLater => 'Semaine suivante';

  @override
  String get weekAvgWater => 'Eau quotidienne moy.';

  @override
  String get weekWeightChange => 'Évolution du poids';

  @override
  String get weekWorkoutDays => 'Jours d\'entraînement';

  @override
  String get weekAveragedDays => 'Jours dans la moyenne';

  @override
  String get weekSummaryNote =>
      'Les moyennes excluent aujourd\'hui, les cheat days et les jours sans donnée. Les jours d\'objectif atteint suivent la règle de ta série : les cheat days comptent.';

  @override
  String get replaceFoodTitle => 'Remplacer l’aliment enregistré ?';

  @override
  String replaceFoodBody(String name) {
    return '« $name » est déjà enregistré avec d’autres valeurs. L’enregistrement les remplacera.';
  }

  @override
  String get replace => 'Remplacer';

  @override
  String get recipeServings => 'Combien de portions donne-t-elle ?';

  @override
  String get recipeServingsHint =>
      'Facultatif. Vous pourrez ensuite saisir la quantité mangée en portions.';

  @override
  String get eatenAmount => 'Quelle quantité avez-vous mangée ?';

  @override
  String eatenInServings(String n) {
    return 'En portions. La recette entière en donne $n.';
  }

  @override
  String get eatenOfRecipe =>
      '1 correspond à la recette entière, 0,5 à la moitié.';

  @override
  String get wholeRecipe => 'Tout';

  @override
  String get dishes => 'Cuisinés';

  @override
  String get cookRecipe => 'Cuisiné';

  @override
  String get cookHint =>
      'Indiquez les quantités utilisées aujourd’hui. La recette ne change pas.';

  @override
  String get cookedWeight => 'Poids après cuisson';

  @override
  String get cookedWeightHint =>
      'Facultatif. Vous pourrez aussi peser plus tard.';

  @override
  String get bowlsMade => 'Combien de bols cela a-t-il donné ?';

  @override
  String get bowlsMadeHint =>
      'Facultatif. Comptez tout le plat, y compris ce qui est déjà mangé.';

  @override
  String get noDishes =>
      'Rien de cuisiné pour l’instant. Touchez « Cuisiné » sur une recette.';

  @override
  String get eatDish => 'Manger';

  @override
  String get weighDish => 'Peser';

  @override
  String get reweighDish => 'Peser à nouveau';

  @override
  String reweighHint(String left) {
    return 'Ce qui reste ($left) est réparti sur le nouveau poids. Les repas déjà ajoutés ne changent pas.';
  }

  @override
  String get finishDish => 'Terminé';

  @override
  String dishFinished(String name) {
    return '« $name » est terminé';
  }

  @override
  String get finishedDishes => 'Plats terminés';

  @override
  String get allEaten => 'Tout a été mangé';

  @override
  String get deleteDish => 'Supprimer le plat';

  @override
  String get deleteDishConfirm =>
      'Ce plat sera supprimé. Les repas ajoutés à partir de lui restent inchangés.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count bols',
      one: '$count bol',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Reste : $amount';
  }

  @override
  String get byGrams => 'Grammes';

  @override
  String get byBowls => 'Bols';

  @override
  String get byShare => 'Part';

  @override
  String get gramsNeedWeight =>
      'Les grammes sont désactivés : le plat n’a pas encore été pesé.';

  @override
  String get bowlsNeedCount =>
      'Les bols sont désactivés : leur nombre n’est pas indiqué.';

  @override
  String get bowlsEaten => 'Combien de bols ?';

  @override
  String get shareOfLeft => 'Quelle part de ce qui reste ?';

  @override
  String moreThanLeft(String amount) {
    return 'Plus que ce qui reste ($amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Il ne reste que $amount. Ajouter tout le reste ?';
  }

  @override
  String get addAllLeft => 'Ajouter le reste';

  @override
  String linkedMealNote(String name) {
    return 'Vient du plat cuisiné « $name ». Modifier ce repas ne change pas ce qui en reste.';
  }

  @override
  String get copiedWithoutDish =>
      'Il ne reste pas assez du plat : la copie n’en a pas été déduite.';

  @override
  String get vessels => 'Mes récipients';

  @override
  String get vesselsHint =>
      'Enregistrez le poids à vide, il sera déduit à la pesée.';

  @override
  String get noVessels => 'Aucun récipient';

  @override
  String get addVessel => 'Ajouter un récipient';

  @override
  String get editVessel => 'Modifier le récipient';

  @override
  String get vesselName => 'Nom';

  @override
  String get vesselWeight => 'Poids à vide (g)';

  @override
  String get deleteVessel => 'Supprimer le récipient';

  @override
  String deleteVesselConfirm(String name) {
    return '« $name » sera supprimé. Les poids déjà enregistrés ne changent pas.';
  }

  @override
  String get vessel => 'Récipient';

  @override
  String get noVessel => 'Aucun (poids net)';

  @override
  String get scaleTotal => 'Total sur la balance (g)';

  @override
  String get netGrams => 'Poids net (g)';

  @override
  String netResult(String grams) {
    return 'Net : $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Doit dépasser le poids à vide ($grams g)';
  }

  @override
  String get scaleDifference => 'Différence de balance';

  @override
  String get scaleDifferenceHint =>
      'Fonctionne dans les deux sens : ajouter ou retirer.';

  @override
  String get scaleBefore => 'Avant (g)';

  @override
  String get scaleAfter => 'Après (g)';

  @override
  String differenceResult(String grams) {
    return 'Différence : $grams g';
  }

  @override
  String get useDifference => 'Utiliser';
}
