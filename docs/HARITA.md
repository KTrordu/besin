# Besin :3 Kod Haritası

Son güncelleme: 2026-12-24 (P15 sonrası).

İlgili dosyalar: [SORUNLAR.md](SORUNLAR.md) (hata listesi), [YOL_HARITASI.md](YOL_HARITASI.md) (sıra ve fikirler), [GUNLUK.md](GUNLUK.md) (oturum kayıtları ve kararlar), [PROMPTLAR.md](PROMPTLAR.md) (Claude Code işleri).

## 1. Genel bakış

Flutter ile yazılmış, verisi tamamen telefonda duran kalori, makro, su, kilo ve antrenman takip uygulaması. Hesap ya da sunucu yok. Dışarıya yalnızca iki istek gider: barkod için Open Food Facts, "AI ile doldur" için `ai_proxy/` altındaki Cloudflare Worker.

| Konu | Değer |
|---|---|
| Android paket adı | `com.voxellence.besin` |
| Sürüm | `1.0.0+1` (ilk günden beri değişmemiş) |
| Durum yönetimi | `provider` (5 adet `ChangeNotifier`) |
| Kalıcı veri | `shared_preferences`, JSON metin olarak |
| Grafik / barkod / fotoğraf | `fl_chart` / `mobile_scanner` / `image_picker` |
| Diller | en, tr, fr, de, es, pt (altısında da tam) |
| Test | Birim testleri + `test/screens/` altında form (widget) testleri; `layout_test.dart` ekranları dar ekran ve büyük yazıyla altı dilde gezer |
| Ölçüm betikleri | `tool/olcum/` (sahte veri, yalnızca emülatör); sonuçlar `VERITABANI.md` |

## 2. Katmanlar

```
Ekranlar (lib/screens) ve ortak parçalar (lib/widgets)
        |  context.watch / context.read
Provider'lar (lib/providers)      bellekteki tek doğru kaynak
        |
StorageService (lib/services)     JSON <-> SharedPreferences
        |
Modeller (lib/models)             toJson / fromJson

Ekranlar -> OpenFoodFactsService  (barkod)
Ekranlar -> AiFoodService -> ai_proxy Worker -> Gemini
```

Her değişiklik aynı yolu izler: ekran provider metodunu çağırır, provider yeni değeri hazırlar, ilgili anahtarın **tamamını** diske yazar, yazılınca belleği günceller ve `notifyListeners()` çağırır.

**Değişiklik kuralı:** Besin, öğün, antrenman ve ayar değişiklikleri provider'ın `ChangeQueue` kuyruğunda sırayla çalışır (`utils/change_queue.dart`). Yazılamayan değişiklik hata fırlatır ve hiçbir şeyi değiştirmez; sıradaki değişiklik gerçekten kaydedilmiş değerden başlar.
- Kuyruktaki bir iş, aynı kuyruğa giren başka bir metodu beklememeli (kilitlenir). Tarih gibi seçimler kuyruğa girmeden okunur.
- Birlikte değişen anahtarlar `StorageService._writeAll` ile yazılır (`saveGoals`, `saveLibrary`): biri yazılamazsa öncekiler geri konur. Android yazılamayan değeri bellekte tuttuğu için eski değer her zaman geri konur.
- Seri kaydının yazılamaması hata sayılmaz, günlerden yeniden hesaplanır.
- Ekranlar kullanıcıyı `SaveWarning` ile uyarır (`widgets/save_warning.dart`). Form ve pencerelerde `SaveOnce` ya da `showSaveError` kullanılır, çünkü alttaki mesaj pencerenin arkasında kalır.

Açılış (`main.dart`): tek bir `StorageService` oluşturulur, üç veri provider'ının `init()` metodu birlikte beklenir, ardından `DraftProvider` yüklenir. Bozuk tek kayıtlar atlanır ve kullanıcıya bildirilir. Bir koleksiyonun tamamı okunamıyorsa uygulama yerine `InitErrorApp` gösterilir: telefonun dilinde, "ham veriyi dışa aktar" düğmesiyle. Sekmeler ilk açıldıklarında kurulur, sonra `Offstage` içinde canlı kalır. Sıra numarasıyla değil `_Tab` ile izlenirler; antrenman takibi kapalıyken Antrenman sekmesi gizlenir, kayıtları durur.

## 3. Ne nerede?

