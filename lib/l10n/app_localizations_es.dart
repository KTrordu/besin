// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navToday => 'Hoy';

  @override
  String get navStats => 'Estadísticas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get edit => 'Editar';

  @override
  String get save => 'Guardar';

  @override
  String get saved => '¡Guardado!';

  @override
  String get add => 'Añadir';

  @override
  String get today => 'Hoy';

  @override
  String get dashTitle => 'Contador de Calorías';

  @override
  String get calories => 'Calorías';

  @override
  String caloriesRemaining(String n) {
    return '$n kcal restantes';
  }

  @override
  String caloriesOver(String n) {
    return '$n kcal excedidas';
  }

  @override
  String get macros => 'Macros';

  @override
  String get protein => 'Proteínas';

  @override
  String get carbs => 'Carbohidratos';

  @override
  String get fat => 'Grasas';

  @override
  String get addMeal => 'Añadir comida';

  @override
  String get deleteMealTitle => 'Eliminar comida';

  @override
  String get deleteMealConfirm =>
      '¿Está seguro de que desea eliminar esta comida?';

  @override
  String streakDays(int n) {
    return 'Racha de $n días';
  }

  @override
  String streakDaysWeekly(int n) {
    return 'Racha de $n días 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return 'Racha de $n días 🏆';
  }

  @override
  String get streakRecord => 'Récord';

  @override
  String get streakSubtitleGoalNotMet =>
      '¡Alcanza tus objetivos hoy para mantener tu racha!';

  @override
  String get streakSubtitleDay1 => '¡Gran inicio! ¡Sigue mañana!';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days días más — ¡racha semanal!';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return '¡Increíble! $days días más — ¡racha mensual!';
  }

  @override
  String get streakSubtitleLegendary =>
      '¡Tienes una racha legendaria, sigue así! 🎉';

  @override
  String get waterTitle => 'Seguimiento de agua';

  @override
  String get waterGoalReached => '¡Objetivo diario alcanzado! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml restantes';
  }

  @override
  String get cheatDayTitle => '¡Hoy es Cheat Day!';

  @override
  String get cheatDayBannerBody =>
      '¡No te preocupes por los macros hoy, disfruta! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Objetivos y racha protegidos';

  @override
  String get cheatDayInactiveSubtitle =>
      'Tómate un descanso sin romper tu racha';

  @override
  String get workout => 'Entrenamiento';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Piernas';

  @override
  String get workoutRest => 'Descanso';

  @override
  String get workoutFullBody => 'Cuerpo completo';

  @override
  String get workoutNone => 'No especificado';

  @override
  String get workoutLight => 'Ejercicio ligero';

  @override
  String get workoutUpperBody => 'Tren superior';

  @override
  String get workoutLowerBody => 'Tren inferior';

  @override
  String get mealBreakfast => 'Desayuno';

  @override
  String get mealLunch => 'Almuerzo';

  @override
  String get mealDinner => 'Cena';

  @override
  String get mealSnack => 'Merienda';

  @override
  String get mealExtra => 'Extra';

  @override
  String get editMeal => 'Editar comida';

  @override
  String get longPressRemove => '(pulsación larga: eliminar)';

  @override
  String get barcode => 'Código de barras';

  @override
  String get barcodeSearching => 'Buscando en la base de datos...';

  @override
  String get barcodeScanHint => 'Escanear para rellenar automáticamente';

  @override
  String get barcodeClear => 'Borrar código de barras';

  @override
  String get barcodeRescan => 'Reescanear';

  @override
  String get barcodeScan => 'Escanear';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Cargado desde favoritos: Valores basados en la porción/cantidad guardada (Multiplicador: $qty).';
  }

  @override
  String get scanRefFromApi =>
      '🌐 Datos de API: Valores nutricionales basados en 100g / 100ml. Introduzca la cantidad en gramos.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 Datos de API: Valores nutricionales basados en 1 porción ($size). Ajuste el multiplicador.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 Datos de API: Valores nutricionales basados en 1 porción. Ajuste el multiplicador.';

  @override
  String get productNotFound =>
      'Producto no encontrado. Introduzca los valores manualmente y añada a favoritos.';

  @override
  String get mealName => 'Nombre de la comida';

  @override
  String get mealNameRequired => 'El nombre de la comida no puede estar vacío';

  @override
  String get category => 'Categoría';

  @override
  String get quantityLabel => 'Cantidad / Porción';

  @override
  String quantityMultiplied(String n) {
    return 'Valores totales multiplicados por ${n}x';
  }

  @override
  String get singleServing => 'Porción única';

  @override
  String get unitServing => 'porción';

  @override
  String get amountG => 'Cantidad (g)';

  @override
  String get servingGramsLabel => '1 porción = … g';

  @override
  String get valuesForGramsLabel => '¿Para cuántos g son estos valores?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'Los valores no han cambiado; se tomarán como válidos para $grams g';
  }

  @override
  String get nutritionValuesTotal => 'Valores nutricionales (total)';

  @override
  String get valuesFollowAmount =>
      'Los valores de abajo cambian con la cantidad';

  @override
  String get mealTime => 'Hora de la comida';

  @override
  String get selectTime => 'Seleccionar hora';

  @override
  String get nutritionValues => 'Valores nutricionales (1 porción)';

  @override
  String get caloriesKcal => 'Calorías (kcal)';

  @override
  String get proteinG => 'Proteínas (g)';

  @override
  String get carbsG => 'Carbohidratos (g)';

  @override
  String get fatG => 'Grasas (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Introduce un número válido';

  @override
  String get negativeNotAllowed => 'No se permiten valores negativos';

  @override
  String fieldRequired(String field) {
    return '$field no puede estar vacío';
  }

  @override
  String get addToFavorites => 'Añadir a favoritos';

  @override
  String get addToFavoritesSub => 'Guardar para acceso rápido';

  @override
  String get saveToFavoritesOnly => 'Guardar solo en favoritos / plantilla';

  @override
  String get savedAsTemplate => 'Guardado en favoritos como plantilla';

  @override
  String get scanBarcode => 'Escanear código de barras';

  @override
  String get barcodeFrame => 'Alinee el código de barras en el marco';

  @override
  String get settings => 'Ajustes';

  @override
  String get dailyGoals => 'Objetivos diarios';

  @override
  String get calorieGoal => 'Objetivo calórico (kcal)';

  @override
  String get saveGoals => 'Guardar objetivos';

  @override
  String get cannotBeEmpty => 'No puede estar vacío';

  @override
  String get invalidValue => 'Valor inválido';

  @override
  String get currentWeight => 'Peso actual';

  @override
  String get startWeight => 'Inicio';

  @override
  String get currentWeightLabel => 'Actual';

  @override
  String get weightChange => 'Cambio';

  @override
  String get todayWeight => 'Peso de hoy (kg)';

  @override
  String get invalidWeightValue => 'Introduce un valor de peso válido';

  @override
  String get appSettings => 'Configuración de la app';

  @override
  String get showWorkoutTracking => 'Mostrar seguimiento de entrenamiento';

  @override
  String get showWorkoutTrackingSub =>
      'Muestra el selector de entrenamiento en la pantalla de hoy y la pestaña de entrenamiento. Al desactivarlo no se borra nada.';

  @override
  String get macrosToTrack => 'Macros a seguir';

  @override
  String get customNutrients => 'Nutrientes personalizados';

  @override
  String get customNutrientsSub =>
      'Define nutrientes adicionales como fibra, sodio';

  @override
  String get newNutrientHint => 'Nuevo nutriente (ej.: Fibra)';

  @override
  String get streakRules => 'Reglas de racha';

  @override
  String get streakRulesSub =>
      'Elige qué objetivos deben cumplirse y el margen de flexibilidad para mantener tu racha.';

  @override
  String streakFlexibility(int pct) {
    return 'Flexibilidad: $pct%';
  }

  @override
  String get calorieGoalLabel => 'Objetivo calórico';

  @override
  String get calorieGoalRequired => 'El objetivo calórico debe alcanzarse';

  @override
  String get proteinGoalLabel => 'Objetivo de proteínas';

  @override
  String get proteinGoalRequired => 'El objetivo de proteínas debe alcanzarse';

  @override
  String get carbsGoalLabel => 'Objetivo de carbohidratos';

  @override
  String get carbsGoalRequired =>
      'El objetivo de carbohidratos debe alcanzarse';

  @override
  String get fatGoalLabel => 'Objetivo de grasas';

  @override
  String get fatGoalRequired => 'El objetivo de grasas debe alcanzarse';

  @override
  String get dataManagement => 'Gestión de datos';

  @override
  String get exportCsv => 'Exportar todos los datos (CSV)';

  @override
  String get exporting => 'Exportando...';

  @override
  String exportFailed(String error) {
    return 'Error en la exportación: $error';
  }

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get calorieHistory => 'Historial calórico (14 días)';

  @override
  String get macroHistory => 'Historial de macros (7 días)';

  @override
  String get macroPie => 'Distribución diaria de macros';

  @override
  String get weightTracking => 'Seguimiento de peso';

  @override
  String get noWeightData =>
      'Sin datos de peso aún.\nAñade peso en los ajustes.';

  @override
  String get weightDataInsufficient =>
      'Se necesitan al menos 2 mediciones para el gráfico.';

  @override
  String get workoutCorrelation =>
      'Entrenamiento – Correlación de macros (30 días)';

  @override
  String get noWorkoutData =>
      'Sin datos de entrenamiento.\nSelecciona tipo desde el panel.';

  @override
  String get waterStats => 'Estadísticas de agua (30 días)';

  @override
  String get generalOverview => 'Resumen general (30 días)';

  @override
  String get noNutritionToday => 'Sin registros de nutrición para hoy.';

  @override
  String totalKcal(String kcal) {
    return 'Total: $kcal kcal';
  }

  @override
  String get dailyAvg => 'Promedio diario';

  @override
  String get noData => 'Sin datos';

  @override
  String get daysMetGoal => 'Días con objetivo cumplido';

  @override
  String get last30Days => 'Últimos 30 días';

  @override
  String get last90Days => 'Últimos 90 días';

  @override
  String get allTime => 'Todo';

  @override
  String get avgDailyCalories => 'Prom. calorías diarias';

  @override
  String get avgDailyProtein => 'Prom. proteínas diarias';

  @override
  String get avgDailyCarbs => 'Prom. carbohidratos diarios';

  @override
  String get avgDailyFat => 'Prom. grasas diarias';

  @override
  String avgDailyCustom(String name) {
    return 'Prom. $name diario';
  }

  @override
  String get excludingCheatDays => 'Excluyendo cheat days';

  @override
  String tooltipGoal(String value) {
    return 'Objetivo: $value';
  }

  @override
  String workoutDays(int n) {
    return '($n días)';
  }

  @override
  String daysCount(int n) {
    return '$n días';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / día';
  }

  @override
  String get confirm => 'Confirmar';

  @override
  String get backupJson => 'Copia de seguridad (JSON)';

  @override
  String get backupJsonSub =>
      'Exportar todos los datos como archivo JSON de copia de seguridad';

  @override
  String get restoreJson => 'Restaurar (JSON)';

  @override
  String get restoreJsonSub =>
      'Importar datos desde un archivo JSON de copia de seguridad';

  @override
  String get backingUp => 'Creando copia de seguridad...';

  @override
  String get restoring => 'Restaurando...';

  @override
  String get backupSuccess => 'Copia lista — elige dónde guardar o compartir';

  @override
  String get restoreSuccess => 'Datos restaurados correctamente';

  @override
  String get restoreInvalidFormat =>
      'Archivo de copia inválido. Selecciona una copia de seguridad de Besin válida.';

  @override
  String get restorePickCancelled => 'Ningún archivo seleccionado';

  @override
  String backupFailed(String error) {
    return 'Error en la copia de seguridad: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Error al restaurar: $error';
  }

  @override
  String get restoreConfirmTitle => '¿Restaurar copia de seguridad?';

  @override
  String get restoreConfirmBody =>
      'Tus datos actuales se sobrescribirán con la copia de seguridad. Antes se crea una copia de emergencia de los datos actuales.';

  @override
  String get barcodeServiceError =>
      'La base de datos de alimentos no responde ahora. Inténtalo más tarde.';

  @override
  String get networkError => 'Error de red. Comprueba tu conexión a Internet.';

  @override
  String get csvDate => 'Fecha';

  @override
  String get csvWorkout => 'Entrenamiento';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Agua (ml)';

  @override
  String get csvTotalCalories => 'Calorías totales';

  @override
  String get csvTotalProtein => 'Proteínas totales (g)';

  @override
  String get csvTotalCarbs => 'Carbohidratos totales (g)';

  @override
  String get csvTotalFat => 'Grasas totales (g)';

  @override
  String get csvMealCategory => 'Categoría de comida';

  @override
  String get csvMealName => 'Nombre de la comida';

  @override
  String get csvYes => 'Sí';

  @override
  String get csvNo => 'No';

  @override
  String get navFoods => 'Mis Alimentos';

  @override
  String get navWorkout => 'Entrenamiento';

  @override
  String get foodsFavoritesTab => 'Favoritos';

  @override
  String get foodsRecipesTab => 'Recetas';

  @override
  String get categoryGeneral => 'General';

  @override
  String get categoryBreakfastDefault => 'Desayuno';

  @override
  String get categoryProteinDefault => 'Proteína';

  @override
  String get categorySnacksDefault => 'Aperitivos';

  @override
  String get addCategory => 'Añadir categoría';

  @override
  String get categoryOrder => 'Orden de categorías';

  @override
  String get manualOrder => 'Orden manual';

  @override
  String get alphabeticalOrder => 'Alfabético';

  @override
  String get newestOrder => 'Más recientes';

  @override
  String get oldestOrder => 'Más antiguas';

  @override
  String get createSortPreset => 'Crear orden personalizado';

  @override
  String get sortPresetName => 'Nombre del orden';

  @override
  String get reorderCategories => 'Reordenar categorías';

  @override
  String get noFoodsInCategory =>
      'No hay alimentos guardados en esta categoría';

  @override
  String get renameCategory => 'Renombrar categoría';

  @override
  String get deleteCategory => 'Eliminar categoría';

  @override
  String get deleteCategoryConfirm =>
      'Los alimentos de esta categoría se moverán a General.';

  @override
  String get categoryName => 'Nombre de la categoría';

  @override
  String get addFood => 'Añadir alimento';

  @override
  String get editFood => 'Editar alimento';

  @override
  String get deleteFood => 'Eliminar alimento';

  @override
  String get deleteFoodConfirm =>
      'Este alimento se eliminará de tu biblioteca.';

  @override
  String get noSavedFoods => 'Aún no hay alimentos guardados';

  @override
  String foodCount(int count) {
    return '$count alimentos';
  }

  @override
  String get addRecipe => 'Añadir receta';

  @override
  String get editRecipe => 'Editar receta';

  @override
  String get deleteRecipe => 'Eliminar receta';

  @override
  String get deleteRecipeConfirm => 'Esta receta se eliminará.';

  @override
  String get recipeName => 'Nombre de la receta';

  @override
  String get ingredients => 'Ingredientes';

  @override
  String get addIngredient => 'Añadir ingrediente';

  @override
  String get pickFromFoods => 'Elegir de mis alimentos';

  @override
  String get useRecipe => 'Usar receta';

  @override
  String get logRecipe => 'Añadir al día';

  @override
  String get recipeTotal => 'Total';

  @override
  String get noRecipes => 'Aún no hay recetas';

  @override
  String ingredientCount(int count) {
    return '$count ingredientes';
  }

  @override
  String get addMealGroup => 'Añadir comida';

  @override
  String get editMealGroup => 'Editar comida';

  @override
  String get mealGroupName => 'Nombre de la comida';

  @override
  String mealGroupItems(int count) {
    return '$count elementos';
  }

  @override
  String get addItem => 'Añadir elemento';

  @override
  String get quickAddFood => 'Añadir alimento';

  @override
  String get fromRecipe => 'Desde receta';

  @override
  String get addExercise => 'Añadir ejercicio';

  @override
  String get exerciseName => 'Nombre del ejercicio';

  @override
  String get deleteExercise => 'Eliminar ejercicio';

  @override
  String get deleteExerciseConfirm =>
      'Este ejercicio y sus series se eliminarán.';

  @override
  String get sets => 'Series';

  @override
  String get reps => 'Reps';

  @override
  String get weightKg => 'Peso (kg)';

  @override
  String get addSet => 'Añadir serie';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'No hay ejercicios registrados';

  @override
  String get exerciseProgress => 'Progreso';

  @override
  String get maxWeightChart => 'Peso máximo';

  @override
  String get totalVolumeChart => 'Volumen total';

  @override
  String get exerciseHistory => 'Historial';

  @override
  String get notEnoughData =>
      'Aún no hay datos suficientes: registra este ejercicio en varios días.';

  @override
  String get savedExercises => 'Ejercicios guardados';

  @override
  String get saveExerciseTooltip => 'Guardar ejercicio';

  @override
  String get unsaveExerciseTooltip => 'Quitar de guardados';

  @override
  String get exerciseSavedSnack => 'Ejercicio guardado';

  @override
  String setsCount(int count) {
    return '$count series';
  }

  @override
  String get aiFillTitle => 'Rellenar con IA';

  @override
  String get aiFillSubtitle => 'Describe o fotografía tu comida';

  @override
  String get aiPromptHint =>
      'p. ej. 2 huevos, 1 loncha de queso blanco, 1 simit';

  @override
  String get aiPromptHintWithImage =>
      'Nota opcional (p. ej. media porción, ~200 g)';

  @override
  String get aiCamera => 'Cámara';

  @override
  String get aiGallery => 'Galería';

  @override
  String get aiAnalyze => 'Analizar';

  @override
  String get aiAnalyzing => 'Analizando…';

  @override
  String get aiEstimateBanner =>
      '🤖 Estimación de IA: los valores son aproximados. Revísalos antes de guardar.';

  @override
  String get aiPromptEmpty => 'Escribe una descripción o añade una foto.';

  @override
  String get aiNotFood =>
      'No se reconoció ningún alimento. Prueba con una foto más clara o añade una descripción.';

  @override
  String get aiRateLimited =>
      'Demasiadas solicitudes. Inténtalo de nuevo en un minuto.';

  @override
  String get aiServiceError =>
      'El servicio de IA no responde ahora. Inténtalo más tarde.';

  @override
  String get aiImagePickFailed =>
      'No se pudo obtener la foto. Revisa los permisos de cámara y fotos.';

  @override
  String aiItemsAdded(int count) {
    return '$count alimentos añadidos. Revísalos antes de guardar.';
  }

  @override
  String get restoreTooNew =>
      'Esta copia se creó con una versión más reciente de Besin. Actualiza la aplicación e inténtalo de nuevo.';

  @override
  String get initErrorBody =>
      'No se pudieron leer tus datos, pero no se han borrado. No desinstales la aplicación ni borres sus datos. Exporta los datos sin procesar y guarda el archivo en un lugar seguro.';

  @override
  String get exportRawData => 'Exportar datos sin procesar';

  @override
  String get damagedRecordsTitle => 'No se pudieron leer algunos registros';

  @override
  String damagedRecordsBody(int count) {
    return 'Registros dañados omitidos: $count. Todo lo demás se cargó. Su forma original se conserva y se incluye en tus copias JSON.';
  }

  @override
  String get weightHistory => 'Historial de peso';

  @override
  String get addWeight => 'Añadir peso';

  @override
  String get editWeight => 'Editar peso';

  @override
  String get bodyWeightKg => 'Peso corporal (kg)';

  @override
  String get weightDayTaken =>
      'Este día ya tiene un peso. Al guardar se reemplazará.';

  @override
  String get deleteWeight => 'Eliminar peso';

  @override
  String deleteWeightConfirm(String date) {
    return 'Se eliminará el peso del $date.';
  }

  @override
  String get safetyCopies => 'Copias de emergencia';

  @override
  String get safetyCopiesSub =>
      'Se crean automáticamente antes de restaurar. Se conservan las 3 más recientes.';

  @override
  String get noSafetyCopies => 'Aún no hay copias de emergencia';

  @override
  String get shareCopy => 'Compartir copia';

  @override
  String get restoreCopy => 'Restaurar copia';

  @override
  String restoreCopyConfirm(String date) {
    return 'Tus datos volverán a la copia del $date. Antes se crea una copia de emergencia de los datos actuales.';
  }

  @override
  String get csvShareSubject => 'Mis datos de Besin';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '“$name” se quitará de tus ejercicios guardados. Los entrenamientos registrados se conservan.';
  }

  @override
  String get remainingNow => 'Queda ahora';

  @override
  String get remainingAfter => 'Queda al añadir';

  @override
  String amountOver(String amount) {
    return '$amount de más';
  }

  @override
  String get draftKept => 'Borrador guardado';

  @override
  String get draftRestored => 'Borrador sin guardar restaurado';

  @override
  String get draftCleared => 'Borrador borrado';

  @override
  String get clearDraft => 'Borrar';

  @override
  String get undo => 'Deshacer';

  @override
  String get unfinished => 'Sin terminar';

  @override
  String get continueDraft => 'Continuar';

  @override
  String get unnamedMeal => 'Comida sin nombre';

  @override
  String get unfinishedFood => 'Alimento sin terminar';

  @override
  String get finishFoodFirst =>
      'Primero termine o elimine el alimento sin terminar';

  @override
  String get saveFailed =>
      'No se pudo guardar. Sus datos siguen en el formulario.';

  @override
  String get searchFoods => 'Buscar alimentos';

  @override
  String get recentFoods => 'Comidos recientemente';

  @override
  String get frequentFoods => 'Comidos a menudo';

  @override
  String get noFoodsFound => 'No se encontraron alimentos';

  @override
  String get copy => 'Copiar';

  @override
  String get copyToWhichDay => '¿A qué día copiar?';

  @override
  String get fromPreviousDay => 'De las comidas de ayer';

  @override
  String get changeNotSaved => 'No se pudo guardar. No se cambió nada.';

  @override
  String mealCopied(String name, String date) {
    return '“$name” copiado: $date';
  }

  @override
  String get autoBackup => 'Copia automática';

  @override
  String get autoBackupSub => 'Una vez al día, al abrir la app';

  @override
  String get chooseBackupFolder => 'Elegir carpeta';

  @override
  String get chooseBackupFolderHint =>
      'Crea una carpeta llamada Besin dentro de Documentos y elígela. Android no permite la carpeta principal del teléfono ni la propia carpeta Download.';

  @override
  String get chooseBackupFolderAgain => 'Elegir la carpeta de nuevo';

  @override
  String get backupFolder => 'Carpeta';

  @override
  String get lastAutoBackup => 'Última copia correcta';

  @override
  String get autoBackupNone => 'Aún no hay copias';

  @override
  String get autoBackupDone => 'Copia guardada';

  @override
  String get autoBackupNoRecords => 'Todavía no hay nada que copiar';

  @override
  String get autoBackupFailed => 'La última copia falló';

  @override
  String get backUpNow => 'Hacer copia ahora';

  @override
  String get shareLastBackup => 'Compartir la última copia';

  @override
  String get shareLastBackupHint =>
      'Esta carpeta está en tu teléfono. Si lo pierdes, también pierdes la copia; envíala a otro sitio de vez en cuando.';

  @override
  String get backupFolderMissing => 'La carpeta ya no existe.';

  @override
  String get backupPermissionLost =>
      'La app ya no tiene acceso a la carpeta. Puede que se haya eliminado o movido.';

  @override
  String get backupNoSpace => 'No hay suficiente espacio en el teléfono.';

  @override
  String get backupNotVerified =>
      'El archivo escrito no coincidía con tus datos.';

  @override
  String get backupNoPicker =>
      'Ninguna app de este teléfono permite elegir una carpeta.';

  @override
  String get backupOtherProblem =>
      'No se pudo escribir la copia en la carpeta.';

  @override
  String get autoBackupWarning => '3 días sin copia automática';

  @override
  String get autoBackupWarningHint => 'Mira Copia automática en Ajustes.';

  @override
  String get waterGoalMl => 'Agua (ml)';

  @override
  String get waterGlassMl => 'Vaso (ml)';

  @override
  String valueBetween(int min, int max) {
    return 'De $min a $max';
  }

  @override
  String get move => 'Mover';

  @override
  String get moveToWhichDay => '¿A qué día mover?';

  @override
  String mealMoved(String name, String date) {
    return '“$name” movido: $date';
  }

  @override
  String get weightMeasurement => 'Medición';

  @override
  String get weightAverage7 => 'Media de 7 días';

  @override
  String get weekSummary => 'Resumen semanal';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get lastWeek => 'Semana pasada';

  @override
  String get weekEarlier => 'Semana anterior';

  @override
  String get weekLater => 'Semana siguiente';

  @override
  String get weekAvgWater => 'Agua diaria media';

  @override
  String get weekWeightChange => 'Cambio de peso';

  @override
  String get weekWorkoutDays => 'Días de entrenamiento';

  @override
  String get weekAveragedDays => 'Días en la media';

  @override
  String get weekSummaryNote =>
      'Las medias no incluyen hoy, los cheat days ni los días sin registro. Los días con objetivo cumplido siguen la regla de tu racha: los cheat days cuentan.';

  @override
  String get replaceFoodTitle => '¿Reemplazar el alimento guardado?';

  @override
  String replaceFoodBody(String name) {
    return '“$name” ya está guardado con otros valores. Al guardar se reemplazarán.';
  }

  @override
  String get replace => 'Reemplazar';

  @override
  String get recipeServings => '¿Cuántas porciones salen?';

  @override
  String get recipeServingsHint =>
      'Opcional. Así podrá indicar cuántas porciones comió.';

  @override
  String get eatenAmount => '¿Cuánto comió?';

  @override
  String eatenInServings(String n) {
    return 'En porciones. La receta completa rinde $n.';
  }

  @override
  String get eatenOfRecipe => '1 es la receta completa, 0,5 es la mitad.';

  @override
  String get wholeRecipe => 'Todo';

  @override
  String get dishes => 'Cocinados';

  @override
  String get cookRecipe => 'Lo cociné';

  @override
  String get cookHint => 'Escribe las cantidades de hoy. La receta no cambia.';

  @override
  String get cookedWeight => 'Peso cocinado';

  @override
  String get cookedWeightHint => 'Opcional. También puedes pesarlo después.';

  @override
  String get bowlsMade => '¿Cuántos cuencos salieron?';

  @override
  String get bowlsMadeHint =>
      'Opcional. Cuenta todo el plato, incluido lo ya comido.';

  @override
  String get noDishes =>
      'Aún no hay nada cocinado. Toca «Lo cociné» en una receta.';

  @override
  String get eatDish => 'Comer';

  @override
  String get weighDish => 'Pesar';

  @override
  String get reweighDish => 'Volver a pesar';

  @override
  String reweighHint(String left) {
    return 'Lo que queda ($left) se reparte en el nuevo peso. Las comidas ya añadidas no cambian.';
  }

  @override
  String get finishDish => 'Terminado';

  @override
  String dishFinished(String name) {
    return '«$name» se terminó';
  }

  @override
  String get finishedDishes => 'Platos terminados';

  @override
  String get allEaten => 'Todo comido';

  @override
  String get deleteDish => 'Eliminar plato';

  @override
  String get deleteDishConfirm =>
      'Se eliminará este plato. Las comidas añadidas a partir de él no cambian.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count cuencos',
      one: '$count cuenco',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Queda: $amount';
  }

  @override
  String get byGrams => 'Gramos';

  @override
  String get byBowls => 'Cuencos';

  @override
  String get byShare => 'Parte';

  @override
  String get gramsNeedWeight =>
      'Gramos no está disponible: el plato aún no se ha pesado.';

  @override
  String get bowlsNeedCount =>
      'Cuencos no está disponible: no se indicó cuántos salieron.';

  @override
  String get bowlsEaten => '¿Cuántos cuencos?';

  @override
  String get shareOfLeft => '¿Cuánto de lo que queda?';

  @override
  String moreThanLeft(String amount) {
    return 'Más de lo que queda ($amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Solo queda $amount. ¿Añadir todo lo que queda?';
  }

  @override
  String get addAllLeft => 'Añadir lo que queda';

  @override
  String linkedMealNote(String name) {
    return 'Del plato cocinado «$name». Editar esta comida no cambia lo que queda.';
  }

  @override
  String get copiedWithoutDish =>
      'No queda suficiente del plato, así que la copia no se descontó.';

  @override
  String get vessels => 'Mis recipientes';

  @override
  String get vesselsHint => 'Guarda el peso en vacío y se descontará al pesar.';

  @override
  String get noVessels => 'Aún no hay recipientes';

  @override
  String get addVessel => 'Añadir recipiente';

  @override
  String get editVessel => 'Editar recipiente';

  @override
  String get vesselName => 'Nombre';

  @override
  String get vesselWeight => 'Peso en vacío (g)';

  @override
  String get deleteVessel => 'Eliminar recipiente';

  @override
  String deleteVesselConfirm(String name) {
    return 'Se eliminará «$name». Los pesos ya guardados no cambian.';
  }

  @override
  String get vessel => 'Recipiente';

  @override
  String get noVessel => 'Ninguno (peso neto)';

  @override
  String get scaleTotal => 'Total en la báscula (g)';

  @override
  String get netGrams => 'Peso neto (g)';

  @override
  String netResult(String grams) {
    return 'Neto: $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Debe superar el peso en vacío ($grams g)';
  }

  @override
  String get scaleDifference => 'Diferencia de báscula';

  @override
  String get scaleDifferenceHint =>
      'Sirve para añadir al cuenco o sacar de la olla.';

  @override
  String get scaleBefore => 'Antes (g)';

  @override
  String get scaleAfter => 'Después (g)';

  @override
  String differenceResult(String grams) {
    return 'Diferencia: $grams g';
  }

  @override
  String get useDifference => 'Usar';
}
