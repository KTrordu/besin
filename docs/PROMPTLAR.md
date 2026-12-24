# Claude Code Promptları

Son güncelleme: 2026-12-24. B numaraları [SORUNLAR.md](SORUNLAR.md) içindedir.

Kullanım: proje klasöründe Claude Code'u aç, `docs/PROMPTLAR.md içindeki P0'ı uygula` yaz ya da aşağıdaki **Toplu prompt**'u yapıştır.

| No | İş | Maddeler | Durum |
|---|---|---|---|
| P0 | Mevcut AI çalışmasını doğrula ve commit et | B-03 | Bitti (2026-12-23) |
| P1 | Sayı girişi ve miktar yuvarlama | B-04, B-06 | Bitti (2026-12-23) |
| P2 | Öğün düzenleme formu | B-07, B-08, B-09 | Bitti (2026-12-23) |
| P3 | Gece yarısı ve bugünün hedefi | B-05, B-10 | Bitti (2026-12-23) |
| P4 | Yedek yükleme ve bozuk kayıt | B-01, B-02 | Bitti (2026-12-23) |
| P5 | Öğün grubu ve barkod | B-13, B-14, B-17, B-18 | Bitti (2026-12-23) |
| P6 | Kilo geçmişi ve Antrenman sekmesi | B-15, B-16 | Bitti (2026-12-23) |
| P7 | Küçük hatalar, temizlik, CI | B-12, B-19, B-20 | Bitti (2026-12-23), iOS adımı ertelendi |
| P8 | Eklerken kalan haklar | Özellik | Bitti (2026-12-24) |
| P9 | Taslakların saklanması | Özellik | Bitti (2026-12-24) |
| P10 | Gramla giriş | Özellik | Bitti (2026-12-24) |
| P11 | Hızlı ekleme | Özellik | Bitti (2026-12-24) |
| P12 | Otomatik yedek | Özellik | Bitti (2026-12-24) |
| P13 | Sessiz kayıt hataları | B-32, B-33, B-37, B-38 | Bitti (2026-12-24) |
| P14 | Tarif düzeltmeleri | Özellik | Bitti (2026-12-24) |
| P15 | Pişirdiklerim ve kap ağırlığı | Özellik | Bitti (2026-12-24) |

B-11 (SQLite) bilerek dışarıda. P4 bittikten sonra ayrıca planlanacak.

## Ortak kurallar

Her prompt için geçerlidir.

**Telefondaki veri**
- Uygulama Android telefonda her gün gerçek veriyle kullanılıyor. Telefondaki uygulamayı **asla kaldırma**, verisini temizleme.
- Gerçek telefonda `flutter run` ve `flutter install` kullanma: ikisi de bazı durumlarda eski uygulamayı kaldırıp veriyi silebilir. Denemeyi emülatörde yap.
- Telefona yalnızca aynı anahtarla imzalanmış release APK, `adb install -r` ile ve kullanıcı isterse kurulur. İmza uyuşmazlığı hatası çıkarsa dur, kaldırmayı önerme.
- `applicationId`, imza ayarları ve mevcut kayıt anahtarlarının adları değişmez. Eski JSON kayıtları okunmaya devam etmeli.

**Çalışma biçimi**
- Önce `docs/HARITA.md` ve ilgili B maddelerini oku. Satır numaraları kaymış olabilir, kodu doğrula. Madde yanlış çıkarsa düzeltme yapma, bildir.
- Önce hatayı gösteren testi yaz ve başarısız olduğunu gör, sonra düzelt.
- Kapsam dışı yeniden düzenleme ve yeni paket ekleme yok. Gerekirse önce sor.
- Yeni metin altı ARB dosyasına da eklenir, sonra `flutter gen-l10n` çalıştırılır.
- Bitince `flutter analyze` ve `flutter test` temiz olmalı. Değilse commit atma, durumu bildir.
- `SORUNLAR.md` durumunu, bu dosyadaki tabloyu ve `GUNLUK.md` kaydını güncelle. Her P için ayrı commit at.
- `key.properties`, `*.jks`, `.dev.vars` ve gerçek anahtarlar commit edilmez, ekrana yazdırılmaz.

## Toplu prompt (P0 - P4)

```text
docs/PROMPTLAR.md dosyasını oku. Ortak kurallara uyarak P0, P1, P2, P3 ve P4'ü bu sırayla uygula.