| Şunu değiştirmek istiyorum | Bakılacak yer |
|---|---|
| Ana ekran: kalori ve makro kartı, seri, su, cheat day, öğün listesi | `screens/dashboard_screen.dart` |
| Tek besin ekleme / düzenleme formu | `screens/add_edit_meal_screen.dart` |
| Çok besinli öğün ekleme | `screens/add_meal_group_screen.dart` |
| Gruptaki besinin ve tarif malzemesinin formu (barkod dahil), yarım kalan besin satırları | `widgets/food_form_sheet.dart` (`FoodFormSheet`, `UnfinishedFoods`) |
| Eklerken "şu an kalan" / "ekleyince kalan" şeridi | `widgets/remaining_card.dart` |
| Yarım kalan formların saklanması | `widgets/draft_form.dart` (`DraftForm`), `providers/draft_provider.dart`, `models/form_draft.dart` |
| Ana ekrandaki "Yarım kalan" kartı | `screens/dashboard_screen.dart` (`_UnfinishedMealsCard`) |
| Besinlerim sekmesi, kategoriler, sıralama | `screens/foods_screen.dart` |
| Kayıtlı besini düzenleme | `screens/saved_food_edit_screen.dart` |
| Besin seçme penceresi: arama, son / sık yenenler, kategoriler (3 ekran kullanır) | `widgets/saved_food_picker_sheet.dart` (`showFoodPicker`) |
| Son / sık yenenler listelerinin daraltılması | `FoodLibraryProvider.toggleCollapsed` (`FoodList`) |
| Son ve sık yenenlerin hesabı (pişirilen yemekten gelen öğünler sayılmaz), arama sırası, gelen miktar | `utils/food_history.dart` (`FoodHistory`, `FoodPick`) |
| Saate göre öğün türü | `models/meal.dart` (`mealTypeAt`) |
| Öğün kopyalama, "Dünkü öğünlerden", geri alma | `screens/dashboard_screen.dart` (`_copyMeal`), `NutritionProvider.copyMeal`, `Meal.duplicate` |
| Öğün taşıma ve geri alma | `screens/dashboard_screen.dart` (`_moveMeal`), `NutritionProvider.moveMeal` (iki gün tek yazmada), `DraftProvider.moveMealEdits` |
| Tarif oluşturma / tariften öğün ekleme | `screens/recipe_edit_screen.dart` / `screens/use_recipe_sheet.dart` |
| "Pişirdim" formu / pişirilen yemekten öğün ekleme | `screens/cook_recipe_screen.dart` / `screens/eat_dish_sheet.dart` |
| Pişirdiklerim sekmesi: kalan, yeniden tartma, kase sayısı, "Bitti", silme | `screens/dishes_tab.dart` |
| Pişirilen yemeğin gram, kase ve pay hesabı | `models/cooked_dish.dart`; kalan `NutritionProvider.partLeftOf`; yazılışı `widgets/dish_amount.dart` |
| Kaplarım: ad ve boş ağırlık | `screens/vessels_screen.dart`, `models/vessel.dart` |
| Kap seçerek tartma alanı (toplamdan net grama) | `widgets/weight_field.dart` (`WeightController`, `WeightField`) |
| Tartı farkı aracı | `widgets/scale_difference.dart` |
| Malzeme miktarı satırları ve toplam kartı (tariften ekleme, pişirme) | `widgets/ingredient_amounts.dart` |
| Öğün türü ve saati alanları (tariften ve yemekten ekleme) | `widgets/meal_time_fields.dart` |
| Antrenman sekmesi, egzersiz grafiği | `screens/workout_screen.dart`, `screens/exercise_stats_screen.dart` |
| İstatistikler ve grafikler | `screens/stats_screen.dart`; kilonun 7 günlük ortalaması `utils/weight_trend.dart` |
| Haftalık özet kartı / hesabı | `widgets/week_summary_card.dart` / `utils/week_summary.dart` |
| CSV içeriği ve dile göre ayırıcılar | `services/csv_export.dart` |
| Gün anahtarı ve gün hesabı | `utils/days.dart` (`dateKey`, `addDays`, `daysBetween`; `Duration(days:)` kullanma) |
| Alfabetik sıralama (Türkçe harfler), aksansız arama | `utils/name_order.dart` (`compareNames`, `searchKey`) |
| Yan yana, sığmazsa alt alta form alanları | `widgets/field_row.dart` (`FieldRow`, `widthForFont`) |
| Ortak sayı alanı (öğün, tarif, kayıtlı besin formları) | `widgets/decimal_field.dart` |
| Su hedefi ve bardak boyu | Ayarlar > Günlük Hedefler; `NutritionProvider.updateDefaultGoals` (hedeflerle birlikte), sınırlar ve varsayılanlar `models/daily_log.dart` |
| Çift dokunmada iki kez kaydetmeyi önleme | `widgets/save_once.dart` |
| Kaydedilemeyen değişikliğin uyarısı | `widgets/save_warning.dart` (`SaveWarning`) |
| Değişiklikleri sıraya koyma | `utils/change_queue.dart` (`ChangeQueue`) |
| Aynı adlı besinin değerleri değişmeden önce onay | `widgets/confirm_replace_food.dart`, `FoodLibraryProvider.foodReplacedBy` |
| Hedefler, bugünkü kilo, seri kuralları, CSV, yedekleme | `screens/settings_screen.dart` |
| Kilo geçmişi: ekleme, düzeltme, silme | `screens/weight_history_screen.dart` |
| Otomatik yedek: ne zaman, hangi dosya, hata, uyarı süresi | `providers/auto_backup_provider.dart`, `models/auto_backup_state.dart` |
| Otomatik yedeğin dosya adı ve silme kuralı | `utils/auto_backup_files.dart` |
| Ana ekran widget'ı (Android) | Özeti gönderen `services/today_widget.dart`, çizen `android/.../TodayWidget.kt`, düzen `res/layout/today_widget_*.xml`, metinler `res/values*/strings.xml` |
| Yedek klasörü (seçici, izin, dosya işlemleri) | `services/backup_folder.dart` + `android/.../BackupFolderChannel.kt` |
| Otomatik yedek kartı ve Bugün ekranındaki uyarı | `widgets/auto_backup_section.dart`; tetikleyen `widgets/auto_backup_watcher.dart` |
| Alt menü sekmeleri | `main.dart` (`_Tab`) |
| Seri hesabı, günün başarılı sayılması | `providers/nutrition_provider.dart` (`isDaySuccessful`, `_recalculateStreak`) |
| Barkod sonucunun yorumlanması | `services/open_food_facts_service.dart` |
| Barkod bilgi / hata kutusu (100 g mı, 1 porsiyon mu) | `widgets/scan_info_banner.dart` |
| AI kartı / uygulama tarafı / prompt ve model | `widgets/ai_prompt_card.dart` / `services/ai_food_service.dart` / `ai_proxy/src/index.ts`, `ai_proxy/wrangler.toml` |
| Kayıt anahtarları, yedek dosyası biçimi | `services/storage_service.dart` |
| Sayı alanlarını okuma ve doldurma (virgül, yuvarlama) | `utils/number_input.dart` (`parseDecimal`, `formatQuantity`, `formatNutrient`, `formatMacro`, `DecimalController`) |
| Porsiyon / gram miktar alanı ve birim seçimi | `widgets/quantity_field.dart`, `utils/number_input.dart` (`QuantityController`, `amountLabel`) |
| "Bu değerler kaç g için?" alanı ve "değerler değişmedi" uyarısı | `widgets/quantity_field.dart` (`ServingGramsField.perServing`) |
| Düzenlerken toplamların, tariften eklerken malzemelerin miktarla oranlanması | `utils/totals_scaler.dart` (`TotalsScaler`) |
| Gece yarısı / öne gelince gün denetimi | `widgets/day_change_watcher.dart` |
| Tarih seçici (ana ekran + antrenman) | `widgets/date_selector.dart` |
| Tema | `main.dart` (ana renk), `theme/app_colors.dart` (sabit renkler) |
| Metinler | `l10n/app_*.arb` |
| Her push'ta analyze ve test | `.github/workflows/test.yml` (Flutter 3.41.9) |
| iOS derlemesi | `.github/workflows/ios_build.yml` |
| Android imzalama | `android/app/build.gradle.kts` + `android/key.properties` (repoda yok, olmamalı) |

