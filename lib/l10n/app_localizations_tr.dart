// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get navToday => 'Bugün';

  @override
  String get navStats => 'İstatistikler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get cancel => 'İptal';

  @override
  String get delete => 'Sil';

  @override
  String get edit => 'Düzenle';

  @override
  String get save => 'Kaydet';

  @override
  String get saved => 'Kaydedildi!';

  @override
  String get add => 'Ekle';

  @override
  String get today => 'Bugün';

  @override
  String get dashTitle => 'Kalori Takip';

  @override
  String get calories => 'Kalori';

  @override
  String caloriesRemaining(String n) {
    return '$n kcal kaldı';
  }

  @override
  String caloriesOver(String n) {
    return '$n kcal aşıldı';
  }

  @override
  String get macros => 'Makrolar';

  @override
  String get protein => 'Protein';

  @override
  String get carbs => 'Karbonhidrat';

  @override
  String get fat => 'Yağ';

  @override
  String get addMeal => 'Öğün Ekle';

  @override
  String get deleteMealTitle => 'Öğünü Sil';

  @override
  String get deleteMealConfirm =>
      'Bu öğünü silmek istediğinizden emin misiniz?';

  @override
  String streakDays(int n) {
    return '$n Günlük Seri';
  }

  @override
  String streakDaysWeekly(int n) {
    return '$n Günlük Seri 🌟';
  }

  @override
  String streakDaysMonthly(int n) {
    return '$n Günlük Seri 🏆';
  }

  @override
  String get streakRecord => 'Rekor';

  @override
  String get streakSubtitleGoalNotMet =>
      'Seriyi sürdürmek için bugün hedeflere ulaş!';

  @override
  String get streakSubtitleDay1 => 'Harika başlangıç! Yarın da devam et!';

  @override
  String streakSubtitleToWeekly(int days) {
    return '$days gün daha — haftalık seriye ulaş!';
  }

  @override
  String streakSubtitleToMonthly(int days) {
    return 'Müthiş! $days gün daha — aylık seriye!';
  }

  @override
  String get streakSubtitleLegendary =>
      'Efsanevi bir serin var, öyle devam et! 🎉';

  @override
  String get waterTitle => 'Su Takibi';

  @override
  String get waterGoalReached => 'Günlük hedefe ulaştın! 💧';

  @override
  String waterRemaining(int n) {
    return '$n ml kaldı';
  }

  @override
  String get cheatDayTitle => 'Bugün Cheat Day!';

  @override
  String get cheatDayBannerBody =>
      'Bugün makroları dert etme, afiyet olsun! 🎉';

  @override
  String get cheatDay => 'Cheat Day';

  @override
  String get cheatDayActiveSubtitle => 'Hedefler ve seri korunuyor';

  @override
  String get cheatDayInactiveSubtitle => 'Seriyi bozmadan kaçamak yap';

  @override
  String get workout => 'Antrenman';

  @override
  String get workoutPush => 'Push';

  @override
  String get workoutPull => 'Pull';

  @override
  String get workoutLegs => 'Legs';

  @override
  String get workoutRest => 'Dinlenme';

  @override
  String get workoutFullBody => 'Full Body';

  @override
  String get workoutNone => 'Belirtilmedi';

  @override
  String get workoutLight => 'Hafif Egzersiz';

  @override
  String get workoutUpperBody => 'Upper Body';

  @override
  String get workoutLowerBody => 'Lower Body';

  @override
  String get mealBreakfast => 'Kahvaltı';

  @override
  String get mealLunch => 'Öğle';

  @override
  String get mealDinner => 'Akşam';

  @override
  String get mealSnack => 'Ara Öğün';

  @override
  String get mealExtra => 'Atıştırmalık';

  @override
  String get editMeal => 'Öğünü Düzenle';

  @override
  String get longPressRemove => '(uzun bas: kaldır)';

  @override
  String get barcode => 'Barkod';

  @override
  String get barcodeSearching => 'Ürün veritabanında aranıyor...';

  @override
  String get barcodeScanHint => 'Otomatik doldurmak için tara';

  @override
  String get barcodeClear => 'Barkodu temizle';

  @override
  String get barcodeRescan => 'Yeniden';

  @override
  String get barcodeScan => 'Tara';

  @override
  String scanRefFromFavorites(String qty) {
    return '⭐ Favorilerden Yüklendi: Bu değerler favoriye eklediğiniz porsiyon/adet (Çarpan: $qty) baz alınarak doldurulmuştur.';
  }

  @override
  String get scanRefFromApi =>
      '🌐 API Verisi: Bu besin değerleri 100g / 100ml referans alınarak doldurulmuştur. Miktarı gram olarak girin.';

  @override
  String scanRefFromServing(String size) {
    return '🌐 API Verisi: Bu besin değerleri 1 porsiyon ($size) referans alınarak doldurulmuştur. Çarpanı buna göre ayarlayın.';
  }

  @override
  String get scanRefFromServingGeneric =>
      '🌐 API Verisi: Bu besin değerleri 1 porsiyon referans alınarak doldurulmuştur. Çarpanı buna göre ayarlayın.';

  @override
  String get productNotFound =>
      'Ürün veritabanında bulunamadı, lütfen değerleri manuel girerek favorilerinize ekleyin.';

  @override
  String get mealName => 'Öğün Adı';

  @override
  String get mealNameRequired => 'Öğün adı boş bırakılamaz';

  @override
  String get category => 'Kategori';

  @override
  String get quantityLabel => 'Adet / Porsiyon';

  @override
  String quantityMultiplied(String n) {
    return 'Toplam değerler ${n}x çarpılır';
  }

  @override
  String get singleServing => 'Tek porsiyon';

  @override
  String get unitServing => 'porsiyon';

  @override
  String get amountG => 'Miktar (g)';

  @override
  String get servingGramsLabel => '1 porsiyon = … g';

  @override
  String get valuesForGramsLabel => 'Bu değerler kaç g için?';

  @override
  String valuesKeptForGrams(String grams) {
    return 'Değerler değişmedi, $grams g için geçerli sayılacak';
  }

  @override
  String get nutritionValuesTotal => 'Besin Değerleri (toplam)';

  @override
  String get valuesFollowAmount =>
      'Miktar değişince aşağıdaki değerler de değişir';

  @override
  String get mealTime => 'Öğün Saati';

  @override
  String get selectTime => 'Saat Seç';

  @override
  String get nutritionValues => 'Besin Değerleri (1 porsiyon)';

  @override
  String get caloriesKcal => 'Kalori (kcal)';

  @override
  String get proteinG => 'Protein (g)';

  @override
  String get carbsG => 'Karbonhidrat (g)';

  @override
  String get fatG => 'Yağ (g)';

  @override
  String extraNutrientG(String name) {
    return '$name (g)';
  }

  @override
  String get invalidNumber => 'Geçerli bir sayı girin';

  @override
  String get negativeNotAllowed => 'Negatif değer girilemez';

  @override
  String fieldRequired(String field) {
    return '$field boş bırakılamaz';
  }

  @override
  String get addToFavorites => 'Favorilere Ekle';

  @override
  String get addToFavoritesSub => 'Hızlı erişim için kaydet';

  @override
  String get saveToFavoritesOnly => 'Sadece Favorilere / Şablona Kaydet';

  @override
  String get savedAsTemplate => 'Şablon olarak favorilere eklendi';

  @override
  String get scanBarcode => 'Barkod Tara';

  @override
  String get barcodeFrame => 'Barkodu çerçeveye getirin';

  @override
  String get settings => 'Ayarlar';

  @override
  String get dailyGoals => 'Günlük Hedefler';

  @override
  String get calorieGoal => 'Kalori Hedefi (kcal)';

  @override
  String get saveGoals => 'Hedefleri Kaydet';

  @override
  String get cannotBeEmpty => 'Boş bırakılamaz';

  @override
  String get invalidValue => 'Geçersiz değer';

  @override
  String get currentWeight => 'Mevcut Kilo';

  @override
  String get startWeight => 'Başlangıç';

  @override
  String get currentWeightLabel => 'Güncel';

  @override
  String get weightChange => 'Değişim';

  @override
  String get todayWeight => 'Bugünkü Kilo (kg)';

  @override
  String get invalidWeightValue => 'Geçerli bir kilo değeri girin';

  @override
  String get appSettings => 'Uygulama Ayarları';

  @override
  String get showWorkoutTracking => 'Antrenman Takibini Göster';

  @override
  String get showWorkoutTrackingSub =>
      'Bugün ekranındaki antrenman seçiciyi ve Antrenman sekmesini gösterir. Kapatınca kayıtlar silinmez.';

  @override
  String get macrosToTrack => 'Takip Edilecek Makrolar';

  @override
  String get customNutrients => 'Özel Besinler';

  @override
  String get customNutrientsSub =>
      'Lif, Sodyum gibi ek besin değerleri tanımlayın';

  @override
  String get newNutrientHint => 'Yeni besin adı (ör: Lif)';

  @override
  String get streakRules => 'Seri (Streak) Kuralları';

  @override
  String get streakRulesSub =>
      'Günlük seriyi sürdürmek için hangi hedeflerin karşılanması gerektiğini ve esneklik payını seçin.';

  @override
  String streakFlexibility(int pct) {
    return 'Hedef Esnekliği: %$pct';
  }

  @override
  String get calorieGoalLabel => 'Kalori Hedefi';

  @override
  String get calorieGoalRequired => 'Kalori hedefi zorunlu tutulsun';

  @override
  String get proteinGoalLabel => 'Protein Hedefi';

  @override
  String get proteinGoalRequired => 'Protein hedefi zorunlu tutulsun';

  @override
  String get carbsGoalLabel => 'Karbonhidrat Hedefi';

  @override
  String get carbsGoalRequired => 'Karb hedefi zorunlu tutulsun';

  @override
  String get fatGoalLabel => 'Yağ Hedefi';

  @override
  String get fatGoalRequired => 'Yağ hedefi zorunlu tutulsun';

  @override
  String get dataManagement => 'Veri Yönetimi';

  @override
  String get exportCsv => 'Tüm Verileri Dışa Aktar (CSV)';

  @override
  String get exporting => 'Dışa Aktarılıyor...';

  @override
  String exportFailed(String error) {
    return 'Dışa aktarma başarısız: $error';
  }

  @override
  String get statsTitle => 'İstatistikler';

  @override
  String get calorieHistory => 'Kalori Geçmişi (14 Gün)';

  @override
  String get macroHistory => 'Makro Geçmişi (7 Gün)';

  @override
  String get macroPie => 'Günlük Makro Dağılımı';

  @override
  String get weightTracking => 'Kilo Takibi';

  @override
  String get noWeightData =>
      'Henüz kilo verisi yok.\nAyarlar ekranından kilo ekleyebilirsiniz.';

  @override
  String get weightDataInsufficient => 'Grafik için en az 2 ölçüm gereklidir.';

  @override
  String get workoutCorrelation => 'Antrenman – Makro Korelasyonu (30 Gün)';

  @override
  String get noWorkoutData =>
      'Antrenman verisi yok.\nDashboard\'dan antrenman tipi seçin.';

  @override
  String get waterStats => 'Su İstatistikleri (30 Gün)';

  @override
  String get generalOverview => 'Genel Özet (30 Gün)';

  @override
  String get noNutritionToday => 'Bu gün için henüz besin kaydı yok.';

  @override
  String totalKcal(String kcal) {
    return 'Toplam: $kcal kcal';
  }

  @override
  String get dailyAvg => 'Günlük Ortalama';

  @override
  String get noData => 'Veri yok';

  @override
  String get daysMetGoal => 'Hedefe Ulaşılan Gün';

  @override
  String get last30Days => 'Son 30 gün';

  @override
  String get last90Days => 'Son 90 gün';

  @override
  String get allTime => 'Tümü';

  @override
  String get avgDailyCalories => 'Ort. Günlük Kalori';

  @override
  String get avgDailyProtein => 'Ort. Günlük Protein';

  @override
  String get avgDailyCarbs => 'Ort. Günlük Karbonhidrat';

  @override
  String get avgDailyFat => 'Ort. Günlük Yağ';

  @override
  String avgDailyCustom(String name) {
    return 'Ort. Günlük $name';
  }

  @override
  String get excludingCheatDays => 'Cheat day hariç';

  @override
  String tooltipGoal(String value) {
    return 'Hedef: $value';
  }

  @override
  String workoutDays(int n) {
    return '($n gün)';
  }

  @override
  String daysCount(int n) {
    return '$n gün';
  }

  @override
  String waterGoalThreshold(int n) {
    return '≥ $n ml / gün';
  }

  @override
  String get confirm => 'Onayla';

  @override
  String get backupJson => 'Yedekle (JSON)';

  @override
  String get backupJsonSub =>
      'Tüm verileri JSON yedek dosyası olarak dışa aktar';

  @override
  String get restoreJson => 'Geri Yükle (JSON)';

  @override
  String get restoreJsonSub => 'JSON yedek dosyasından verileri içe aktar';

  @override
  String get backingUp => 'Yedekleniyor...';

  @override
  String get restoring => 'Geri yükleniyor...';

  @override
  String get backupSuccess =>
      'Yedek hazır — kaydetmek veya paylaşmak için yer seçin';

  @override
  String get restoreSuccess => 'Veriler başarıyla geri yüklendi';

  @override
  String get restoreInvalidFormat =>
      'Geçersiz yedek dosyası. Lütfen geçerli bir Besin yedeği seçin.';

  @override
  String get restorePickCancelled => 'Dosya seçilmedi';

  @override
  String backupFailed(String error) {
    return 'Yedekleme başarısız: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Geri yükleme başarısız: $error';
  }

  @override
  String get restoreConfirmTitle => 'Yedek Geri Yüklensin mi?';

  @override
  String get restoreConfirmBody =>
      'Mevcut verilerinizin üzerine yedek yazılacak. Önce mevcut verilerin güvenlik kopyası alınır.';

  @override
  String get barcodeServiceError =>
      'Besin veritabanına şu an ulaşılamıyor. Daha sonra tekrar deneyin.';

  @override
  String get networkError => 'Ağ hatası. İnternet bağlantınızı kontrol edin.';

  @override
  String get csvDate => 'Tarih';

  @override
  String get csvWorkout => 'Antrenman';

  @override
  String get csvCheatDay => 'Cheat Day';

  @override
  String get csvWaterMl => 'Su (ml)';

  @override
  String get csvTotalCalories => 'Toplam Kalori';

  @override
  String get csvTotalProtein => 'Toplam Protein (g)';

  @override
  String get csvTotalCarbs => 'Toplam Karb (g)';

  @override
  String get csvTotalFat => 'Toplam Yağ (g)';

  @override
  String get csvMealCategory => 'Öğün Kategorisi';

  @override
  String get csvMealName => 'Öğün Adı';

  @override
  String get csvYes => 'Evet';

  @override
  String get csvNo => 'Hayır';

  @override
  String get navFoods => 'Besinlerim';

  @override
  String get navWorkout => 'Antrenman';

  @override
  String get foodsFavoritesTab => 'Favoriler';

  @override
  String get foodsRecipesTab => 'Tarifler';

  @override
  String get categoryGeneral => 'Genel';

  @override
  String get categoryBreakfastDefault => 'Kahvaltılık';

  @override
  String get categoryProteinDefault => 'Protein';

  @override
  String get categorySnacksDefault => 'Atıştırmalık';

  @override
  String get addCategory => 'Kategori ekle';

  @override
  String get categoryOrder => 'Kategori sırası';

  @override
  String get manualOrder => 'Elle sıralama';

  @override
  String get alphabeticalOrder => 'Alfabetik';

  @override
  String get newestOrder => 'En yeni';

  @override
  String get oldestOrder => 'En eski';

  @override
  String get createSortPreset => 'Özel sıralama oluştur';

  @override
  String get sortPresetName => 'Sıralama adı';

  @override
  String get reorderCategories => 'Kategorileri sırala';

  @override
  String get noFoodsInCategory => 'Bu kategoride kayıtlı besin yok';

  @override
  String get renameCategory => 'Kategoriyi yeniden adlandır';

  @override
  String get deleteCategory => 'Kategoriyi sil';

  @override
  String get deleteCategoryConfirm =>
      'Bu kategorideki besinler Genel’e taşınacak.';

  @override
  String get categoryName => 'Kategori adı';

  @override
  String get addFood => 'Besin ekle';

  @override
  String get editFood => 'Besini düzenle';

  @override
  String get deleteFood => 'Besini sil';

  @override
  String get deleteFoodConfirm => 'Bu besin kütüphanenizden kaldırılacak.';

  @override
  String get noSavedFoods => 'Henüz kayıtlı besin yok';

  @override
  String foodCount(int count) {
    return '$count besin';
  }

  @override
  String get addRecipe => 'Tarif ekle';

  @override
  String get editRecipe => 'Tarifi düzenle';

  @override
  String get deleteRecipe => 'Tarifi sil';

  @override
  String get deleteRecipeConfirm => 'Bu tarif silinecek.';

  @override
  String get recipeName => 'Tarif adı';

  @override
  String get ingredients => 'Malzemeler';

  @override
  String get addIngredient => 'Malzeme ekle';

  @override
  String get pickFromFoods => 'Besinlerimden seç';

  @override
  String get useRecipe => 'Tarifi kullan';

  @override
  String get logRecipe => 'Güne ekle';

  @override
  String get recipeTotal => 'Toplam';

  @override
  String get noRecipes => 'Henüz tarif yok';

  @override
  String ingredientCount(int count) {
    return '$count malzeme';
  }

  @override
  String get addMealGroup => 'Öğün ekle';

  @override
  String get editMealGroup => 'Öğünü düzenle';

  @override
  String get mealGroupName => 'Öğün adı';

  @override
  String mealGroupItems(int count) {
    return '$count kalem';
  }

  @override
  String get addItem => 'Kalem ekle';

  @override
  String get quickAddFood => 'Besin ekle';

  @override
  String get fromRecipe => 'Tariften';

  @override
  String get addExercise => 'Egzersiz ekle';

  @override
  String get exerciseName => 'Egzersiz adı';

  @override
  String get deleteExercise => 'Egzersizi sil';

  @override
  String get deleteExerciseConfirm => 'Bu egzersiz ve setleri silinecek.';

  @override
  String get sets => 'Set';

  @override
  String get reps => 'Tekrar';

  @override
  String get weightKg => 'Ağırlık (kg)';

  @override
  String get addSet => 'Set ekle';

  @override
  String setSummary(int reps, String kg) {
    return '$reps × $kg kg';
  }

  @override
  String get noExercisesToday => 'Kayıtlı egzersiz yok';

  @override
  String get exerciseProgress => 'Gelişim';

  @override
  String get maxWeightChart => 'Maks. ağırlık';

  @override
  String get totalVolumeChart => 'Toplam hacim';

  @override
  String get exerciseHistory => 'Geçmiş';

  @override
  String get notEnoughData =>
      'Henüz yeterli veri yok — bu egzersizi birkaç farklı günde kaydedin.';

  @override
  String get savedExercises => 'Kayıtlı Egzersizler';

  @override
  String get saveExerciseTooltip => 'Egzersizi kaydet';

  @override
  String get unsaveExerciseTooltip => 'Kayıtlılardan kaldır';

  @override
  String get exerciseSavedSnack => 'Egzersiz kaydedildi';

  @override
  String setsCount(int count) {
    return '$count set';
  }

  @override
  String get aiFillTitle => 'AI ile doldur';

  @override
  String get aiFillSubtitle => 'Yediğini yaz veya fotoğrafını çek';

  @override
  String get aiPromptHint => 'örn. 2 yumurta, 1 dilim beyaz peynir, 1 simit';

  @override
  String get aiPromptHintWithImage =>
      'İsteğe bağlı not (örn. yarım porsiyon, ~200 g)';

  @override
  String get aiCamera => 'Kamera';

  @override
  String get aiGallery => 'Galeri';

  @override
  String get aiAnalyze => 'Analiz et';

  @override
  String get aiAnalyzing => 'Analiz ediliyor…';

  @override
  String get aiEstimateBanner =>
      '🤖 AI tahmini: değerler yaklaşıktır. Kaydetmeden önce kontrol edin.';

  @override
  String get aiPromptEmpty => 'Bir açıklama yazın veya fotoğraf ekleyin.';

  @override
  String get aiNotFood =>
      'Yiyecek tanınamadı. Daha net bir fotoğraf deneyin veya açıklama ekleyin.';

  @override
  String get aiRateLimited =>
      'Çok fazla istek gönderildi. Bir dakika sonra tekrar deneyin.';

  @override
  String get aiServiceError =>
      'AI servisi şu an yanıt vermiyor. Daha sonra tekrar deneyin.';

  @override
  String get aiImagePickFailed =>
      'Fotoğraf alınamadı. Kamera ve fotoğraf izinlerini kontrol edin.';

  @override
  String aiItemsAdded(int count) {
    return '$count besin eklendi. Kaydetmeden önce kontrol edin.';
  }

  @override
  String get restoreTooNew =>
      'Bu yedek Besin\'in daha yeni bir sürümüyle oluşturulmuş. Uygulamayı güncelleyip tekrar deneyin.';

  @override
  String get initErrorBody =>
      'Verileriniz okunamadı ama silinmedi. Uygulamayı kaldırmayın ve verilerini temizlemeyin. Ham veriyi dışa aktarıp dosyayı güvenli bir yerde saklayın.';

  @override
  String get exportRawData => 'Ham veriyi dışa aktar';

  @override
  String get damagedRecordsTitle => 'Bazı kayıtlar okunamadı';

  @override
  String damagedRecordsBody(int count) {
    return '$count bozuk kayıt atlandı, geri kalan her şey yüklendi. Bozuk kayıtların ham hali saklanıyor ve JSON yedeklerinize ekleniyor.';
  }

  @override
  String get weightHistory => 'Kilo Geçmişi';

  @override
  String get addWeight => 'Kilo Ekle';

  @override
  String get editWeight => 'Kiloyu Düzenle';

  @override
  String get bodyWeightKg => 'Kilo (kg)';

  @override
  String get weightDayTaken =>
      'Bu günün kilo kaydı var. Kaydederseniz yerine yenisi yazılır.';

  @override
  String get deleteWeight => 'Kilo Kaydını Sil';

  @override
  String deleteWeightConfirm(String date) {
    return '$date tarihli kilo kaydı silinecek.';
  }

  @override
  String get safetyCopies => 'Güvenlik Kopyaları';

  @override
  String get safetyCopiesSub =>
      'Yedek yüklenmeden önce otomatik alınır. En yeni 3 kopya saklanır.';

  @override
  String get noSafetyCopies => 'Henüz güvenlik kopyası yok';

  @override
  String get shareCopy => 'Kopyayı paylaş';

  @override
  String get restoreCopy => 'Kopyayı geri yükle';

  @override
  String restoreCopyConfirm(String date) {
    return 'Verileriniz $date tarihli kopyaya dönecek. Önce mevcut verilerin güvenlik kopyası alınır.';
  }

  @override
  String get csvShareSubject => 'Besin verilerim';

  @override
  String deleteSavedExerciseConfirm(String name) {
    return '“$name” kayıtlı egzersizlerden kaldırılacak. Antrenman kayıtları silinmez.';
  }

  @override
  String get remainingNow => 'Şu an kalan';

  @override
  String get remainingAfter => 'Ekleyince kalan';

  @override
  String amountOver(String amount) {
    return '$amount aşıldı';
  }

  @override
  String get draftKept => 'Taslak saklandı';

  @override
  String get draftRestored => 'Kaydedilmemiş taslak geri yüklendi';

  @override
  String get draftCleared => 'Taslak temizlendi';

  @override
  String get clearDraft => 'Temizle';

  @override
  String get undo => 'Geri al';

  @override
  String get unfinished => 'Yarım kalan';

  @override
  String get continueDraft => 'Devam et';

  @override
  String get unnamedMeal => 'Adsız öğün';

  @override
  String get unfinishedFood => 'Yarım kalan besin';

  @override
  String get finishFoodFirst =>
      'Önce yarım kalan besini tamamlayın ya da silin';

  @override
  String get saveFailed => 'Kaydedilemedi. Yazdıklarınız formda duruyor.';

  @override
  String get searchFoods => 'Besin ara';

  @override
  String get recentFoods => 'Son yenenler';

  @override
  String get frequentFoods => 'Sık yenenler';

  @override
  String get noFoodsFound => 'Besin bulunamadı';

  @override
  String get copy => 'Kopyala';

  @override
  String get copyToWhichDay => 'Hangi güne kopyalansın?';

  @override
  String get fromPreviousDay => 'Dünkü öğünlerden';

  @override
  String get changeNotSaved => 'Kaydedilemedi. Hiçbir şey değişmedi.';

  @override
  String mealCopied(String name, String date) {
    return '“$name” kopyalandı: $date';
  }

  @override
  String get autoBackup => 'Otomatik Yedek';

  @override
  String get autoBackupSub => 'Uygulamayı açtığında, günde bir kez';

  @override
  String get chooseBackupFolder => 'Klasör seç';

  @override
  String get chooseBackupFolderHint =>
      'Belgeler içinde Besin adlı bir klasör aç ve onu seç. Android, telefonun ana dizinini ve Download (İndirilenler) klasörünün kendisini seçtirmez.';

  @override
  String get chooseBackupFolderAgain => 'Klasörü yeniden seç';

  @override
  String get backupFolder => 'Klasör';

  @override
  String get lastAutoBackup => 'Son başarılı yedek';

  @override
  String get autoBackupNone => 'Henüz yedek yok';

  @override
  String get autoBackupDone => 'Yedek alındı';

  @override
  String get autoBackupNoRecords => 'Henüz yedeklenecek kayıt yok';

  @override
  String get autoBackupFailed => 'Son yedek alınamadı';

  @override
  String get backUpNow => 'Şimdi yedekle';

  @override
  String get shareLastBackup => 'Son yedeği paylaş';

  @override
  String get shareLastBackupHint =>
      'Bu klasör telefonun içinde. Telefon kaybolursa yedek de gider, ara sıra başka yere gönder.';

  @override
  String get backupFolderMissing => 'Klasör artık yok.';

  @override
  String get backupPermissionLost =>
      'Uygulamanın klasöre erişimi kalmamış. Klasör silinmiş ya da taşınmış olabilir.';

  @override
  String get backupNoSpace => 'Telefonda yeterli yer yok.';

  @override
  String get backupNotVerified => 'Yazılan dosya verilerinle aynı çıkmadı.';

  @override
  String get backupNoPicker =>
      'Bu telefonda klasör seçebilecek bir uygulama yok.';

  @override
  String get backupOtherProblem => 'Yedek klasöre yazılamadı.';

  @override
  String get autoBackupWarning => '3 gündür otomatik yedek alınamıyor';

  @override
  String get autoBackupWarningHint =>
      'Ayarlar\'daki Otomatik Yedek bölümüne bak.';

  @override
  String get waterGoalMl => 'Su (ml)';

  @override
  String get waterGlassMl => 'Bardak (ml)';

  @override
  String valueBetween(int min, int max) {
    return '$min - $max arası';
  }

  @override
  String get move => 'Taşı';

  @override
  String get moveToWhichDay => 'Hangi güne taşınsın?';

  @override
  String mealMoved(String name, String date) {
    return '“$name” taşındı: $date';
  }

  @override
  String get weightMeasurement => 'Ölçüm';

  @override
  String get weightAverage7 => '7 günlük ortalama';

  @override
  String get weekSummary => 'Haftalık Özet';

  @override
  String get thisWeek => 'Bu hafta';

  @override
  String get lastWeek => 'Geçen hafta';

  @override
  String get weekEarlier => 'Önceki hafta';

  @override
  String get weekLater => 'Sonraki hafta';

  @override
  String get weekAvgWater => 'Ort. günlük su';

  @override
  String get weekWeightChange => 'Kilo değişimi';

  @override
  String get weekWorkoutDays => 'Antrenman günü';

  @override
  String get weekAveragedDays => 'Ortalamaya giren gün';

  @override
  String get weekSummaryNote =>
      'Ortalamalara bugün, cheat day ve kayıtsız günler katılmaz. Hedefe ulaşılan günler seri kuralına göre sayılır, cheat day de dahildir.';

  @override
  String get replaceFoodTitle => 'Kayıtlı besin değiştirilsin mi?';

  @override
  String replaceFoodBody(String name) {
    return '“$name” besinlerinizde farklı değerlerle kayıtlı. Kaydederseniz eski değerlerin yerine yenileri geçer.';
  }

  @override
  String get replace => 'Değiştir';

  @override
  String get recipeServings => 'Kaç porsiyon çıkıyor?';

  @override
  String get recipeServingsHint =>
      'İsteğe bağlı. Yazarsanız öğüne eklerken miktarı porsiyonla girersiniz.';

  @override
  String get eatenAmount => 'Ne kadar yedin?';

  @override
  String eatenInServings(String n) {
    return 'Porsiyon olarak. Tarifin tamamı $n porsiyon.';
  }

  @override
  String get eatenOfRecipe => '1 tarifin tamamı, 0,5 yarısıdır.';

  @override
  String get wholeRecipe => 'Tamamı';

  @override
  String get dishes => 'Pişirdiklerim';

  @override
  String get cookRecipe => 'Pişirdim';

  @override
  String get cookHint =>
      'Bugün kullandığınız miktarları yazın. Tarifin kendisi değişmez.';

  @override
  String get cookedWeight => 'Pişmiş ağırlık';

  @override
  String get cookedWeightHint => 'İsteğe bağlı. Sonra da tartabilirsiniz.';

  @override
  String get bowlsMade => 'Kaç kase çıktı?';

  @override
  String get bowlsMadeHint =>
      'İsteğe bağlı. Yenenler dahil yemeğin tamamını sayın.';

  @override
  String get noDishes =>
      'Henüz pişirdiğiniz yemek yok. Bir tarifin kartındaki “Pişirdim” düğmesiyle başlayın.';

  @override
  String get eatDish => 'Ye';

  @override
  String get weighDish => 'Tart';

  @override
  String get reweighDish => 'Yeniden tart';

  @override
  String reweighHint(String left) {
    return 'Kalan $left yeni ağırlığa dağıtılır. Önceden eklediğiniz öğünler değişmez.';
  }

  @override
  String get finishDish => 'Bitti';

  @override
  String dishFinished(String name) {
    return '“$name” bitti';
  }

  @override
  String get finishedDishes => 'Bitenler';

  @override
  String get allEaten => 'Tamamı yendi';

  @override
  String get deleteDish => 'Yemeği sil';

  @override
  String get deleteDishConfirm =>
      'Bu pişirme kaydı silinecek. Ondan eklediğiniz öğünler aynen kalır.';

  @override
  String bowlCount(num n, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$count kase',
    );
    return '$_temp0';
  }

  @override
  String leftInPot(String amount) {
    return 'Kalan: $amount';
  }

  @override
  String get byGrams => 'Gram';

  @override
  String get byBowls => 'Kase';

  @override
  String get byShare => 'Oran';

  @override
  String get gramsNeedWeight => 'Yemek henüz tartılmadığı için gram kapalı.';

  @override
  String get bowlsNeedCount => 'Kaç kase çıktığı yazılmadığı için kase kapalı.';

  @override
  String get bowlsEaten => 'Kaç kase?';

  @override
  String get shareOfLeft => 'Kalanın ne kadarı?';

  @override
  String moreThanLeft(String amount) {
    return 'Kalandan fazla (kalan $amount)';
  }

  @override
  String addAllLeftBody(String amount) {
    return 'Yalnızca $amount kaldı. Kalanın tamamı eklensin mi?';
  }

  @override
  String get addAllLeft => 'Kalanı ekle';

  @override
  String linkedMealNote(String name) {
    return 'Pişirdiğiniz “$name” yemeğinden. Bu öğünü düzenlemek tencerede kalanı değiştirmez.';
  }

  @override
  String get copiedWithoutDish =>
      'Yemekten yeterince kalmadığı için kopya kalandan düşülmedi.';

  @override
  String get vessels => 'Kaplarım';

  @override
  String get vesselsHint =>
      'Boş ağırlığını bir kez kaydedin, tartarken kendiliğinden düşülsün.';

  @override
  String get noVessels => 'Henüz kap yok';

  @override
  String get addVessel => 'Kap ekle';

  @override
  String get editVessel => 'Kabı düzenle';

  @override
  String get vesselName => 'Adı';

  @override
  String get vesselWeight => 'Boş ağırlığı (g)';

  @override
  String get deleteVessel => 'Kabı sil';

  @override
  String deleteVesselConfirm(String name) {
    return '“$name” silinecek. Kaydettiğiniz ağırlıklar değişmez.';
  }

  @override
  String get vessel => 'Kap';

  @override
  String get noVessel => 'Yok (net gram)';

  @override
  String get scaleTotal => 'Tartıdaki toplam (g)';

  @override
  String get netGrams => 'Net ağırlık (g)';

  @override
  String netResult(String grams) {
    return 'Net: $grams g';
  }

  @override
  String belowVessel(String grams) {
    return 'Boş ağırlıktan ($grams g) fazla olmalı';
  }

  @override
  String get scaleDifference => 'Tartı farkı';

  @override
  String get scaleDifferenceHint =>
      'Kaba eklerken de tencereden alırken de çalışır.';

  @override
  String get scaleBefore => 'Önceki değer (g)';

  @override
  String get scaleAfter => 'Sonraki değer (g)';

  @override
  String differenceResult(String grams) {
    return 'Fark: $grams g';
  }

  @override
  String get useDifference => 'Aktar';
}