- Her P'yi ayrı commit yap. Bir P'nin testleri geçmeden sonrakine başlama.
- Bir P'de takılırsan ya da veri kaybı riski görürsen dur ve bana sor.
- P0 commit'inden sonra origin/main'e push et. P1-P4'ü yerelde bırak, ben deneyince push edeceğiz.
- Telefonuma hiçbir şey kurma.

Bitince kısa bir özet ver: ne değişti, hangi testler eklendi, analyze ve test sonucu, telefonda elle denemem gerekenler.
```

## P0: AI çalışmasını doğrula ve commit et

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. Uygulama davranışını değiştirme.

1. git status ve git diff ile commit edilmemiş değişiklikleri incele. Beklenen: AI ile doldurma özelliği (ai_proxy/, ai_food_service, ai_prompt_card, öğün ekranları, ARB dosyaları, pubspec, Info.plist), AGENTS.md ve docs/ ile CLAUDE.md. Beklenmeyen bir şey varsa bana sor.
2. flutter pub get, flutter analyze, flutter test çalıştır. ai_proxy içinde npm run typecheck çalıştır.
3. ai_proxy/node_modules, .wrangler, .dev.vars, key.properties ve *.jks dosyalarının commit'e girmediğini doğrula. Eklenen satırlarda gerçek anahtar ara; bulursan değerini yazdırmadan dur ve haber ver.
4. İki commit at: "feat: AI ile besin doldurma ve proxy", "docs: proje haritası, sorun listesi ve promptlar". graphify-out değişikliklerini bu commit'lere katma.
```

## P1: Sayı girişi ve miktar (B-04, B-06)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. B-04 ve B-06'yı düzelt.

1. lib/utils/number_input.dart oluştur:
   - parseDecimal(String?) -> double?: boşlukları kırpar, virgül ve noktayı ondalık ayırıcı sayar. Boş, geçersiz, NaN ve sonsuz değerde null döner.
   - Miktar alanını doldurma: en fazla 3 ondalık, sondaki sıfırlar atılır.
   - Besin değeri alanını doldurma: en fazla 2 ondalık, sondaki sıfırlar atılır.
2. Bütün sayı alanlarının hem doğrulaması hem kaydetmesi parseDecimal kullansın: öğün ekleme, öğün grubu, tarif, tariften ekleme, kayıtlı besin (özel besin öğeleri dahil), ayarlardaki hedefler ve kilo, antrenman ağırlığı. Doğrulama ile kaydetme aynı sonucu vermeli.
3. Düzenleme alanlarını doldururken 0 ya da 1 ondalığa yuvarlama. Listelerde gösterilen miktar da 0,25'i 0,3 göstermesin.
4. ai_proxy/src/index.ts içinde quantity 2 ondalıkla yuvarlansın. Çok küçük pozitif miktar 0'a düşüp 1'e dönüşmesin.

Testler: "72,5", "72.5", " 0,25 ", "", "abc"; 0,25 miktarlı tarif hiç dokunmadan eklenince 0,25 kalmalı; öğün grubundaki besin açılıp kaydedilince miktarı değişmemeli.
Commit: "fix: ondalık giriş ve miktar yuvarlama"
```

## P2: Öğün düzenleme (B-07, B-08, B-09)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. add_edit_meal_screen.dart ve ilgili yerlerde B-07, B-08, B-09'u düzelt.

Kural: Meal toplam değer, SavedFood 1 porsiyon değeri tutar.

1. B-07: Zaten favori olan bir öğünü düzenlemek kütüphaneye hiç yazmasın. Düzenlerken favori yeni açıldıysa kütüphaneye değerlerin miktara bölünmüş hali yazılsın (özel besin öğeleri dahil).
2. B-08: Takibi kapalı makroların ve artık listede olmayan özel besin öğelerinin eski değerleri düzenlemede korunsun. Aynısını saved_food_edit_screen için de yap. Kullanıcının ekranda görüp boşalttığı alan ise silinsin.
3. B-09: Yeni öğünde özel besin öğeleri de miktarla çarpılsın. Kütüphaneye 1 porsiyon değeri yazılsın.
4. FoodLibraryProvider.addSavedFood aynı adlı besini güncellerken yeni barkod boşsa eski barkodu korusun.

Eski günlük kayıtlarını dönüştürmeye çalışma: hangilerinin yanlış olduğu kayıttan anlaşılamaz.

Testler (widget testi): 78 kcal x2 favori öğünün yalnızca saati değişince kütüphanede 78 kalmalı; yağ takibi kapalıyken düzenlenen öğünün yağı değişmemeli; 5 g lif x2 = 10 g olmalı.
Commit: "fix: öğün düzenlemede değer kayıpları"
```