## 4. Provider'lar

| Provider | Sorumluluk | Seçili tarihi var mı |
|---|---|---|
| `NutritionProvider` | Günlük kayıtlar, hedefler, kilo, su, cheat day, seri, ayarlar, yedek al / yükle | Evet |
| `FoodLibraryProvider` | Kayıtlı besinler, kategoriler, sıralama, tarifler, pişirilen yemekler, kaplar | Hayır |
| `WorkoutProvider` | Egzersiz kayıtları ve şablonları | Evet, ana ekrandakinden **bağımsız** |
| `DraftProvider` | Kaydedilmemiş formların taslakları | Hayır, her taslak kendi gününü taşır |
| `AutoBackupProvider` | Otomatik yedek (yalnızca Android) | Hayır |

**Gün geçişi:** `widgets/day_change_watcher.dart` gece yarısında ve uygulama öne gelince iki provider'ın `refreshToday()` metodunu çağırır. Seçili gün eski "bugün" ise yeni güne geçilir. Formlar ve pencereler açıldıkları günü tutar, `addMeal` / `updateMeal` / `deleteMeal` ve antrenman metotlarına `day:` olarak verir. Provider'ların saati testte `clock:` ile değiştirilir.

**Belirli bir günün kaydı:** `dailyLogOf(day)`; kayıt yoksa varsayılan hedefli boş gün döner.

