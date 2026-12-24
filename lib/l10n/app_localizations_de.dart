// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get navToday => 'Heute';

  @override
  String get navStats => 'Statistiken';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get save => 'Speichern';

  @override
  String get saved => 'Gespeichert!';

  @override
  String get add => 'Hinzufügen';

  @override
  String get today => 'Heute';

  @override
  String get dashTitle => 'Kalorienverfolgung';

  @override
  String get calories => 'Kalorien';

  @override
  String caloriesRemaining(String n) {
    return '$n kcal verbleibend';
  }

  @override
  String caloriesOver(String n) {
    return '$n kcal überschritten';
  }

  @override
  String get macros => 'Makros';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Kohlenhydrate';

  @override
  String get fat => 'Fett';

  @override
  String get addMeal => 'Mahlzeit hinzufügen';

  @override
  String get deleteMealTitle => 'Mahlzeit löschen';

  @override
  String get deleteMealConfirm =>
      'Möchten Sie diese Mahlzeit wirklich löschen?';

  @override
  String streakDays(int n) {
    return '$n Tage Serie';
  }

  @override
  String streakDaysWeekly(int n) {
    return '$n Tage Serie 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return '$n Tage Serie 🏆';
  }

  @override
  String get streakRecord => 'Rekord';

  @override
  String get streakSubtitleGoalNotMet =>
      'Erreiche heute deine Ziele, um die Serie fortzusetzen!';

  @override
  String get streakSubtitleDay1 => 'Super Start! Mach morgen weiter!';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days Tage mehr — wöchentliche Serie!';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return 'Fantastisch! $days Tage mehr — monatliche Serie!';
  }

  @override
  String get streakSubtitleLegendary =>
      'Du hast eine legendäre Serie, weiter so! 🎉';

  @override
  String get waterTitle => 'Wasserverfolgung';

  @override
  String get waterGoalReached => 'Tagesziel erreicht! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml verbleibend';
  }

  @override
  String get cheatDayTitle => 'Heute ist Cheat Day!';

  @override
  String get cheatDayBannerBody =>
      'Kein Stress mit Makros heute, genieße es! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Ziele und Serie sind geschützt';

  @override
  String get cheatDayInactiveSubtitle =>
      'Pause machen ohne die Serie zu brechen';

  @override
  String get workout => 'Training';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Beine';

  @override
  String get workoutRest => 'Ruhetag';

  @override
  String get workoutFullBody => 'Ganzkörper';

  @override
  String get workoutNone => 'Nicht festgelegt';

  @override
  String get workoutLight => 'Leichtes Training';

  @override
  String get workoutUpperBody => 'Oberkörper';

  @override
  String get workoutLowerBody => 'Unterkörper';

  @override
  String get mealBreakfast => 'Frühstück';

  @override
  String get mealLunch => 'Mittagessen';

  @override
  String get mealDinner => 'Abendessen';

  @override
  String get mealSnack => 'Snack';

  @override
  String get mealExtra => 'Extra';

  @override
  String get editMeal => 'Mahlzeit bearbeiten';

  @override
  String get longPressRemove => '(lang drücken: entfernen)';

  @override
  String get barcode => 'Barcode';

  @override
  String get barcodeSearching => 'Produktdatenbank wird durchsucht...';

  @override
  String get barcodeScanHint => 'Scannen zum automatischen Ausfüllen';

  @override
  String get barcodeClear => 'Barcode löschen';

  @override
  String get barcodeRescan => 'Erneut scannen';

  @override
  String get barcodeScan => 'Scannen';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Aus Favoriten geladen: Werte basieren auf gespeicherter Portion/Menge (Multiplikator: $qty).';
  }

  @override
  String get scanRefFromApi =>
      '🌐 API-Daten: Nährwerte basieren auf 100g / 100ml Referenz. Menge in Gramm eingeben.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 API-Daten: Nährwerte basieren auf 1 Portion ($size). Multiplikator entsprechend anpassen.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 API-Daten: Nährwerte basieren auf 1 Portion. Multiplikator entsprechend anpassen.';

  @override
  String get productNotFound =>
      'Produkt nicht in der Datenbank gefunden. Werte manuell eingeben und zu Favoriten hinzufügen.';

  @override
  String get mealName => 'Mahlzeitname';

  @override
  String get mealNameRequired => 'Mahlzeitname darf nicht leer sein';

  @override
  String get category => 'Kategorie';

  @override
  String get quantityLabel => 'Menge / Portion';

  @override
  String quantityMultiplied(String n) {
    return 'Gesamtwerte mit ${n}x multipliziert';
  }

  @override
  String get singleServing => 'Einzelne Portion';

  @override
  String get unitServing => 'Portion';

  @override
  String get amountG => 'Menge (g)';

  @override
  String get servingGramsLabel => '1 Portion = … g';

  @override
  String get valuesForGramsLabel => 'Für wie viel g gelten diese Werte?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'Die Werte wurden nicht geändert und gelten dann für $grams g';
  }

  @override
  String get nutritionValuesTotal => 'Nährwerte (gesamt)';

  @override
  String get valuesFollowAmount => 'Die Werte unten ändern sich mit der Menge';

  @override
  String get mealTime => 'Mahlzeitzeit';

  @override
  String get selectTime => 'Zeit auswählen';

  @override
  String get nutritionValues => 'Nährwerte (1 Portion)';

  @override
  String get caloriesKcal => 'Kalorien (kcal)';

  @override
  String get proteinG => 'Protein (g)';

  @override
  String get carbsG => 'Kohlenhydrate (g)';

  @override
  String get fatG => 'Fett (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Gültige Zahl eingeben';

  @override
  String get negativeNotAllowed => 'Negative Werte nicht erlaubt';

  @override
  String fieldRequired(String field) {
    return '$field darf nicht leer sein';
  }

  @override
  String get addToFavorites => 'Zu Favoriten hinzufügen';

  @override
  String get addToFavoritesSub => 'Für schnellen Zugriff speichern';

  @override
  String get saveToFavoritesOnly => 'Nur in Favoriten / Vorlage speichern';

  @override
  String get savedAsTemplate => 'Als Vorlage in Favoriten gespeichert';

  @override
  String get scanBarcode => 'Barcode scannen';

  @override
  String get barcodeFrame => 'Barcode im Rahmen ausrichten';

  @override
  String get settings => 'Einstellungen';

  @override
  String get dailyGoals => 'Tagesziele';

  @override
  String get calorieGoal => 'Kalorienziel (kcal)';

  @override
  String get saveGoals => 'Ziele speichern';

  @override
  String get cannotBeEmpty => 'Darf nicht leer sein';

  @override
  String get invalidValue => 'Ungültiger Wert';

  @override
  String get currentWeight => 'Aktuelles Gewicht';

  @override
  String get startWeight => 'Start';

  @override
  String get currentWeightLabel => 'Aktuell';

  @override
  String get weightChange => 'Änderung';

  @override
  String get todayWeight => 'Heutiges Gewicht (kg)';

  @override
  String get invalidWeightValue => 'Gültigen Gewichtswert eingeben';

  @override
  String get appSettings => 'App-Einstellungen';

  @override
  String get showWorkoutTracking => 'Trainingsverfolgung anzeigen';

  @override
  String get showWorkoutTrackingSub =>
      'Zeigt die Trainingsauswahl auf dem Heute-Bildschirm und den Trainings-Tab. Beim Ausschalten wird nichts gelöscht.';

  @override
  String get macrosToTrack => 'Zu verfolgende Makros';

  @override
  String get customNutrients => 'Benutzerdefinierte Nährstoffe';

  @override
  String get customNutrientsSub =>
      'Zusätzliche Nährstoffe wie Ballaststoffe, Natrium definieren';

  @override
  String get newNutrientHint => 'Neuer Nährstoff (z.B.: Ballaststoffe)';

  @override
  String get streakRules => 'Serie-Regeln';

  @override
  String get streakRulesSub =>
      'Wählen Sie, welche Ziele erreicht werden müssen, um Ihre tägliche Serie aufrechtzuerhalten.';

  @override
  String streakFlexibility(int pct) {
    return 'Zielflexibilität: $pct%';
  }

  @override
  String get calorieGoalLabel => 'Kalorienziel';

  @override
  String get calorieGoalRequired => 'Kalorienziel muss erreicht werden';

  @override
  String get proteinGoalLabel => 'Proteinziel';

  @override
  String get proteinGoalRequired => 'Proteinziel muss erreicht werden';

  @override
  String get carbsGoalLabel => 'Kohlenhydratziel';

  @override
  String get carbsGoalRequired => 'Kohlenhydratziel muss erreicht werden';

  @override
  String get fatGoalLabel => 'Fettziel';

  @override
  String get fatGoalRequired => 'Fettziel muss erreicht werden';

  @override
  String get dataManagement => 'Datenverwaltung';

  @override
  String get exportCsv => 'Alle Daten exportieren (CSV)';

  @override
  String get exporting => 'Wird exportiert...';

  @override
  String exportFailed(String error) {
    return 'Export fehlgeschlagen: $error';
  }

  @override
  String get statsTitle => 'Statistiken';

  @override
  String get calorieHistory => 'Kalorienhistorie (14 Tage)';

  @override
  String get macroHistory => 'Makrohistorie (7 Tage)';

  @override
  String get macroPie => 'Tägliche Makroverteilung';

  @override
  String get weightTracking => 'Gewichtsverfolgung';

  @override
  String get noWeightData =>
      'Noch keine Gewichtsdaten.\nGewicht in den Einstellungen hinzufügen.';

  @override
  String get weightDataInsufficient =>
      'Mindestens 2 Messungen für das Diagramm erforderlich.';

  @override
  String get workoutCorrelation => 'Training – Makro-Korrelation (30 Tage)';

  @override
  String get noWorkoutData =>
      'Keine Trainingsdaten.\nTrainingstyp im Dashboard auswählen.';

  @override
  String get waterStats => 'Wasserstatistiken (30 Tage)';

  @override
  String get generalOverview => 'Allgemeiner Überblick (30 Tage)';

  @override
  String get noNutritionToday => 'Heute noch keine Ernährung erfasst.';

  @override
  String totalKcal(String kcal) {
    return 'Gesamt: $kcal kcal';
  }

  @override
  String get dailyAvg => 'Tagesdurchschnitt';

  @override
  String get noData => 'Keine Daten';

  @override
  String get daysMetGoal => 'Tage mit erreichtem Ziel';

  @override
  String get last30Days => 'Letzte 30 Tage';

  @override
  String get last90Days => 'Letzte 90 Tage';

  @override
  String get allTime => 'Gesamt';

  @override
  String get avgDailyCalories => 'Ø Tägliche Kalorien';

  @override
  String get avgDailyProtein => 'Ø Tägliches Protein';

  @override
  String get avgDailyCarbs => 'Ø Tägliche Kohlenhydrate';

  @override
  String get avgDailyFat => 'Ø Tägliches Fett';

  @override
  String avgDailyCustom(String name) {
    return 'Ø Tägliches $name';
  }

  @override
  String get excludingCheatDays => 'Cheat Days ausgeschlossen';

  @override
  String tooltipGoal(String value) {
    return 'Ziel: $value';
  }

  @override
  String workoutDays(int n) {
    return '($n Tage)';
  }

  @override
  String daysCount(int n) {
    return '$n Tage';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / Tag';
  }

  @override
  String get confirm => 'Bestätigen';

  @override
  String get backupJson => 'Sichern (JSON)';

  @override
  String get backupJsonSub => 'Alle Daten als JSON-Sicherungsdatei exportieren';

  @override
  String get restoreJson => 'Wiederherstellen (JSON)';

  @override
  String get restoreJsonSub => 'Daten aus JSON-Sicherungsdatei importieren';

  @override
  String get backingUp => 'Wird gesichert...';

  @override
  String get restoring => 'Wird wiederhergestellt...';

  @override
  String get backupSuccess =>
      'Sicherung bereit — Speicher- oder Freigabeort wählen';

  @override
  String get restoreSuccess => 'Daten erfolgreich wiederhergestellt';

  @override
  String get restoreInvalidFormat =>
      'Ungültige Sicherungsdatei. Bitte eine gültige Besin-Sicherung auswählen.';

  @override
  String get restorePickCancelled => 'Keine Datei ausgewählt';

  @override
  String backupFailed(String error) {
    return 'Sicherung fehlgeschlagen: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Wiederherstellung fehlgeschlagen: $error';
  }

  @override
  String get restoreConfirmTitle => 'Sicherung wiederherstellen?';

  @override
  String get restoreConfirmBody =>
      'Deine aktuellen Daten werden durch die Sicherung überschrieben. Vorher wird eine Sicherheitskopie der aktuellen Daten erstellt.';

  @override
  String get barcodeServiceError =>
      'Die Lebensmitteldatenbank antwortet gerade nicht. Bitte später erneut versuchen.';

  @override
  String get networkError => 'Netzwerkfehler. Bitte Internetverbindung prüfen.';

  @override
  String get csvDate => 'Datum';

  @override
  String get csvWorkout => 'Training';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Wasser (ml)';

  @override
  String get csvTotalCalories => 'Gesamtkalorien';

  @override
  String get csvTotalProtein => 'Gesamtprotein (g)';

  @override
  String get csvTotalCarbs => 'Gesamtkohlenhydrate (g)';

  @override
  String get csvTotalFat => 'Gesamtfett (g)';

  @override
  String get csvMealCategory => 'Mahlzeitkategorie';

  @override
  String get csvMealName => 'Mahlzeitname';

  @override
  String get csvYes => 'Ja';

  @override
  String get csvNo => 'Nein';

  @override
  String get navFoods => 'Meine Lebensmittel';

  @override
  String get navWorkout => 'Training';

  @override
  String get foodsFavoritesTab => 'Favoriten';

  @override
  String get foodsRecipesTab => 'Rezepte';

  @override
  String get categoryGeneral => 'Allgemein';

  @override
  String get categoryBreakfastDefault => 'Frühstück';

  @override
  String get categoryProteinDefault => 'Protein';

  @override
  String get categorySnacksDefault => 'Snacks';

  @override
  String get addCategory => 'Kategorie hinzufügen';

  @override
  String get categoryOrder => 'Kategorienreihenfolge';

  @override
  String get manualOrder => 'Manuelle Reihenfolge';

  @override
  String get alphabeticalOrder => 'Alphabetisch';

  @override
  String get newestOrder => 'Neueste';

  @override
  String get oldestOrder => 'Älteste';

  @override
  String get createSortPreset => 'Eigene Reihenfolge erstellen';

  @override
  String get sortPresetName => 'Name der Reihenfolge';

  @override
  String get reorderCategories => 'Kategorien sortieren';

  @override
  String get noFoodsInCategory =>
      'Keine gespeicherten Lebensmittel in dieser Kategorie';

  @override
  String get renameCategory => 'Kategorie umbenennen';

  @override
  String get deleteCategory => 'Kategorie löschen';

  @override
  String get deleteCategoryConfirm =>
      'Lebensmittel dieser Kategorie werden nach Allgemein verschoben.';

  @override
  String get categoryName => 'Kategoriename';

  @override
  String get addFood => 'Lebensmittel hinzufügen';

  @override
  String get editFood => 'Lebensmittel bearbeiten';

  @override
  String get deleteFood => 'Lebensmittel löschen';

  @override
  String get deleteFoodConfirm =>
      'Dieses Lebensmittel wird aus deiner Bibliothek entfernt.';

  @override
  String get noSavedFoods => 'Noch keine gespeicherten Lebensmittel';

  @override
  String foodCount(int count) {
    return '$count Lebensmittel';
  }

  @override
  String get addRecipe => 'Rezept hinzufügen';

  @override
  String get editRecipe => 'Rezept bearbeiten';

  @override
  String get deleteRecipe => 'Rezept löschen';

  @override
  String get deleteRecipeConfirm => 'Dieses Rezept wird gelöscht.';

  @override
  String get recipeName => 'Rezeptname';

  @override
  String get ingredients => 'Zutaten';

  @override
  String get addIngredient => 'Zutat hinzufügen';

  @override
  String get pickFromFoods => 'Aus meinen Lebensmitteln wählen';

  @override
  String get useRecipe => 'Rezept verwenden';

  @override
  String get logRecipe => 'Zum Tag hinzufügen';

  @override
  String get recipeTotal => 'Gesamt';

  @override
  String get noRecipes => 'Noch keine Rezepte';

  @override
  String ingredientCount(int count) {
    return '$count Zutaten';
  }

  @override
  String get addMealGroup => 'Mahlzeit hinzufügen';

  @override
  String get editMealGroup => 'Mahlzeit bearbeiten';

  @override
  String get mealGroupName => 'Name der Mahlzeit';

  @override
  String mealGroupItems(int count) {
    return '$count Einträge';
  }

  @override
  String get addItem => 'Eintrag hinzufügen';

  @override
  String get quickAddFood => 'Lebensmittel hinzufügen';

  @override
  String get fromRecipe => 'Aus Rezept';

  @override
  String get addExercise => 'Übung hinzufügen';

  @override
  String get exerciseName => 'Übungsname';

  @override
  String get deleteExercise => 'Übung löschen';

  @override
  String get deleteExerciseConfirm =>
      'Diese Übung und ihre Sätze werden gelöscht.';

  @override
  String get sets => 'Sätze';

  @override
  String get reps => 'Wdh.';

  @override
  String get weightKg => 'Gewicht (kg)';

  @override
  String get addSet => 'Satz hinzufügen';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'Keine Übungen erfasst';

  @override
  String get exerciseProgress => 'Fortschritt';

  @override
  String get maxWeightChart => 'Max. Gewicht';

  @override
  String get totalVolumeChart => 'Gesamtvolumen';

  @override
  String get exerciseHistory => 'Verlauf';

  @override
  String get notEnoughData =>
      'Noch nicht genug Daten — erfasse diese Übung an einigen Tagen.';

  @override
  String get savedExercises => 'Gespeicherte Übungen';

  @override
  String get saveExerciseTooltip => 'Übung speichern';

  @override
  String get unsaveExerciseTooltip => 'Aus Gespeicherten entfernen';

  @override
  String get exerciseSavedSnack => 'Übung gespeichert';

  @override
  String setsCount(int count) {
    return '$count Sätze';
  }

  @override
  String get aiFillTitle => 'Mit KI ausfüllen';

  @override
  String get aiFillSubtitle => 'Beschreibe oder fotografiere dein Essen';

  @override
  String get aiPromptHint => 'z. B. 2 Eier, 1 Scheibe Weißkäse, 1 Simit';

  @override
  String get aiPromptHintWithImage =>
      'Optionale Notiz (z. B. halbe Portion, ~200 g)';

  @override
  String get aiCamera => 'Kamera';

  @override
  String get aiGallery => 'Galerie';

  @override
  String get aiAnalyze => 'Analysieren';

  @override
  String get aiAnalyzing => 'Wird analysiert…';

  @override
  String get aiEstimateBanner =>
      '🤖 KI-Schätzung: Die Werte sind ungefähr. Vor dem Speichern prüfen.';

  @override
  String get aiPromptEmpty =>
      'Schreibe eine Beschreibung oder füge ein Foto hinzu.';

  @override
  String get aiNotFood =>
      'Kein Essen erkannt. Versuche ein klareres Foto oder füge eine Beschreibung hinzu.';

  @override
  String get aiRateLimited =>
      'Zu viele Anfragen. Bitte in einer Minute erneut versuchen.';

  @override
  String get aiServiceError =>
      'Der KI-Dienst antwortet gerade nicht. Bitte später erneut versuchen.';

  @override
  String get aiImagePickFailed =>
      'Foto konnte nicht geladen werden. Kamera- und Fotoberechtigungen prüfen.';

  @override
  String aiItemsAdded(int count) {
    return '$count Lebensmittel hinzugefügt. Vor dem Speichern prüfen.';
  }

  @override
  String get restoreTooNew =>
      'Diese Sicherung wurde mit einer neueren Version von Besin erstellt. Bitte die App aktualisieren und erneut versuchen.';

  @override
  String get initErrorBody =>
      'Deine Daten konnten nicht gelesen werden, wurden aber nicht gelöscht. Deinstalliere die App nicht und lösche ihre Daten nicht. Exportiere die Rohdaten und bewahre die Datei sicher auf.';

  @override
  String get exportRawData => 'Rohdaten exportieren';

  @override
  String get damagedRecordsTitle =>
      'Einige Einträge konnten nicht gelesen werden';

  @override
  String damagedRecordsBody(int count) {
    return 'Ausgelassene beschädigte Einträge: $count. Alles andere wurde geladen. Ihre Originalform bleibt erhalten und ist in deinen JSON-Sicherungen enthalten.';
  }

  @override
  String get weightHistory => 'Gewichtsverlauf';

  @override
  String get addWeight => 'Gewicht hinzufügen';

  @override
  String get editWeight => 'Gewicht bearbeiten';

  @override
  String get bodyWeightKg => 'Körpergewicht (kg)';

  @override
  String get weightDayTaken =>
      'Für diesen Tag gibt es bereits ein Gewicht. Beim Speichern wird es ersetzt.';

  @override
  String get deleteWeight => 'Gewicht löschen';

  @override
  String deleteWeightConfirm(String date) {
    return 'Das Gewicht vom $date wird gelöscht.';
  }

  @override
  String get safetyCopies => 'Sicherheitskopien';

  @override
  String get safetyCopiesSub =>
      'Werden automatisch vor dem Wiederherstellen erstellt. Die neuesten 3 bleiben erhalten.';

  @override
  String get noSafetyCopies => 'Noch keine Sicherheitskopien';

  @override
  String get shareCopy => 'Kopie teilen';

  @override
  String get restoreCopy => 'Kopie wiederherstellen';

  @override
  String restoreCopyConfirm(String date) {
    return 'Deine Daten werden auf die Kopie vom $date zurückgesetzt. Vorher wird eine Sicherheitskopie der aktuellen Daten erstellt.';
  }

  @override
  String get csvShareSubject => 'Meine Besin-Daten';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '„$name“ wird aus den gespeicherten Übungen entfernt. Eingetragene Trainings bleiben erhalten.';
  }

  @override
  String get remainingNow => 'Jetzt übrig';

  @override
  String get remainingAfter => 'Danach übrig';

  @override
  String amountOver(String amount) {
    return '$amount darüber';
  }

  @override
  String get draftKept => 'Entwurf behalten';

  @override
  String get draftRestored => 'Nicht gespeicherter Entwurf wiederhergestellt';

  @override
  String get draftCleared => 'Entwurf verworfen';

  @override
  String get clearDraft => 'Verwerfen';

  @override
  String get undo => 'Rückgängig';

  @override
  String get unfinished => 'Nicht abgeschlossen';

  @override
  String get continueDraft => 'Fortsetzen';

  @override
  String get unnamedMeal => 'Unbenannte Mahlzeit';

  @override
  String get unfinishedFood => 'Nicht abgeschlossenes Lebensmittel';

  @override
  String get finishFoodFirst =>
      'Schließen Sie zuerst das offene Lebensmittel ab oder entfernen Sie es';

  @override
  String get saveFailed =>
      'Speichern fehlgeschlagen. Ihre Eingaben sind noch im Formular.';

  @override
  String get searchFoods => 'Lebensmittel suchen';

  @override
  String get recentFoods => 'Zuletzt gegessen';

  @override
  String get frequentFoods => 'Oft gegessen';

  @override
  String get noFoodsFound => 'Keine Lebensmittel gefunden';

  @override
  String get copy => 'Kopieren';

  @override
  String get copyToWhichDay => 'Auf welchen Tag kopieren?';

  @override
  String get fromPreviousDay => 'Aus den Mahlzeiten von gestern';

  @override
  String get changeNotSaved =>
      'Konnte nicht gespeichert werden. Es wurde nichts geändert.';

  @override
  String mealCopied(String name, String date) {
    return '„$name“ kopiert: $date';
  }

  @override
  String get autoBackup => 'Automatische Sicherung';

  @override
  String get autoBackupSub => 'Einmal am Tag, wenn du die App öffnest';

  @override
  String get chooseBackupFolder => 'Ordner wählen';

  @override
  String get chooseBackupFolderHint =>
      'Erstelle in „Dokumente“ einen Ordner namens Besin und wähle ihn aus. Den Hauptordner des Telefons und den Download-Ordner selbst lässt Android nicht zu.';

  @override
  String get chooseBackupFolderAgain => 'Ordner neu wählen';

  @override
  String get backupFolder => 'Ordner';

  @override
  String get lastAutoBackup => 'Letzte erfolgreiche Sicherung';

  @override
  String get autoBackupNone => 'Noch keine Sicherung';

  @override
  String get autoBackupDone => 'Sicherung gespeichert';

  @override
  String get autoBackupNoRecords => 'Es gibt noch nichts zu sichern';

  @override
  String get autoBackupFailed => 'Die letzte Sicherung ist fehlgeschlagen';

  @override
  String get backUpNow => 'Jetzt sichern';

  @override
  String get shareLastBackup => 'Letzte Sicherung teilen';

  @override
  String get shareLastBackupHint =>
      'Dieser Ordner liegt auf deinem Telefon. Geht das Telefon verloren, ist auch die Sicherung weg. Schicke sie ab und zu woandershin.';

  @override
  String get backupFolderMissing => 'Der Ordner existiert nicht mehr.';

  @override
  String get backupPermissionLost =>
      'Die App hat keinen Zugriff mehr auf den Ordner. Er wurde vielleicht gelöscht oder verschoben.';

  @override
  String get backupNoSpace => 'Auf dem Telefon ist nicht genug Speicherplatz.';

  @override
  String get backupNotVerified =>
      'Die geschriebene Datei stimmte nicht mit deinen Daten überein.';

  @override
  String get backupNoPicker =>
      'Auf diesem Telefon gibt es keine App zur Ordnerauswahl.';

  @override
  String get backupOtherProblem =>
      'Die Sicherung konnte nicht in den Ordner geschrieben werden.';

  @override
  String get autoBackupWarning => 'Seit 3 Tagen keine automatische Sicherung';

  @override
  String get autoBackupWarningHint =>
      'Siehe „Automatische Sicherung“ in den Einstellungen.';

  @override
  String get waterGoalMl => 'Wasser (ml)';

  @override
  String get waterGlassMl => 'Glas (ml)';

  @override
  String valueBetween(int min, int max) {
    return '$min bis $max';
  }

  @override
  String get move => 'Verschieben';

  @override
  String get moveToWhichDay => 'Auf welchen Tag verschieben?';

  @override
  String mealMoved(String name, String date) {
    return '„$name“ verschoben: $date';
  }

  @override
  String get weightMeasurement => 'Messung';

  @override
  String get weightAverage7 => '7-Tage-Durchschnitt';

  @override
  String get weekSummary => 'Wochenübersicht';

  @override
  String get thisWeek => 'Diese Woche';

  @override
  String get lastWeek => 'Letzte Woche';

  @override
  String get weekEarlier => 'Vorherige Woche';

  @override
  String get weekLater => 'Nächste Woche';

  @override
  String get weekAvgWater => 'Ø Wasser pro Tag';

  @override
  String get weekWeightChange => 'Gewichtsänderung';

  @override
  String get weekWorkoutDays => 'Trainingstage';

  @override
  String get weekAveragedDays => 'Tage im Durchschnitt';

  @override
  String get weekSummaryNote =>
      'Durchschnitte ohne heute, Cheat Days und Tage ohne Eintrag. Tage mit erreichtem Ziel folgen deiner Serienregel, Cheat Days zählen also mit.';

  @override
  String get replaceFoodTitle => 'Gespeichertes Lebensmittel ersetzen?';

  @override
  String replaceFoodBody(String name) {
    return '„$name“ ist bereits mit anderen Werten gespeichert. Beim Speichern werden sie ersetzt.';
  }

  @override
  String get replace => 'Ersetzen';

  @override
  String get recipeServings => 'Wie viele Portionen ergibt es?';

  @override
  String get recipeServingsHint =>
      'Optional. Danach können Sie die gegessene Menge in Portionen eingeben.';

  @override
  String get eatenAmount => 'Wie viel haben Sie gegessen?';

  @override
  String eatenInServings(String n) {
    return 'In Portionen. Das ganze Rezept ergibt $n.';
  }

  @override
  String get eatenOfRecipe => '1 ist das ganze Rezept, 0,5 die Hälfte.';

  @override
  String get wholeRecipe => 'Alles';

  @override
  String get dishes => 'Gekocht';

  @override
  String get cookRecipe => 'Gekocht';

  @override
  String get cookHint =>
      'Geben Sie die heute verwendeten Mengen ein. Das Rezept selbst ändert sich nicht.';

  @override
  String get cookedWeight => 'Gewicht nach dem Kochen';

  @override
  String get cookedWeightHint => 'Optional. Sie können auch später wiegen.';

  @override
  String get bowlsMade => 'Wie viele Schüsseln ergab es?';

  @override
  String get bowlsMadeHint =>
      'Optional. Zählen Sie das ganze Gericht, auch das schon Gegessene.';

  @override
  String get noDishes =>
      'Noch nichts gekocht. Tippen Sie bei einem Rezept auf „Gekocht“.';

  @override
  String get eatDish => 'Essen';

  @override
  String get weighDish => 'Wiegen';

  @override
  String get reweighDish => 'Neu wiegen';

  @override
  String reweighHint(String left) {
    return 'Der Rest ($left) wird auf das neue Gewicht verteilt. Schon eingetragene Mahlzeiten ändern sich nicht.';
  }

  @override
  String get finishDish => 'Aufgebraucht';

  @override
  String dishFinished(String name) {
    return '„$name“ ist aufgebraucht';
  }

  @override
  String get finishedDishes => 'Aufgebrauchte Gerichte';

  @override
  String get allEaten => 'Alles gegessen';

  @override
  String get deleteDish => 'Gericht löschen';

  @override
  String get deleteDishConfirm =>
      'Dieses Gericht wird gelöscht. Daraus eingetragene Mahlzeiten bleiben unverändert.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count Schüsseln',
      one: '$count Schüssel',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Übrig: $amount';
  }

  @override
  String get byGrams => 'Gramm';

  @override
  String get byBowls => 'Schüsseln';

  @override
  String get byShare => 'Anteil';

  @override
  String get gramsNeedWeight =>
      'Gramm ist aus, weil das Gericht noch nicht gewogen wurde.';

  @override
  String get bowlsNeedCount =>
      'Schüsseln ist aus, weil die Anzahl nicht bekannt ist.';

  @override
  String get bowlsEaten => 'Wie viele Schüsseln?';

  @override
  String get shareOfLeft => 'Wie viel vom Rest?';

  @override
  String moreThanLeft(String amount) {
    return 'Mehr als übrig ist ($amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Es ist nur noch $amount übrig. Stattdessen den ganzen Rest eintragen?';
  }

  @override
  String get addAllLeft => 'Rest eintragen';

  @override
  String linkedMealNote(String name) {
    return 'Aus dem gekochten Gericht „$name“. Änderungen hier ändern den Rest im Topf nicht.';
  }

  @override
  String get copiedWithoutDish =>
      'Vom Gericht ist nicht genug übrig, daher wurde die Kopie nicht davon abgezogen.';

  @override
  String get vessels => 'Meine Töpfe und Schüsseln';

  @override
  String get vesselsHint =>
      'Leergewicht einmal speichern, beim Wiegen wird es abgezogen.';

  @override
  String get noVessels => 'Noch keine Behälter';

  @override
  String get addVessel => 'Behälter hinzufügen';

  @override
  String get editVessel => 'Behälter bearbeiten';

  @override
  String get vesselName => 'Name';

  @override
  String get vesselWeight => 'Leergewicht (g)';

  @override
  String get deleteVessel => 'Behälter löschen';

  @override
  String deleteVesselConfirm(String name) {
    return '„$name“ wird gelöscht. Schon gespeicherte Gewichte ändern sich nicht.';
  }

  @override
  String get vessel => 'Behälter';

  @override
  String get noVessel => 'Keiner (netto)';

  @override
  String get scaleTotal => 'Gesamt auf der Waage (g)';

  @override
  String get netGrams => 'Nettogewicht (g)';

  @override
  String netResult(String grams) {
    return 'Netto: $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Muss mehr als das Leergewicht sein ($grams g)';
  }

  @override
  String get scaleDifference => 'Waagendifferenz';

  @override
  String get scaleDifferenceHint =>
      'Geht in beide Richtungen: hinzufügen oder herausnehmen.';

  @override
  String get scaleBefore => 'Vorher (g)';

  @override
  String get scaleAfter => 'Nachher (g)';

  @override
  String differenceResult(String grams) {
    return 'Differenz: $grams g';
  }

  @override
  String get useDifference => 'Übernehmen';
}