## P3: Gün geçişi ve hedef (B-05, B-10)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. B-05 ve B-10'u düzelt.

1. NutritionProvider ve WorkoutProvider'a testte değiştirilebilen bir saat kaynağı ekle.
2. Uygulama öne geldiğinde ve açıkken gece yarısı olduğunda gün değişimini denetle. Seçili gün eski "bugün" ise yeni bugüne geç. Kullanıcı bilerek başka bir güne baktıysa dokunma. Seriyi yeniden hesapla.
3. Dikkat: ekleme ve düzenleme formları açıkken gün değişebilir. Bugün updateMeal ve deleteMeal seçili tarihe bakıyor, bu durumda değişiklik sessizce kaybolur. Formlar açıldıkları günü tutsun, provider metotları o tarihi alsın. Aynısı antrenman kayıtları için de geçerli.
4. B-10: updateDefaultGoals bugünün kaydı varsa onun hedeflerini de güncellesin. Geçmiş günler değişmesin.

Testler: 23:50'de açık uygulama 00:10'da yeni güne geçer; geçmiş bir gün seçiliyse kalır; 23:58'de açılan düzenleme formu 00:02'de kaydedilince doğru güne yazılır; hedef değişince bugün güncellenir, dün aynı kalır.
Commit: "fix: gün geçişi ve bugünün hedefleri"
```

## P4: Yedek ve bozuk kayıt (B-01, B-02)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. B-01 ve B-02'yi düzelt. Bu iş doğrudan kullanıcı verisine dokunuyor: önce planını kısaca yaz, sonra uygula.

1. Yedek yüklendikten sonra NutritionProvider, FoodLibraryProvider ve WorkoutProvider'ın üçü de diskten yeniden yüklensin.
2. Yükleme sırası: dosyayı çözümle, bütün bölümleri modellerle doğrula, mevcut verinin kopyasını uygulama belgeler klasörüne yaz, sonra uygula. Doğrulama ya da kopya başarısızsa mevcut veriye hiç dokunma. Bütün yazma işlemlerini bekle; biri başarısız olursa kopyadan geri dön.
3. Sürüm 1 ve 2 yedekleri çalışmaya devam etsin. Daha yeni sürümde anlaşılır hata ver.
4. Açılışta bozuk tek bir kayıt (gün, besin, tarif, egzersiz) uygulamayı durdurmasın: geri kalanı yükle, bozuk kaydın ham halini ayrı bir anahtarda sakla ve kullanıcıya haber ver. Ham hal saklanmadan ilgili anahtarın üzerine yazma.
5. Anahtarın tamamı okunamıyorsa açılış hata ekranında "ham veriyi dışa aktar" düğmesi olsun. Bu ekran telefonun diline uysun. Veriyi otomatik silme.

Testler: yükleme sonrası eklenen besin yedektekileri silmez; içeriği hatalı yedek mevcut veriyi değiştirmez; bir bozuk gün varken diğer günler açılır ve ham kayıt sonraki kaydetmeden sonra da durur.
Commit: "fix: güvenli yedek yükleme ve kurtarma"
```

## P5: Öğün grubu ve barkod (B-13, B-14, B-17, B-18)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy. B-13, B-14, B-17 ve B-18'i düzelt.

1. Öğün grubundaki besin formu da barkod değerinin 100 g mı 1 porsiyon mu olduğunu göstersin.
2. MealItem ve RecipeIngredient'a isteğe bağlı extraNutrients ekle (eski kayıtlarda boş). Meal.fromItems bunları miktarla çarpıp toplasın. Kayıtlı besinden gruba ve tarife, tariften öğüne taşınsın.
3. Open Food Facts: 404 "bulunamadı", 429 ve 5xx "servise ulaşılamadı" olsun. Metin olarak gelen sayıları da oku.
4. Açık pencerenin arkasında kalan uyarıları pencerenin içinde göster.

Commit: "fix: öğün grubu ve barkod iyileştirmeleri"
```

## P6: Kilo ve Antrenman sekmesi (B-15, B-16)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

1. B-15: Kilo için geçmiş güne ekleme, düzeltme ve onaylı silme ekle. Kilo grafiğinin yatay ekseni gerçek tarih aralığını yansıtsın.
2. B-16: Başlamadan bana sor: antrenman takibi kapalıyken sekme tamamen gizlensin mi? Gizlenecekse sekmeler sıra numarası yerine kimlikle izlensin, açık sekme gizlenirse ana ekrana dönülsün. Antrenman verisi silinmesin.

Commit: "feat: kilo geçmişi", gerekirse ayrı olarak "fix: antrenman sekmesi görünürlüğü"
```