**Hedefler:** `updateDefaultGoals` bugünün ve sonrasının kayıtlarını da günceller, geçmiş günler kendi kopyasını korur.

"Antrenman" iki ayrı yerde tutulur ve birbirine bağlı değildir: ana ekrandaki gün etiketi (`DailyLog.workoutType`) ve Antrenman sekmesindeki set kayıtları (`ExerciseEntry`).

## 5. Veri modeli ve kritik kurallar

- **`DailyLog`**: bir günün öğünleri, suyu, cheat day bilgisi, antrenman etiketi ve **o günün hedeflerinin kopyası**. Anahtar `YYYY-AA-GG`.
- **`Meal`**: `calories/protein/carbs/fat` **toplam** değerdir, miktarla çarpılmış halidir. `quantity` yalnızca bilgi olarak saklanır, tekrar çarpılmaz.
- **`MealItem`, `RecipeIngredient`, `SavedFood`**: değerler **1 porsiyon** içindir. İlk ikisinde toplam = değer x `quantity`. Üçünde de `extraNutrients` vardır; eski grup ve tarif kayıtlarında boştur, geriye dönük doldurulmaz.
- **`Meal.items` doluysa** kayıt bir öğün grubudur. Yalnızca `Meal.fromItems` ile oluşturulur, toplamlar orada hesaplanır.
- **Öğün formu** düzenlerken toplamı, eklerken 1 porsiyonu gösterir. Düzenlerken miktar değişince toplamlar en son elle girilen değerden oranlanır. Zaten favori olan öğünü düzenlemek kütüphaneye yazmaz; favori düzenlerken yeni açılırsa değerler miktara bölünüp yazılır. `Meal.extraNutrients` de toplamdır.
- **Ekranda alanı olmayan değerler** (takibi kapalı makro, listeden çıkarılmış besin öğesi) kaydederken korunur.
- **`Recipe.servings`**: tarifin tamamı kaç porsiyon, isteğe bağlı. Malzemelerin `quantity` değeri her zaman tarifin **tamamı** içindir, porsiyona bölünmez. Eklerken "Ne kadar yedin?" alanı `TotalsScaler` ile oranlar.
- **Tarif malzemeleri kopyadır**: kayıtlı besin silinse ya da değişse tarif etkilenmez.
- **`CookedDish`**: tarifin bir günkü pişirilmiş hali. Malzemeler kopyadır, `quantity` yemeğin **tamamı** içindir. Tartı `weight` = (`grams`, `part`): tencerede yemeğin `part` kadarı varken net `grams`. Gram -> pay çevrimi yalnızca buradan yapılır; toplam kalori hiç değişmez. `bowls` yemeğin tamamının kase sayısıdır.
- **`Meal.cooked`** (`dishId`, `part`; diskte `cookedId`, `cookedPart`): öğünün bütün yemekten aldığı pay. **Kalan saklanmaz**, `partLeftOf` bütün günlerin öğünlerinden hesaplar. Öğün düzenlenince pay değişmez. Yemek silinince öğündeki id kalır, zararsızdır.
- **`Vessel`** yalnızca tartarken kullanılır; kayıtlara net gram yazılır, kap id'si yazılmaz.
- **`WorkoutType` ve `MealType` diske sıra numarasıyla yazılır.** Yeni değer yalnızca sona eklenir. Araya ekleme ya da sıra değişikliği eski kayıtları bozar.
- **Kategorisi `null` olan besin** "Genel" grubundadır. Bu grup sanaldır, silinemez.
- **`servingGrams`** (`Meal`, `MealItem`, `RecipeIngredient`, `SavedFood`): 1 porsiyonun gramı ya da ml'si, isteğe bağlı. Hesaplar yalnızca `quantity` kullanır; gram = `quantity` x `servingGrams`, yalnızca giriş ve gösterim içindir. Geçersiz değer okunurken yok sayılır. Birim (porsiyon / g) kayıtta değil, yalnızca taslakta saklanır.
- **Son ve sık yenenler** saklanmaz, her açılışta son 30 günün kayıtlarından hesaplanır. Aynı adlı besin kütüphanedeyse değerler oradan, yoksa son kayıttan 1 porsiyona çevrilerek gelir.
- **`Meal` ya da `MealItem` modeline alan eklenirse** `Meal.duplicate` de güncellenmeli, yoksa kopyada kaybolur.
- **Barkod değerleri** çoğunlukla 100 g içindir: `servingGrams` 100 olur ve gram seçili gelir. Porsiyon değerinde `serving_quantity`, yalnızca `serving_quantity_unit` g ya da ml ise kullanılır.

