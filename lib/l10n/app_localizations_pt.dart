// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get navToday => 'Hoje';

  @override
  String get navStats => 'Estatísticas';

  @override
  String get navSettings => 'Configurações';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Excluir';

  @override
  String get edit => 'Editar';

  @override
  String get save => 'Salvar';

  @override
  String get saved => 'Salvo!';

  @override
  String get add => 'Adicionar';

  @override
  String get today => 'Hoje';

  @override
  String get dashTitle => 'Contador de Calorias';

  @override
  String get calories => 'Calorias';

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
  String get carbs => 'Carboidratos';

  @override
  String get fat => 'Gorduras';

  @override
  String get addMeal => 'Adicionar refeição';

  @override
  String get deleteMealTitle => 'Excluir refeição';

  @override
  String get deleteMealConfirm =>
      'Tem certeza que deseja excluir esta refeição?';

  @override
  String streakDays(int n) {
    return 'Sequência de $n dias';
  }

  @override
  String streakDaysWeekly(int n) {
    return 'Sequência de $n dias 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return 'Sequência de $n dias 🏆';
  }

  @override
  String get streakRecord => 'Recorde';

  @override
  String get streakSubtitleGoalNotMet =>
      'Alcance seus objetivos hoje para manter sua sequência!';

  @override
  String get streakSubtitleDay1 => 'Ótimo começo! Continue amanhã!';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days dias a mais — sequência semanal!';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return 'Incrível! $days dias a mais — sequência mensal!';
  }

  @override
  String get streakSubtitleLegendary =>
      'Você tem uma sequência lendária, continue assim! 🎉';

  @override
  String get waterTitle => 'Monitoramento de água';

  @override
  String get waterGoalReached => 'Meta diária atingida! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml restantes';
  }

  @override
  String get cheatDayTitle => 'Hoje é Cheat Day!';

  @override
  String get cheatDayBannerBody =>
      'Não se preocupe com os macros hoje, aproveite! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Objetivos e sequência protegidos';

  @override
  String get cheatDayInactiveSubtitle =>
      'Dê uma pausa sem quebrar sua sequência';

  @override
  String get workout => 'Treino';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Pernas';

  @override
  String get workoutRest => 'Descanso';

  @override
  String get workoutFullBody => 'Corpo inteiro';

  @override
  String get workoutNone => 'Não definido';

  @override
  String get workoutLight => 'Exercício leve';

  @override
  String get workoutUpperBody => 'Parte superior';

  @override
  String get workoutLowerBody => 'Parte inferior';

  @override
  String get mealBreakfast => 'Café da manhã';

  @override
  String get mealLunch => 'Almoço';

  @override
  String get mealDinner => 'Jantar';

  @override
  String get mealSnack => 'Lanche';

  @override
  String get mealExtra => 'Extra';

  @override
  String get editMeal => 'Editar refeição';

  @override
  String get longPressRemove => '(pressão longa: remover)';

  @override
  String get barcode => 'Código de barras';

  @override
  String get barcodeSearching => 'Pesquisando no banco de dados...';

  @override
  String get barcodeScanHint => 'Escanear para preencher automaticamente';

  @override
  String get barcodeClear => 'Limpar código de barras';

  @override
  String get barcodeRescan => 'Escanear novamente';

  @override
  String get barcodeScan => 'Escanear';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Carregado dos favoritos: Valores baseados na porção/quantidade salva (Multiplicador: $qty).';
  }

  @override
  String get scanRefFromApi =>
      '🌐 Dados da API: Valores nutricionais baseados em 100g / 100ml. Insira a quantidade em gramas.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 Dados da API: Valores nutricionais baseados em 1 porção ($size). Ajuste o multiplicador.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 Dados da API: Valores nutricionais baseados em 1 porção. Ajuste o multiplicador.';

  @override
  String get productNotFound =>
      'Produto não encontrado no banco de dados. Insira os valores manualmente e adicione aos favoritos.';

  @override
  String get mealName => 'Nome da refeição';

  @override
  String get mealNameRequired => 'O nome da refeição não pode estar vazio';

  @override
  String get category => 'Categoria';

  @override
  String get quantityLabel => 'Quantidade / Porção';

  @override
  String quantityMultiplied(String n) {
    return 'Valores totais multiplicados por ${n}x';
  }

  @override
  String get singleServing => 'Porção única';

  @override
  String get unitServing => 'porção';

  @override
  String get amountG => 'Quantidade (g)';

  @override
  String get servingGramsLabel => '1 porção = … g';

  @override
  String get valuesForGramsLabel => 'Para quantos g são estes valores?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'Os valores não mudaram; serão considerados válidos para $grams g';
  }

  @override
  String get nutritionValuesTotal => 'Valores nutricionais (total)';

  @override
  String get valuesFollowAmount => 'Os valores abaixo mudam com a quantidade';

  @override
  String get mealTime => 'Horário da refeição';

  @override
  String get selectTime => 'Selecionar hora';

  @override
  String get nutritionValues => 'Valores nutricionais (1 porção)';

  @override
  String get caloriesKcal => 'Calorias (kcal)';

  @override
  String get proteinG => 'Proteínas (g)';

  @override
  String get carbsG => 'Carboidratos (g)';

  @override
  String get fatG => 'Gorduras (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Insira um número válido';

  @override
  String get negativeNotAllowed => 'Valores negativos não são permitidos';

  @override
  String fieldRequired(String field) {
    return '$field não pode estar vazio';
  }

  @override
  String get addToFavorites => 'Adicionar aos favoritos';

  @override
  String get addToFavoritesSub => 'Salvar para acesso rápido';

  @override
  String get saveToFavoritesOnly => 'Salvar apenas nos favoritos / modelo';

  @override
  String get savedAsTemplate => 'Salvo nos favoritos como modelo';

  @override
  String get scanBarcode => 'Escanear código de barras';

  @override
  String get barcodeFrame => 'Alinhe o código de barras no quadro';

  @override
  String get settings => 'Configurações';

  @override
  String get dailyGoals => 'Metas diárias';

  @override
  String get calorieGoal => 'Meta calórica (kcal)';

  @override
  String get saveGoals => 'Salvar metas';

  @override
  String get cannotBeEmpty => 'Não pode estar vazio';

  @override
  String get invalidValue => 'Valor inválido';

  @override
  String get currentWeight => 'Peso atual';

  @override
  String get startWeight => 'Início';

  @override
  String get currentWeightLabel => 'Atual';

  @override
  String get weightChange => 'Variação';

  @override
  String get todayWeight => 'Peso de hoje (kg)';

  @override
  String get invalidWeightValue => 'Insira um valor de peso válido';

  @override
  String get appSettings => 'Configurações do app';

  @override
  String get showWorkoutTracking => 'Mostrar rastreamento de treino';

  @override
  String get showWorkoutTrackingSub =>
      'Exibe o seletor de treino na tela de hoje e a aba de treino. Desativar não apaga nada.';

  @override
  String get macrosToTrack => 'Macros a rastrear';

  @override
  String get customNutrients => 'Nutrientes personalizados';

  @override
  String get customNutrientsSub =>
      'Defina nutrientes adicionais como fibras, sódio';

  @override
  String get newNutrientHint => 'Novo nutriente (ex.: Fibras)';

  @override
  String get streakRules => 'Regras de sequência';

  @override
  String get streakRulesSub =>
      'Escolha quais metas devem ser atingidas e a margem de flexibilidade para manter sua sequência.';

  @override
  String streakFlexibility(int pct) {
    return 'Flexibilidade: $pct%';
  }

  @override
  String get calorieGoalLabel => 'Meta calórica';

  @override
  String get calorieGoalRequired => 'Meta calórica deve ser atingida';

  @override
  String get proteinGoalLabel => 'Meta de proteínas';

  @override
  String get proteinGoalRequired => 'Meta de proteínas deve ser atingida';

  @override
  String get carbsGoalLabel => 'Meta de carboidratos';

  @override
  String get carbsGoalRequired => 'Meta de carboidratos deve ser atingida';

  @override
  String get fatGoalLabel => 'Meta de gorduras';

  @override
  String get fatGoalRequired => 'Meta de gorduras deve ser atingida';

  @override
  String get dataManagement => 'Gerenciamento de dados';

  @override
  String get exportCsv => 'Exportar todos os dados (CSV)';

  @override
  String get exporting => 'Exportando...';

  @override
  String exportFailed(String error) {
    return 'Falha na exportação: $error';
  }

  @override
  String get statsTitle => 'Estatísticas';

  @override
  String get calorieHistory => 'Histórico calórico (14 dias)';

  @override
  String get macroHistory => 'Histórico de macros (7 dias)';

  @override
  String get macroPie => 'Distribuição diária de macros';

  @override
  String get weightTracking => 'Rastreamento de peso';

  @override
  String get noWeightData =>
      'Sem dados de peso ainda.\nAdicione peso nas configurações.';

  @override
  String get weightDataInsufficient =>
      'São necessárias pelo menos 2 medições para o gráfico.';

  @override
  String get workoutCorrelation => 'Treino – Correlação de macros (30 dias)';

  @override
  String get noWorkoutData =>
      'Sem dados de treino.\nSelecione o tipo no painel.';

  @override
  String get waterStats => 'Estatísticas de água (30 dias)';

  @override
  String get generalOverview => 'Visão geral (30 dias)';

  @override
  String get noNutritionToday => 'Sem registros de nutrição para hoje.';

  @override
  String totalKcal(String kcal) {
    return 'Total: $kcal kcal';
  }

  @override
  String get dailyAvg => 'Média diária';

  @override
  String get noData => 'Sem dados';

  @override
  String get daysMetGoal => 'Dias com meta atingida';

  @override
  String get last30Days => 'Últimos 30 dias';

  @override
  String get last90Days => 'Últimos 90 dias';

  @override
  String get allTime => 'Tudo';

  @override
  String get avgDailyCalories => 'Méd. calorias diárias';

  @override
  String get avgDailyProtein => 'Méd. proteínas diárias';

  @override
  String get avgDailyCarbs => 'Méd. carboidratos diários';

  @override
  String get avgDailyFat => 'Méd. gorduras diárias';

  @override
  String avgDailyCustom(String name) {
    return 'Méd. $name diário';
  }

  @override
  String get excludingCheatDays => 'Excluindo cheat days';

  @override
  String tooltipGoal(String value) {
    return 'Meta: $value';
  }

  @override
  String workoutDays(int n) {
    return '($n dias)';
  }

  @override
  String daysCount(int n) {
    return '$n dias';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / dia';
  }

  @override
  String get confirm => 'Confirmar';

  @override
  String get backupJson => 'Fazer backup (JSON)';

  @override
  String get backupJsonSub =>
      'Exportar todos os dados como arquivo JSON de backup';

  @override
  String get restoreJson => 'Restaurar (JSON)';

  @override
  String get restoreJsonSub => 'Importar dados de um arquivo JSON de backup';

  @override
  String get backingUp => 'Fazendo backup...';

  @override
  String get restoring => 'Restaurando...';

  @override
  String get backupSuccess =>
      'Backup pronto — escolha onde salvar ou compartilhar';

  @override
  String get restoreSuccess => 'Dados restaurados com sucesso';

  @override
  String get restoreInvalidFormat =>
      'Arquivo de backup inválido. Selecione um backup válido do Besin.';

  @override
  String get restorePickCancelled => 'Nenhum arquivo selecionado';

  @override
  String backupFailed(String error) {
    return 'Falha no backup: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Falha na restauração: $error';
  }

  @override
  String get restoreConfirmTitle => 'Restaurar backup?';

  @override
  String get restoreConfirmBody =>
      'Seus dados atuais serão substituídos pelo backup. Antes disso, é criada uma cópia de segurança dos dados atuais.';

  @override
  String get barcodeServiceError =>
      'O banco de dados de alimentos não está respondendo agora. Tente mais tarde.';

  @override
  String get networkError =>
      'Erro de rede. Verifique sua conexão com a internet.';

  @override
  String get csvDate => 'Data';

  @override
  String get csvWorkout => 'Treino';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Água (ml)';

  @override
  String get csvTotalCalories => 'Calorias totais';

  @override
  String get csvTotalProtein => 'Proteínas totais (g)';

  @override
  String get csvTotalCarbs => 'Carboidratos totais (g)';

  @override
  String get csvTotalFat => 'Gorduras totais (g)';

  @override
  String get csvMealCategory => 'Categoria da refeição';

  @override
  String get csvMealName => 'Nome da refeição';

  @override
  String get csvYes => 'Sim';

  @override
  String get csvNo => 'Não';

  @override
  String get navFoods => 'Meus Alimentos';

  @override
  String get navWorkout => 'Treino';

  @override
  String get foodsFavoritesTab => 'Favoritos';

  @override
  String get foodsRecipesTab => 'Receitas';

  @override
  String get categoryGeneral => 'Geral';

  @override
  String get categoryBreakfastDefault => 'Café da manhã';

  @override
  String get categoryProteinDefault => 'Proteína';

  @override
  String get categorySnacksDefault => 'Lanches';

  @override
  String get addCategory => 'Adicionar categoria';

  @override
  String get categoryOrder => 'Ordem das categorias';

  @override
  String get manualOrder => 'Ordem manual';

  @override
  String get alphabeticalOrder => 'Alfabética';

  @override
  String get newestOrder => 'Mais recentes';

  @override
  String get oldestOrder => 'Mais antigas';

  @override
  String get createSortPreset => 'Criar ordem personalizada';

  @override
  String get sortPresetName => 'Nome da ordem';

  @override
  String get reorderCategories => 'Reordenar categorias';

  @override
  String get noFoodsInCategory => 'Nenhum alimento salvo nesta categoria';

  @override
  String get renameCategory => 'Renomear categoria';

  @override
  String get deleteCategory => 'Excluir categoria';

  @override
  String get deleteCategoryConfirm =>
      'Os alimentos desta categoria serão movidos para Geral.';

  @override
  String get categoryName => 'Nome da categoria';

  @override
  String get addFood => 'Adicionar alimento';

  @override
  String get editFood => 'Editar alimento';

  @override
  String get deleteFood => 'Excluir alimento';

  @override
  String get deleteFoodConfirm =>
      'Este alimento será removido da sua biblioteca.';

  @override
  String get noSavedFoods => 'Ainda não há alimentos salvos';

  @override
  String foodCount(int count) {
    return '$count alimentos';
  }

  @override
  String get addRecipe => 'Adicionar receita';

  @override
  String get editRecipe => 'Editar receita';

  @override
  String get deleteRecipe => 'Excluir receita';

  @override
  String get deleteRecipeConfirm => 'Esta receita será excluída.';

  @override
  String get recipeName => 'Nome da receita';

  @override
  String get ingredients => 'Ingredientes';

  @override
  String get addIngredient => 'Adicionar ingrediente';

  @override
  String get pickFromFoods => 'Escolher dos meus alimentos';

  @override
  String get useRecipe => 'Usar receita';

  @override
  String get logRecipe => 'Adicionar ao dia';

  @override
  String get recipeTotal => 'Total';

  @override
  String get noRecipes => 'Ainda não há receitas';

  @override
  String ingredientCount(int count) {
    return '$count ingredientes';
  }

  @override
  String get addMealGroup => 'Adicionar refeição';

  @override
  String get editMealGroup => 'Editar refeição';

  @override
  String get mealGroupName => 'Nome da refeição';

  @override
  String mealGroupItems(int count) {
    return '$count itens';
  }

  @override
  String get addItem => 'Adicionar item';

  @override
  String get quickAddFood => 'Adicionar alimento';

  @override
  String get fromRecipe => 'De uma receita';

  @override
  String get addExercise => 'Adicionar exercício';

  @override
  String get exerciseName => 'Nome do exercício';

  @override
  String get deleteExercise => 'Excluir exercício';

  @override
  String get deleteExerciseConfirm =>
      'Este exercício e suas séries serão excluídos.';

  @override
  String get sets => 'Séries';

  @override
  String get reps => 'Reps';

  @override
  String get weightKg => 'Peso (kg)';

  @override
  String get addSet => 'Adicionar série';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'Nenhum exercício registrado';

  @override
  String get exerciseProgress => 'Progresso';

  @override
  String get maxWeightChart => 'Peso máximo';

  @override
  String get totalVolumeChart => 'Volume total';

  @override
  String get exerciseHistory => 'Histórico';

  @override
  String get notEnoughData =>
      'Ainda não há dados suficientes — registre este exercício em alguns dias.';

  @override
  String get savedExercises => 'Exercícios salvos';

  @override
  String get saveExerciseTooltip => 'Salvar exercício';

  @override
  String get unsaveExerciseTooltip => 'Remover dos salvos';

  @override
  String get exerciseSavedSnack => 'Exercício salvo';

  @override
  String setsCount(int count) {
    return '$count séries';
  }

  @override
  String get aiFillTitle => 'Preencher com IA';

  @override
  String get aiFillSubtitle => 'Descreva ou fotografe sua comida';

  @override
  String get aiPromptHint => 'ex. 2 ovos, 1 fatia de queijo branco, 1 simit';

  @override
  String get aiPromptHintWithImage => 'Nota opcional (ex. meia porção, ~200 g)';

  @override
  String get aiCamera => 'Câmera';

  @override
  String get aiGallery => 'Galeria';

  @override
  String get aiAnalyze => 'Analisar';

  @override
  String get aiAnalyzing => 'Analisando…';

  @override
  String get aiEstimateBanner =>
      '🤖 Estimativa da IA: os valores são aproximados. Confira antes de salvar.';

  @override
  String get aiPromptEmpty => 'Escreva uma descrição ou adicione uma foto.';

  @override
  String get aiNotFood =>
      'Nenhum alimento reconhecido. Tente uma foto mais nítida ou adicione uma descrição.';

  @override
  String get aiRateLimited =>
      'Muitas solicitações. Tente novamente em um minuto.';

  @override
  String get aiServiceError =>
      'O serviço de IA não está respondendo agora. Tente mais tarde.';

  @override
  String get aiImagePickFailed =>
      'Não foi possível obter a foto. Verifique as permissões de câmera e fotos.';

  @override
  String aiItemsAdded(int count) {
    return '$count alimentos adicionados. Confira antes de salvar.';
  }

  @override
  String get restoreTooNew =>
      'Este backup foi criado por uma versão mais recente do Besin. Atualize o aplicativo e tente novamente.';

  @override
  String get initErrorBody =>
      'Não foi possível ler seus dados, mas eles não foram apagados. Não desinstale o aplicativo nem limpe os dados dele. Exporte os dados brutos e guarde o arquivo em um lugar seguro.';

  @override
  String get exportRawData => 'Exportar dados brutos';

  @override
  String get damagedRecordsTitle => 'Alguns registros não puderam ser lidos';

  @override
  String damagedRecordsBody(int count) {
    return 'Registros danificados ignorados: $count. Todo o resto foi carregado. A forma original deles é mantida e incluída nos seus backups JSON.';
  }

  @override
  String get weightHistory => 'Histórico de peso';

  @override
  String get addWeight => 'Adicionar peso';

  @override
  String get editWeight => 'Editar peso';

  @override
  String get bodyWeightKg => 'Peso corporal (kg)';

  @override
  String get weightDayTaken =>
      'Este dia já tem um peso. Ao salvar, ele será substituído.';

  @override
  String get deleteWeight => 'Excluir peso';

  @override
  String deleteWeightConfirm(String date) {
    return 'O peso de $date será excluído.';
  }

  @override
  String get safetyCopies => 'Cópias de segurança';

  @override
  String get safetyCopiesSub =>
      'Criadas automaticamente antes de uma restauração. As 3 mais recentes são mantidas.';

  @override
  String get noSafetyCopies => 'Nenhuma cópia de segurança ainda';

  @override
  String get shareCopy => 'Compartilhar cópia';

  @override
  String get restoreCopy => 'Restaurar cópia';

  @override
  String restoreCopyConfirm(String date) {
    return 'Seus dados voltarão para a cópia de $date. Antes disso, é criada uma cópia de segurança dos dados atuais.';
  }

  @override
  String get csvShareSubject => 'Meus dados do Besin';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '“$name” será removido dos seus exercícios salvos. Os treinos registrados são mantidos.';
  }

  @override
  String get remainingNow => 'Resta agora';

  @override
  String get remainingAfter => 'Resta ao adicionar';

  @override
  String amountOver(String amount) {
    return '$amount a mais';
  }

  @override
  String get draftKept => 'Rascunho guardado';

  @override
  String get draftRestored => 'Rascunho não salvo restaurado';

  @override
  String get draftCleared => 'Rascunho apagado';

  @override
  String get clearDraft => 'Limpar';

  @override
  String get undo => 'Desfazer';

  @override
  String get unfinished => 'Inacabado';

  @override
  String get continueDraft => 'Continuar';

  @override
  String get unnamedMeal => 'Refeição sem nome';

  @override
  String get unfinishedFood => 'Alimento inacabado';

  @override
  String get finishFoodFirst =>
      'Primeiro termine ou remova o alimento inacabado';

  @override
  String get saveFailed =>
      'Não foi possível salvar. Seus dados continuam no formulário.';

  @override
  String get searchFoods => 'Buscar alimentos';

  @override
  String get recentFoods => 'Consumidos recentemente';

  @override
  String get frequentFoods => 'Consumidos com frequência';

  @override
  String get noFoodsFound => 'Nenhum alimento encontrado';

  @override
  String get copy => 'Copiar';

  @override
  String get copyToWhichDay => 'Copiar para qual dia?';

  @override
  String get fromPreviousDay => 'Das refeições de ontem';

  @override
  String get changeNotSaved => 'Não foi possível salvar. Nada foi alterado.';

  @override
  String mealCopied(String name, String date) {
    return '“$name” copiado: $date';
  }

  @override
  String get autoBackup => 'Backup automático';

  @override
  String get autoBackupSub => 'Uma vez por dia, ao abrir o aplicativo';

  @override
  String get chooseBackupFolder => 'Escolher pasta';

  @override
  String get chooseBackupFolderHint =>
      'Crie uma pasta chamada Besin dentro de Documentos e escolha-a. O Android não permite a pasta principal do telefone nem a própria pasta Download.';

  @override
  String get chooseBackupFolderAgain => 'Escolher a pasta novamente';

  @override
  String get backupFolder => 'Pasta';

  @override
  String get lastAutoBackup => 'Último backup concluído';

  @override
  String get autoBackupNone => 'Nenhum backup ainda';

  @override
  String get autoBackupDone => 'Backup salvo';

  @override
  String get autoBackupNoRecords => 'Ainda não há nada para salvar';

  @override
  String get autoBackupFailed => 'O último backup falhou';

  @override
  String get backUpNow => 'Fazer backup agora';

  @override
  String get shareLastBackup => 'Compartilhar o último backup';

  @override
  String get shareLastBackupHint =>
      'Esta pasta fica no seu telefone. Se você o perder, o backup também se perde; envie-o para outro lugar de vez em quando.';

  @override
  String get backupFolderMissing => 'A pasta não existe mais.';

  @override
  String get backupPermissionLost =>
      'O aplicativo não tem mais acesso à pasta. Ela pode ter sido excluída ou movida.';

  @override
  String get backupNoSpace => 'Não há espaço suficiente no telefone.';

  @override
  String get backupNotVerified =>
      'O arquivo gravado não correspondia aos seus dados.';

  @override
  String get backupNoPicker =>
      'Nenhum aplicativo deste telefone permite escolher uma pasta.';

  @override
  String get backupOtherProblem => 'Não foi possível gravar o backup na pasta.';

  @override
  String get autoBackupWarning => '3 dias sem backup automático';

  @override
  String get autoBackupWarningHint =>
      'Veja Backup automático nas Configurações.';

  @override
  String get waterGoalMl => 'Água (ml)';

  @override
  String get waterGlassMl => 'Copo (ml)';

  @override
  String valueBetween(int min, int max) {
    return 'De $min a $max';
  }

  @override
  String get move => 'Mover';

  @override
  String get moveToWhichDay => 'Mover para qual dia?';

  @override
  String mealMoved(String name, String date) {
    return '“$name” movido: $date';
  }

  @override
  String get weightMeasurement => 'Medição';

  @override
  String get weightAverage7 => 'Média de 7 dias';

  @override
  String get weekSummary => 'Resumo semanal';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get lastWeek => 'Semana passada';

  @override
  String get weekEarlier => 'Semana anterior';

  @override
  String get weekLater => 'Semana seguinte';

  @override
  String get weekAvgWater => 'Média diária de água';

  @override
  String get weekWeightChange => 'Variação de peso';

  @override
  String get weekWorkoutDays => 'Dias de treino';

  @override
  String get weekAveragedDays => 'Dias na média';

  @override
  String get weekSummaryNote =>
      'As médias não incluem hoje, cheat days nem dias sem registro. Os dias com meta atingida seguem a regra da sua sequência: cheat days contam.';

  @override
  String get replaceFoodTitle => 'Substituir o alimento salvo?';

  @override
  String replaceFoodBody(String name) {
    return '“$name” já está salvo com outros valores. Ao salvar, eles serão substituídos.';
  }

  @override
  String get replace => 'Substituir';

  @override
  String get recipeServings => 'Quantas porções rende?';

  @override
  String get recipeServingsHint =>
      'Opcional. Assim você informa quantas porções comeu.';

  @override
  String get eatenAmount => 'Quanto você comeu?';

  @override
  String eatenInServings(String n) {
    return 'Em porções. A receita inteira rende $n.';
  }

  @override
  String get eatenOfRecipe => '1 é a receita inteira, 0,5 é a metade.';

  @override
  String get wholeRecipe => 'Tudo';

  @override
  String get dishes => 'Cozinhados';

  @override
  String get cookRecipe => 'Cozinhei';

  @override
  String get cookHint => 'Escreva as quantidades de hoje. A receita não muda.';

  @override
  String get cookedWeight => 'Peso cozido';

  @override
  String get cookedWeightHint => 'Opcional. Também pode pesar depois.';

  @override
  String get bowlsMade => 'Quantas tigelas rendeu?';

  @override
  String get bowlsMadeHint =>
      'Opcional. Conte o prato todo, incluindo o que já foi comido.';

  @override
  String get noDishes =>
      'Nada cozinhado ainda. Toque em “Cozinhei” numa receita.';

  @override
  String get eatDish => 'Comer';

  @override
  String get weighDish => 'Pesar';

  @override
  String get reweighDish => 'Pesar de novo';

  @override
  String reweighHint(String left) {
    return 'O que resta ($left) é distribuído pelo novo peso. As refeições já adicionadas não mudam.';
  }

  @override
  String get finishDish => 'Acabou';

  @override
  String dishFinished(String name) {
    return '“$name” acabou';
  }

  @override
  String get finishedDishes => 'Pratos acabados';

  @override
  String get allEaten => 'Tudo comido';

  @override
  String get deleteDish => 'Excluir prato';

  @override
  String get deleteDishConfirm =>
      'Este prato será excluído. As refeições adicionadas a partir dele não mudam.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count tigelas',
      one: '$count tigela',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Resta: $amount';
  }

  @override
  String get byGrams => 'Gramas';

  @override
  String get byBowls => 'Tigelas';

  @override
  String get byShare => 'Parte';

  @override
  String get gramsNeedWeight =>
      'Gramas indisponível: o prato ainda não foi pesado.';

  @override
  String get bowlsNeedCount =>
      'Tigelas indisponível: não foi indicado quantas rendeu.';

  @override
  String get bowlsEaten => 'Quantas tigelas?';

  @override
  String get shareOfLeft => 'Quanto do que resta?';

  @override
  String moreThanLeft(String amount) {
    return 'Mais do que resta ($amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Só resta $amount. Adicionar tudo o que resta?';
  }

  @override
  String get addAllLeft => 'Adicionar o resto';

  @override
  String linkedMealNote(String name) {
    return 'Do prato cozinhado “$name”. Editar esta refeição não muda o que resta.';
  }

  @override
  String get copiedWithoutDish =>
      'Não resta o suficiente do prato, por isso a cópia não foi descontada.';

  @override
  String get vessels => 'Meus recipientes';

  @override
  String get vesselsHint =>
      'Guarde o peso vazio e ele será descontado ao pesar.';

  @override
  String get noVessels => 'Nenhum recipiente ainda';

  @override
  String get addVessel => 'Adicionar recipiente';

  @override
  String get editVessel => 'Editar recipiente';

  @override
  String get vesselName => 'Nome';

  @override
  String get vesselWeight => 'Peso vazio (g)';

  @override
  String get deleteVessel => 'Excluir recipiente';

  @override
  String deleteVesselConfirm(String name) {
    return '“$name” será excluído. Os pesos já guardados não mudam.';
  }

  @override
  String get vessel => 'Recipiente';

  @override
  String get noVessel => 'Nenhum (peso líquido)';

  @override
  String get scaleTotal => 'Total na balança (g)';

  @override
  String get netGrams => 'Peso líquido (g)';

  @override
  String netResult(String grams) {
    return 'Líquido: $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Deve ser maior que o peso vazio ($grams g)';
  }

  @override
  String get scaleDifference => 'Diferença da balança';

  @override
  String get scaleDifferenceHint =>
      'Serve para adicionar à tigela ou tirar da panela.';

  @override
  String get scaleBefore => 'Antes (g)';

  @override
  String get scaleAfter => 'Depois (g)';

  @override
  String differenceResult(String grams) {
    return 'Diferença: $grams g';
  }

  @override
  String get useDifference => 'Usar';
}