## P7: Küçük hatalar, temizlik, CI (B-12, B-19, B-20)

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

1. B-19'daki maddeleri düzelt. P1-P4'te çözülmüş olanları atla.
2. B-20: kullanılmayan kodu sil, tekrar eden yardımcıları birleştir. Büyük ekran dosyalarını bölme.
3. README ve pubspec açıklamasını gerçek projeye göre yaz.
4. graphify-out/cache klasörünü .gitignore'a ekle ve git izlemesinden çıkar. Diskten silme.
5. Her push'ta flutter analyze ve flutter test çalıştıran bir GitHub Actions akışı ekle, Flutter sürümünü sabitle. iOS akışına AI adresini repo secret'ından alan ayarı ekle.

Temizlik, hata düzeltme ve CI ayrı commit olsun.
```

## P8: Eklerken kalan haklar

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

1. Ortak bir widget yaz: kalori ve takibi açık makrolar için "şu an kalan" ve "ekleyince kalan". Hedef aşılıyorsa hata rengiyle ne kadar aşıldığını yaz.
2. Yerler: AddEditMealScreen, AddMealGroupScreen, gruptaki _ItemEditorSheet, UseRecipeSheet. Kaydırınca kaybolmasın, klavye açıkken görünsün, küçük ekranda taşmasın. Alanlar değiştikçe güncellensin.
3. Hesap: formun açıldığı günün (_day) kaydı ve o günün hedefi kullanılsın, selectedDate değil. Kayıt yoksa varsayılan hedef.
4. Düzenlemede öğünün eski değeri "şu an kalan"dan çıkarılmış sayılmasın. Yeni tek besinde değerler miktarla çarpılsın, düzenlemede form zaten toplamı gösteriyor.
5. _ItemEditorSheet'te gruptaki diğer besinler de düşülsün. Düzenlenen besin iki kez sayılmasın.
6. Cheat day'de gizle. Boş ya da geçersiz alan 0 sayılsın.

Testler: miktar 2 iken doğru düşme; düzenlemede çift saymama; grupta ikinci besin; geçmiş günün hedefi; hedef aşımı; takibi kapalı makronun görünmemesi; klavye açıkken küçük ekranda taşmama.
Commit: "feat: eklerken kalan kalori ve makrolar"
```

## P9: Taslakların saklanması

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

1. Kapsam: AddEditMealScreen, AddMealGroupScreen (_ItemEditorSheet içindeki yarım besin dahil), UseRecipeSheet, RecipeEditScreen, SavedFoodEditScreen. Hem ekleme hem düzenleme.
2. Taslaklar SharedPreferences'ta ayrı bir anahtarda dursun. Mevcut anahtarlara dokunma, JSON yedeğine ekleme. Bozuk taslak açılışı engellemesin, yalnızca o taslak atlansın.
3. Taslak kimliği: form türü + gün (güne bağlı formlarda) + düzenlenen kaydın ya da kullanılan tarifin id'si. Farklı günlerin taslakları birbirinin üzerine yazılmasın.
4. Kaydetme zamanı: her değişiklikten kısa süre sonra; ayrıca form kapanırken ve uygulama arka plana geçerken bekleyen değişiklik hemen yazılsın. Kullanıcının değiştirmediği form taslak oluşturmasın.
5. Formun bütün durumu saklansın: ad, tür, saat, miktar, değerler, özel besin öğeleri, barkod, favori seçimi, grup besinleri. DecimalController'ın yazılan metni ve yuvarlanmamış asıl sayısı birlikte korunsun.
6. Geri basınca onay sorma: ekran kapansın, "Taslak saklandı" mesajı çıksın. Gruptaki besin penceresi yanlışlıkla kapanırsa grup ekranında "yarım kalan besin" satırı görünsün, dokununca kaldığı yerden açılsın.
7. Aynı form aynı gün için açılınca taslak dolu gelsin. Üstte "Kaydedilmemiş taslak geri yüklendi" ve "Temizle" olsun. Temizle geri alınabilsin.
8. Ana ekranda, öğün ekleme taslakları için "Yarım kalan" kartı: ad, bugünden farklıysa tarih, "Devam et" ve "Sil". Devam edince öğün taslağın gününe yazılsın.
9. Taslak yalnızca kayıt diske başarıyla yazıldıktan sonra silinsin. "Yalnızca favorilere kaydet" de taslağı silsin. Form kapanırken bekleyen yazma, silinen taslağı geri getirmesin.
10. Yeni öğünün id'si taslakta tutulsun. Kayıttan hemen sonra uygulama kapanırsa aynı öğün ikinci kez eklenmesin.
11. Düzenlenen öğün artık yoksa (silinmiş ya da yedek yüklenmiş) taslak yeni öğün olarak açılsın, kayıt sessizce kaybolmasın. Öğün kullanıcı tarafından silinince düzenleme taslağı da silinsin.
12. 7 günden eski taslaklar açılışta silinsin.