**Sayı alanları** `DecimalController` kullanır: metne dokunulmadıysa kayıttaki tam değeri geri verir, aç-kaydet yuvarlama yapmaz. `double.tryParse` formlarda doğrudan kullanılmaz.

Toplam / 1 porsiyon farkı bu projedeki en kolay hata kaynağıdır (B-06 ve B-07 buradan çıkıyor).

### Kayıt anahtarları (`StorageService`)

| Anahtar | İçerik |
|---|---|
| `daily_logs` | Bütün günler, tek JSON |
| `weight_logs`, `default_goals`, `streak_data` | Kilo, varsayılan hedef, seri |
| `saved_foods`, `food_categories`, `recipes` | Besin kütüphanesi |
| `cooked_dishes`, `vessels` | Pişirilen yemekler, kaplar |
| `food_category_sort_presets`, `food_category_sort_selection` | Kategori sıralaması |
| `exercise_logs`, `saved_exercises` | Antrenman |
| `custom_nutrients` | Özel besin öğesi adları |
| `enable_workout_tracking`, `track_*`, `streak_require_*`, `streak_threshold` | Ayarlar |
| `water_goal_ml`, `water_glass_ml` | Su hedefi ve bardak boyu (yoksa 2000 / 250). Geçmiş günler dahil bütün günler için tek değer |
| `favorite_meals` | Eski biçim, yalnızca geçiş için okunur |
| `form_drafts` | Form taslakları (JSON liste). `_sections` içinde değildir, yedeğe girmez, bozuk olan atlanır |
| `collapsed_food_lists` | Besin seçme penceresinde daraltılmış listelerin adları (`FoodList`). Yedeğe girmez |
| `auto_backup` | Otomatik yedeğin klasörü ve son sonucu (tek JSON). `_sections` içinde değildir: yedeğe girmez, yükleme ve geri alma ona dokunmaz |
| `corrupt_records` | Okunamayan kayıtların ham hali (metin listesi, yalnızca eklenir) |

Yeni JSON anahtarı eklerken: `StorageService` içinde bir `_Section` tanımla ve `_sections` listesine ekle (yedekleme, doğrulama ve bozuk kayıt ayıklama oradan çalışır), yükle / kaydet metotlarını yaz (`_read` kullan), `storage_service_backup_test.dart` dosyasını güncelle. Açık / kapalı ayarlar `_boolSettings` tablosundadır.

### Yedek yükleme ve bozuk kayıtlar

- Yükleme her zaman `providers/restore_backup.dart` içindeki `restoreBackup` ile yapılır: üç provider'ı da diskten yeniler.
- Sıra: çözümle, sürümü denetle, bütün bölümleri modellerle doğrula, mevcut veriyi belgeler klasörüne `besin_before_restore_*.json` olarak kopyala, yaz. Yazma başarısızsa eski değerlere dönülür.
- Güvenlik kopyaları Ayarlar'da listelenir, paylaşılır ve aynı `restoreBackup` yoluyla geri yüklenir. Yükleme başarıyla bitince en yeni 3 kopya kalır. Listeleme ve silme yalnızca `besin_before_restore_<tarih>_<saat>.json` adlı dosyalara bakar (`_safetyCopyName`).
- Güvenlik kopyası boş bölümleri de yazar; böylece geri dönünce yüklenen yedekten kayıt kalmaz. Yeni bölüm eklerken `_writeSafetyCopy` listesine de ekle.
- Okurken her kayıt ayrı çözümlenir. Bozuk olan önce `corrupt_records` anahtarına yazılır, sonra atlanır. JSON yedeğinde `corruptRecords` bölümüne girer.
- Hedefler, seri, özel besin öğesi listesi ve sıralama seçimi gibi tek değerli anahtarlar bozuksa ham hali saklanır, varsayılan değer kullanılır.