Testler: geri basıp yeniden açma; uygulamayı yeniden başlatma (yeni provider ve storage ile); gruptaki yarım besin; dünkü taslağın bugüne karışmaması; kayıttan sonra taslağın geri gelmemesi; değiştirilmemiş formun taslak oluşturmaması; bozuk taslak; silinmiş öğünün taslağı; kayıttan sonra kapanmada çift öğün olmaması.
Commit: "feat: yarım kalan formları sakla"
```

## P10: Gramla giriş

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

Kural: quantity porsiyon çarpanı olarak kalır, hesaplar değişmez. Gram yalnızca bir giriş ve gösterim biçimidir: gram = quantity x servingGrams.

1. SavedFood, RecipeIngredient, MealItem ve Meal'a isteğe bağlı servingGrams (1 porsiyon kaç gram) ekle. Eski kayıt, yedek ve taslaklarda yoktur, onlar porsiyonla aynen çalışır. Geçersiz ya da 0 ve altı değer yok sayılsın, kaydı bozuk saydırmasın.
2. Miktar alanında "porsiyon / g" seçimi olsun. Gram yalnızca servingGrams biliniyorsa seçilebilsin. Birim değişince miktarın kendisi değişmesin. Grama çevirirken quantity yuvarlanmasın.
3. "1 porsiyon = ... g" isteğe bağlı alanı: kayıtlı besin, tek besin, gruptaki besin ve tarif malzemesi formlarında.
4. Barkod: 100 g değeri gelirse servingGrams 100 olsun ve gram seçili gelsin. Porsiyon değeri gelirse Open Food Facts'in serving_quantity alanı kullanılsın, yalnızca birimi g ya da ml ise. Emin değilsen boş bırak.
5. Yerler: tek besin, gruptaki besin, tarif malzemesi, tariften ekleme. servingGrams kayıtlı besinden gruba ve tarife, tariften öğüne taşınsın.
6. Kayıtlı tek besinli öğünü düzenlerken miktar da değiştirilebilsin. Miktar değişince kalori, makrolar ve özel besin öğeleri (gizli olanlar dahil) aynı oranda değişsin. Oran yuvarlanmamış değerlerden hesaplansın: 150 -> 15 -> 150 yazınca başlangıç değerlerine dönülsün. Boş ya da geçersiz miktar değerleri değiştirmesin. Elle düzeltilen değer sonraki oranın temeli olsun.
7. Listelerde servingGrams varsa "x1,5" yerine "150 g" yazsın.
8. Aynı adlı besin kütüphanede güncellenirken yeni kayıtta servingGrams yoksa eskisi korunmasın: yeni değerler başka bir porsiyona ait olabilir.
9. Kalan haklar şeridi ve taslaklar gram girişiyle de doğru çalışsın. Seçilen birim taslakta saklansın.

Testler: 100 g'da 250 kcal olan besinden 150 g = 375 kcal; 30 g porsiyonlu besinden 45 g; birim değiştirmenin miktarı değiştirmemesi; 150 -> 15 -> 150; gizli makronun oranlanması; gram bilgisi olmayan eski kayıt, yedek ve taslağın açılması; tariften öğüne gramın taşınması; yedek alıp geri yüklemede gramın korunması; şeridin doğru düşmesi.
Commit: "feat: gramla giriş"
```

## P11: Hızlı ekleme

```text
1. Besin seçme penceresi (SavedFoodPickerSheet): en üstte arama. Büyük/küçük harf ve Türkçe karakter farkı gözetmesin ("sut" yazınca "Süt" çıksın). Arama boşken sırayla "Son yenenler", "Sık yenenler" ve bugünkü kategoriler görünsün.
2. Son ve sık yenenler günlük kayıtlardan hesaplansın, yeni bir kayıt anahtarı açma. Son 30 gün, tek besinler ve grupların içindeki besinler. Aynı ad bir kez görünsün, her listede en çok 8 besin olsun. Hiç yoksa başlık görünmesin.
3. Kütüphanede aynı adlı besin varsa onun değerleri kullanılsın. Yoksa son kayıttan 1 porsiyon değeri çıkarılsın (tek besinde toplam / miktar), kütüphaneye kendiliğinden eklenmesin.
4. Bu listelerden seçince son kullanılan miktar da gelsin. İki tarafta da gram biliniyorsa aynı gram, ikisinde de bilinmiyorsa aynı çarpan, diğer durumda 1 porsiyon. Tarif malzemesi seçerken miktar 1 kalsın. Gruba eklerken miktar formu yine açılsın.
5. Yeni öğünde (tek, grup, tariften) öğün türü saate göre seçilsin: 05:00-10:59 kahvaltı, 11:00-15:59 öğle, 16:00-21:59 akşam, diğer saatler ara öğün. Kullanıcı saati değiştirirse tür de değişsin, türü elle seçtiyse artık değişmesin. Taslaktan ya da AI'dan gelen tür korunsun. Otomatik seçim tek başına taslak oluşturmasın.
6. Öğün menüsüne "Kopyala" ekle: tarih seçtirsin, varsayılan bugün. Ekle penceresine "Dünkü öğünlerden" ekle: seçili günden önceki günün öğünlerini listelesin, seçileni seçili güne kopyalasın. Önceki gün boşsa görünmesin.
7. Kopyada öğünün ve içindeki besinlerin id'si yeni olsun; değerler, miktar, gram, öğün türü ve saati aynı kalsın. Kütüphaneye dokunmasın. Kopyadan sonra "Geri al" çıksın ve yalnızca kopyayı silsin.

Testler: "sut" araması; gruptaki besinin son yenenlerde çıkması; aynı adın bir kez görünmesi; son 150 g'ın gelmesi; kütüphanede olmayan besinin 1 porsiyon değeri; saat sınırları; elle seçilen türün korunması; otomatik türün taslak bırakmaması; kopyanın asıl öğünden bağımsız olması; geri almanın yalnızca kopyayı silmesi.
Commit: "feat: hızlı ekleme"
```

## P12: Otomatik yedek

```text
Klasör
- Ayarlar'a "Otomatik yedek" bölümü ekle. Varsayılan kapalı. Açınca Android'in klasör seçicisi (ACTION_OPEN_DOCUMENT_TREE) açılsın, izin kalıcı alınsın (takePersistableUriPermission).
- Bunu yeni paket eklemeden, küçük bir Kotlin platform kanalıyla yap. Depolama izni isteme. Android dışında bölüm görünmesin.
- Android 11 ve sonrasında ana dizin ve Download klasörünün kendisi seçilemiyor. Seçiciden önce "Belgeler içinde Besin adlı bir klasör aç" gibi kısa bir yönlendirme göster.

Ne zaman
- Uygulama açılınca ya da öne gelince, son başarılı yedeğin üstünden 24 saat geçmişse yedek al. Arka plan servisi ekleme.
- Açılışı yavaşlatmasın, aynı anda iki yedek başlamasın. Telefonun saati geri alınırsa yedekleme takılıp kalmasın.
- "Şimdi yedekle" düğmesi olsun.
- Açılışta veri okunamadıysa ya da uygulamada hiç kullanıcı kaydı yoksa otomatik yedek alma. Yeni kurulumun boş verisi eski yedeklerin yerini almasın.

Dosya
- İçerik elle alınan JSON yedekle aynı olsun (buildBackupMap) ve mevcut geri yükleme ile açılsın.
- Ad: besin_auto_yyyyMMdd_HHmmss.json. Yazdıktan sonra dosyayı geri okuyup içeriği karşılaştır. Aynı değilse yedek başarısız sayılsın.
- Eski yedekleri ancak yeni yedek doğrulandıktan sonra sil. En yeni 7 yedek ile son 6 ayın her birinin en yeni yedeği kalsın. Az önce alınan yedek hiçbir durumda silinmesin.
- Yalnızca adı bu biçime tam uyan dosyalar listelensin ve silinsin. Klasördeki başka hiçbir dosyaya dokunma.

Görünürlük
- Ayarlar'da klasör adı, son başarılı yedeğin tarihi ve varsa son hata görünsün.
- Klasör silinmişse, izin kaybolmuşsa ya da yer yoksa uygulama çökmesin. Ayarlar'da nedeni ve "Klasörü yeniden seç" görünsün. 3 gün başarılı yedek alınamazsa Bugün ekranında kapatılabilir bir uyarı çıksın.
- "Son yedeği paylaş" düğmesi ekle. Altında "Bu klasör telefonun içinde. Telefon kaybolursa yedek de gider, ara sıra başka yere gönder." yazsın.

Kayıt
- Yeni ayar anahtarları ekleyebilirsin, mevcut anahtarlara dokunma. Klasör ve son yedek bilgisi yedek dosyasına girmesin, yedek yüklenince de değişmesin.

Test
- 24 saat kuralı, saatin geri alınması, boş veri, yarım yazma, silme kuralı, yabancı dosyalar, kaybolan izin ve otomatik yedeğin geri yüklenmesi için test yaz.
- Kotlin tarafı bu testlerde çalışmaz. APK'nın derlendiğini kontrol et. Emülatör varsa klasör seçimini, yedek almayı ve uygulamayı yeniden başlatınca iznin kaldığını orada dene. Yoksa denemediğini yaz.
```