### Otomatik yedek

- Uygulama açılınca (ilk kareden sonra) ve öne gelince `backUpIfDue` çalışır. İçerik `buildBackupMap` ile aynıdır, ayrı isolate'te hazırlanır.
- Sıra: klasörü listele, adı `unverified` listesine yaz, dosyayı oluştur, yaz, geri oku ve karşılaştır, başarıyı kaydet, eskileri sil. Yarım kalan dosya `unverified` içinde kalır, yedek sayılmaz ve sonraki başarılı yedekten sonra silinir.
- Silme kuralı (`autoBackupsToDelete`): yedek olan en yeni 7 günün ve en yeni 6 ayın son yedekleri kalır. Aynı günün eski yedekleri silinir. Az önce alınan yedek her zaman kalır ve kendi gününü temsil eder.
- Kullanıcı kaydı yoksa (`_hasUserRecords`) yedek alınmaz. Yeni bir kayıt türü eklenirse orası da güncellenmeli.
- Yedek yüklenirken (`StorageService.isRestoring`) otomatik yedek başlamaz.
- Kotlin yalnızca dosya işlerini yapar. Hangi dosyanın yedek olduğuna ve silineceğine Dart karar verir.

### Form taslakları

- Yeni bir formu taslaklı yapmak için `DraftForm` mixin'i kullanılır: `captureDraft` / `applyDraft` yazılır, `initState` sonunda `startDraft`, kayıt diske yazıldıktan sonra `finishDraft` çağrılır. Sayfa `draftScope` ile sarılır, üstüne `buildDraftBanner` konur.
- Forma yeni bir alan eklenirse `captureDraft` ve `applyDraft` de güncellenmeli. Eski taslakta olmayan zorunlu alan o taslağı geçersiz kılar.
- Öğün formlarında `_typeFollowsTime` taslağa yazılmaz: taslaktan gelen tür seçilmiş sayılır. "Temizle" sonrası `draftEmptied` onu başa alır.
- Tariften eklemenin taslağında `eatenApplied`, malzeme miktarlarının hangi "ne kadar yedin" değerine ait olduğudur. Eski taslakta yoktur: miktarlar tarifin tamamı sayılır.
- Kimlik `draftKey`: tür + gün + kayıt ya da tarif id'si. `newId` yeni kaydın id'sidir; uygulama ya da form açılırken bu id kayıtlarda varsa taslak silinir.
- `addMeal` aynı id'li öğünü değiştirir, ikinci kez eklemez. Öğün, besin ve tarif kaydı diske yazılamazsa hata fırlatır ve bellekteki değişikliği geri alır.
- Öğünü artık olmayan bir düzenleme taslağı yeni öğün olarak kaydedilir. Değerleri toplamdır, miktarla çarpılmaz (`_showsTotals`).

## 6. Seri kuralı

Bir gün şu durumlarda başarılıdır: cheat day işaretliyse ya da en az bir öğün varsa ve açık olan her hedefte `alınan >= hedef x eşik` ise (varsayılan eşik %90, varsayılan şartlar kalori ve protein). Üst sınır yoktur, hedefi aşmak seriyi bozmaz. Bugün henüz tamamlanmadıysa seri düşmez.

## 7. AI akışı

`AiPromptCard` -> `AiFoodService.analyze` -> `POST {AI_PROXY_URL}/analyze` -> Worker anahtarı ve IP sınırını (dakikada 20) denetler -> Gemini -> sonuç formu doldurur. Kaydı her zaman kullanıcı onaylar.

Kart yalnızca uygulama `--dart-define=AI_PROXY_URL=...` ile derlendiyse görünür. Kurulum adımları: `ai_proxy/README.md`.

## 8. Komutlar

```sh
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=AI_PROXY_URL=... --dart-define=AI_APP_KEY=...
flutter build apk --release --dart-define=AI_PROXY_URL=... --dart-define=AI_APP_KEY=...
cd ai_proxy && npm run typecheck
```

Metin eklerken: önce `app_en.arb` (şablon), sonra diğer beş dil. `app_localizations*.dart` üretilen dosyalardır, elle değiştirilmez.