## P13: Sessiz kayıt hataları

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

- B-32: Su, antrenman türü, cheat day, hedef, kilo, kategori, egzersiz ve ayarlar diske yazılamazsa ekrandaki değer eski haline dönsün ve kullanıcı uyarılsın. Öğün kaydındaki mevcut yaklaşımı kullan.
- Hızlı art arda dokunuşlarda (örneğin +250 ml) başarısız bir yazma, sonradan başarıyla kaydedilen değeri geri almasın. Hedef değişiminde varsayılan hedef ile günlerin hedefi birbirinden kopmasın.
- B-33: 0 kalorili tarif öğün olarak eklenebilsin. Bütün miktarlar 0 ise yine engellensin.
- Kütüphaneye aynı adla besin kaydetmenin eski değerleri uyarısız değiştirip değiştirmediğini doğrula. Değiştiriyorsa kaydetmeden önce onay iste. Vazgeçilirse form ve taslak dursun, öğün de yarım kaydedilmesin.
- Her madde için önce başarısız olan testi yaz.
```

## P14: Tarif düzeltmeleri

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

Tarif oluştururken
- "Malzeme ekle" formuna barkod okuma ekle. Öğün grubundaki besin formuyla aynı davransın: önce kayıtlı besinlere bak, sonra Open Food Facts'e. 100 g bilgisi ve hatalar formun içinde görünsün.
- Besinlerimden seçince malzeme hemen eklenmesin. Malzeme formu besinle dolu açılsın, miktar porsiyon ya da gram olarak sorulsun. Vazgeçilirse eklenmesin.
- Özel besin öğeleri ve foodId besinle birlikte taşınsın. Formda barkodla başka besine geçilirse eskisinin bu bilgileri kalmasın.
- Malzeme formu yarım kalırsa öğün grubundaki gibi taslakta saklansın. Eski tarif taslakları açılmaya devam etsin.
- Öğün grubundaki besin formu ile ortak kullanılabilecek kısımları tekrar yazma.

Tarifi öğün olarak eklerken
- Tarife isteğe bağlı "Kaç porsiyon çıkıyor?" alanı ekle. Eski tariflerde boş kalsın.
- Eklerken üstte "Ne kadar yedin?" alanı olsun. Porsiyon sayısı biliniyorsa porsiyonla girilsin ve 1 porsiyonla başlasın. Bilinmiyorsa tarifin katıyla girilsin ve 1 (tamamı) ile başlasın. 1/4, 1/2 ve Tamamı kısayolları olsun.
- Bu alan bütün malzemeleri aynı oranda değiştirsin. Her malzeme ayrıca porsiyon ya da gramla değiştirilebilsin. Elle değiştirilen malzeme, sonraki oran değişikliğinde yeni değerinden oranlansın.
- Alan silinip yeniden yazılınca ya da 0 yazılınca malzeme miktarları kaybolmasın. Miktar 0 ise ekleme kapalı olsun. Oranlama yuvarlama hatası biriktirmesin.
- Kalan haklar şeridi ve taslak yeni miktarı kullansın. Eski taslaklar aynı miktarlarla açılsın. Öğün eklemek tarifin kendisini değiştirmesin.

Besin seçme penceresi
- "Son yenenler" ve "Sık yenenler" başlığa dokununca daralıp açılsın. Son durum hatırlansın ve pencereyi kullanan bütün ekranlarda geçerli olsun. Arama bundan etkilenmesin.

Test
- Barkod, vazgeçme, eski tarif, eski taslak ve eski yedek için test yaz.
- 4 porsiyonluk 1200 kcal'lik tarifte 1 porsiyonun 300 kcal eklediğini, bir malzeme elle değiştirildikten sonra oranlamanın doğru kaldığını test et.
```

## P15: Pişirdiklerim ve kap ağırlığı

```text
docs/PROMPTLAR.md içindeki ortak kurallara uy.

Temel kural: Su buharlaşınca ağırlık değişir, toplam kalori değişmez. Yenen pay = kasedeki gram / tenceredeki net gram.

Kaplarım
- Kullanıcı tencere ve kaselerin adını ve boş ağırlığını kaydedebilsin, düzenleyebilsin, silebilsin.
- Yemek tartılan yerlerde kap seçilebilsin. Tartıdaki toplam yazılınca kabın ağırlığı düşülsün ve net gram gösterilsin. Kap seçmeden doğrudan net gram da yazılabilsin.
- Kabı sonradan değiştirmek ya da silmek eski kayıtları değiştirmesin.

Pişirme
- Tarif kartına "Pişirdim" ekle. O günkü malzeme miktarları değiştirilebilsin, tarifin kendisi değişmesin. Malzemelerin kopyası pişirme kaydında dursun.
- Pişmiş ağırlık ve "Kaç kase çıktı?" isteğe bağlı olsun. Kayıt ikisi de boşken açılabilsin, sonra doldurulabilsin. Porsiyon sayısı tarifte varsa hazır gelsin.
- Pişirme formu yarım kalırsa taslak olarak saklansın.

Yeme
- Öğün ekleme menüsünde ve Tarifler'in yanında "Pişirdiklerim" görünsün. Bitmemiş yemekler kalan gram, kase ve kaloriyle listelensin.
- Miktar gramla, kaseyle ya da kalanın oranıyla (1/4, 1/2, tamamı) girilsin. Ağırlık bilinmiyorsa gram seçeneği kapalı olsun ve nedeni yazsın.
- Yemek normal bir öğün grubu olarak eklensin, malzemeler yenen paya göre oranlansın. Kalan haklar şeridi çalışsın.
- Kalandan fazlası girilirse uyar, istenirse kalanın tamamını ekle.
- "Bitti" ile yemek listeden kalksın, geri alınabilsin. Eklenmiş öğünler değişmesin.

Kalan hesabı
- Öğüne isteğe bağlı olarak pişirme kaydının id'si ve yenen pay (bütün yemeğin oranı) yazılsın. Kalan ayrıca saklanmasın, öğünlerdeki paylardan hesaplansın. Böylece öğün silinince, taşınınca ya da geri alınınca kalan kendiliğinden doğru olur.
- Kopyalanan öğün de yenmiş sayılsın. Kalan yetmiyorsa kopya bağlantısız eklensin ve kullanıcıya söylensin.
- Bağlı öğün elle düzenlenirse pay değişmesin, bu formda kısaca belirtilsin.
- Pişirme kaydı silinirse öğünler aynen kalsın.

Yeniden tartma
- "Yeniden tart" ile tenceredeki net gram güncellensin. Kalan kalori yeni ağırlığa dağıtılsın. Önceden eklenen öğünler değişmesin.

Tartı farkı
- Gramla miktar girilen malzeme ve yeme formlarına küçük bir "tartı farkı" aracı ekle: önceki ve sonraki tartı değeri yazılınca aradaki fark grama aktarılsın. Hem ekleme hem tencereden alma için çalışsın.

Veri
- Yeni alanlar isteğe bağlı olsun. Eski öğünler, tarifler, taslaklar ve yedekler aynen açılsın.
- Yeni bölümler JSON yedeğine, geri yüklemeye, güvenlik kopyasının boş bölümlerine ve otomatik yedeğin "kullanıcı kaydı var mı" kontrolüne girsin. Meal.duplicate yeni alanları taşısın.
- Yazma hatalarında P13'teki yaklaşımı kullan.

Test
- 1200 kcal'lik yemek, dolu tencere 3300 g, boş tencere 900 g: 300 g yiyince 150 kcal eklenmeli, 1050 kcal ve 2100 g kalmalı.
- Sonra yeniden tartınca net 2000 g: 200 g yiyince 105 kcal eklenmeli, 945 kcal ve 1800 g kalmalı.
- Kase yolu, öğün silme, taşıma, geri alma, kopyalama, fazla miktar, ağırlıksız kayıt ve eski yedek için de test yaz.
- Emülatörde pişir, tart, ye, yeniden tart, bitir akışını baştan sona dene.
```
