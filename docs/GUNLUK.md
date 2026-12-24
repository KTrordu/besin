# Proje Günlüğü

En yeni kayıt üstte. Her oturumda tarih, yapılanlar, kararlar ve sıradaki iş yazılır.

## Kararlar

| Tarih | Karar | Gerekçe |
|---|---|---|
| 2026-12-22 | Proje dokümanlarının ana kopyası repodaki `docs/` klasörü | Kodla birlikte sürümlenir, Claude ve Codex aynı kaynağı okur |
| 2026-12-23 | Hatalar Claude Code ile düzeltilecek, promptlar `docs/PROMPTLAR.md` içinde | Maikrev'in tercihi |
| 2026-12-23 | Antrenman takibi kapalıyken Antrenman sekmesi tamamen gizlenir, kayıtlar silinmez (B-16) | Maikrev'in tercihi |

## 2026-12-24: B-39, pişirilen yemeğin malzemeleri son yenenlerde

- P14 ve P15 telefonda denendi, sorun yok. `main` push edildi (b0bfcac), "Analyze and test" akışı başarılı.
- Pişirme kaydına bağlı öğünler (`Meal.cooked` dolu) artık "Son yenenler", "Sık yenenler", son miktar ve aramadaki günlük sonuçlarında sayılmıyor. Tek besinler, elle girilen öğünler ve doğrudan tariften eklenenler eskisi gibi. Kayıt biçimi değişmedi.
- Kütüphane boşsa ve günlükte yalnızca böyle öğünler varsa "Besinlerimden seç" çıkmıyor; yoksa boş bir pencere açılırdı.
- Testler: `test/utils/food_history_test.dart`, `test/screens/quick_add_test.dart`; ikisi de düzeltmeden önce başarısızdı.
- `flutter analyze` temiz, `flutter test`: 584 test geçti. Düzeltme push edilmedi, telefona kurulmadı. `graphify` komutu bulunamadığı için graf güncellenmedi.

## 2026-12-24: P15, pişirdiklerim ve kap ağırlığı

- Tarif kartında "Pişirdim", Tarifler'in yanında ve öğün ekleme menüsünde "Pişirdiklerim" var. Yemek gramla, kaseyle ya da kalanın oranıyla yeniyor; kalan, öğünlerdeki paylardan hesaplanıyor.
- "Kaplarım" boş ağırlıkları tutuyor. Tartı farkı aracı gramla miktar girilen formlarda.
- Yeni kayıt anahtarları `cooked_dishes` ve `vessels`; ikisi de yedeğe giriyor. Yedek sürümü 2 kaldı.
- Kararlar:
  - Ağırlık, tartıldığı anda kalan payla birlikte saklanıyor. Yemekten yendikten sonra ilk kez tartılırsa yazılan ağırlık kalanın ağırlığı sayılıyor. Kase sayısı ise her zaman yemeğin tamamı içindir.
  - Ekranda kalan olarak görünen gram ya da kase yazılırsa kalanın tamamı sayılıyor (yarım gram pay), yuvarlamadan kırıntı kalmasın diye.
  - Tamamı yenen yemek kendiliğinden "Bitenler"e geçiyor, bir öğünü silinirse geri geliyor. "Bitti" yalnızca listeyi etkiliyor, kalanı sıfırlamıyor.
  - Yemeğin kaydı silinmişse ondan gelen öğünün kopyası uyarısız ve bağlantısız ekleniyor.
  - Yeme formu da taslak bırakıyor ve "Yarım kalan" kartında görünüyor.
  - Taslakta seçili kap sonradan düzeltilirse yeni ağırlığı, silinirse eski ağırlığı kullanılıyor.
  - Kaplar tartı farkı aracında da seçilebiliyor: boş ağırlık önceki değere yazılıyor.
- Sınırlar: kaydedilen yemeğin malzemeleri sonradan düzenlenemiyor. Yeniden tartmadan önceki bir öğün silinirse kalan gram orantılı artıyor; tencere o sırada yeniden tartılmalı. Yemeklerden önceki bir yedek yüklenince, diğer bölümlerde olduğu gibi, telefondaki yemekler ve kaplar kalıyor.
- Testler: `test/providers/cooked_dishes_test.dart`, `test/screens/cooking_test.dart`; `layout_test.dart` yeni ekranları da geziyor.
- Emülatörde (debug, Türkçe) baştan sona denendi: tarif, kap 900 g, toplam 3300 g, form yarım bırakılıp uygulama kapatıldı ve taslak geldi, tartı farkıyla 300 g -> 150 kcal, kalan 1050 kcal / 2100 g; yeniden tartım 2000 g; 200 g -> 105 kcal, kalan 945 kcal / 1800 g; "Bitti" ve "Bitenler"den geri alma. Gün toplamı 255 kcal. Telefona bir şey kurulmadı.
- Denemede bulundu, düzeltildi: miktar girmeden "Oran"a dokunmak "Yarım kalan" kaydı bırakıyordu.
- `flutter analyze` temiz, `flutter test`: 582 test geçti. `graphify` komutu bu makinede bulunamadı, bilgi grafiği güncellenmedi.

## 2026-12-24: Test düzeltmesi, sınırsız bekleme

- `auto_backup_provider_test.dart` içindeki "no backup starts from half-restored data..." testi yedeğin yazmaya başlamasını sınırsız bekliyordu. Artık yedek yazmadan biterse ya da 10 saniye geçerse yedeğin sonucunu yazan bir hatayla duruyor. Beklentiler değişmedi.
- Dosya 10 kez art arda çalıştırıldı: takılan ya da başarısız olan yok.
- `FoodLibraryProvider` açıklaması `FoodList`'in üstünden kendi sınıfına taşındı.
- `flutter analyze` temiz, 551 test geçti. Push edilmedi, telefona kurulmadı. `graphify` komutu bulunamadığı için graf güncellenmedi.

## 2026-12-24: P14, tarif düzeltmeleri

- Tarif malzemesi ve öğün grubundaki besin artık aynı formu kullanıyor (`widgets/food_form_sheet.dart`): barkod, miktar sorma, yarım kalanı taslakta saklama.
- Tarifte isteğe bağlı porsiyon sayısı (`Recipe.servings`), eklerken "Ne kadar yedin?" alanı ve 1/4, 1/2, Tamamı kısayolları var.
- "Son yenenler" ve "Sık yenenler" daralıp açılıyor. Yeni kayıt anahtarı `collapsed_food_lists`.
- Kararlar:
  - Seçilen besinin formu kaydedilmeden kapanırsa malzeme eklenmez, öğün grubundaki gibi "Yarım kalan besin" satırı kalır. Tarif, bu satır tamamlanmadan ya da silinmeden kaydedilmez.
  - Kısayollar porsiyonun değil tarifin tamamının parçasıdır: 4 porsiyonluk tarifte 1/4, 1 porsiyondur.
  - "Ne kadar yedin?" boş, 0 ya da geçersizken ekleme kapalıdır; malzemeler ve kalan haklar şeridi son geçerli miktarda kalır.
  - Boşaltılan ya da 0 yazılan malzeme oran değişince geri gelmez.
  - Taslaktan sonra tarifin porsiyon sayısı değişirse yenen pay korunur (4'te 2 ise 6'da 3). Eski taslak tarifin tamamı sayılır.
  - Porsiyon sayısı en çok 999,99. Kayıttaki geçersiz değer yok sayılır, tarif bozuk sayılmaz.
  - Listelerin daraltılmış olması yedeğe girmez.
- Testler: `test/screens/recipe_test.dart`; `layout_test.dart` tariften ekleme penceresini de geziyor ve toplam satırındaki taşmayı buldu, düzeltildi. "Ne kadar yedin?" alanı ve açılan miktar formu yüzünden eski testlerin bazı adımları güncellendi.
- `flutter analyze` temiz, 551 test geçti. Push edilmedi, telefona kurulmadı, emülatörde denenmedi. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Sıradaki iş: telefonda deneme, sonra push.

## 2026-12-24: P13, sessiz kayıt hataları (B-32, B-33, B-37, B-38)

- Gece dalı telefonda denendi, sorun çıkmadı. `main`'e fast-forward alındı ve push edildi, GitHub'daki "Analyze and test" akışı geçti.
- Yazılamayan her değişiklik eski değerinde kalıyor ve kullanıcı uyarılıyor. Değişiklikler sırayla yazılıyor; başarısız olan yalnızca kendisini etkiliyor.
- Yazılamayan değer Android'in belleğinde kalıp sonraki kayıtla diske gidiyordu. Öğün ve besin kaydında da vardı, düzeltildi.
- 0 kalorili tarif eklenebiliyor. Aynı adlı besinin değerleri değişecekse önce soruluyor.
- Kararlar:
  - Değer önce yazılıyor, sonra ekranda değişiyor; geri alma adımı yok. Öğün kaydı da bu yola geçti.
  - Hedefler, günlerin hedefleri ve su ayarları birlikte yazılıyor: ya hepsi ya hiçbiri.
  - Ayarlar'da hedef, kilo ya da besin öğesi kaydedilemezse yazılan metin alanda kalıyor, yeniden denenebilsin diye.
  - Seri kaydı yazılamazsa uyarı çıkmıyor, seri günlerden yeniden hesaplanıyor.
  - Değerler aynıysa (yalnızca adın harf büyüklüğü farklıysa da) onay sorulmuyor. Kayıtlı bir besini düzenlerken adını başka bir besinin adıyla aynı yapmak eskisi gibi ikisini de tutuyor.
- Testler: `test/providers/failed_saves_test.dart`, `test/screens/failed_saves_test.dart`, `test/screens/replace_food_test.dart`. `test/helpers/phone_prefs.dart` yazılamayan değeri Android gibi bellekte tutuyor.
- `flutter analyze` temiz, 525 test geçti. Push edilmedi, telefona kurulmadı. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Sıradaki iş: telefonda deneme, sonra push.

## 2026-12-24: Gece çalışması (G1-G8)

- `gece-2026-12-24` dalında yapıldı, push edilmedi, `main` değişmedi. İş iş ayrıntı, kararlar ve denenmeyenler: `GECE.md`.
- Yeni: su hedefi ve bardak boyu, öğünü başka güne taşıma, kiloda 7 günlük ortalama, haftalık özet kartı, Android ana ekran widget'ı. Otomatik yedek 7 farklı günü sayıyor.
- Hata taramasında B-23 - B-36 bulundu; B-32 (kaydedilemeyen su, hedef, kilo ve ayar bildirilmiyor) ve B-33 (0 kalorili tarif) açık.
- Yeni ayar anahtarları: `water_goal_ml`, `water_glass_ml` (yedeğe girer, eski yedekte olmayabilir). Widget özeti ayrı bir Android dosyasında, yedeğe girmez.
- SQLite ölçüldü, şimdilik gerekli değil: `VERITABANI.md`.
- Telefona kurulmadı. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Sıradaki iş: telefonda deneme, sonra birleştirme kararı.

## 2026-12-24: P12, otomatik yedek

- P11 telefonda denendi, sorun çıkmadı; main push edildi. GitHub'daki "Analyze and test" akışı geçti.
- Ayarlar'da "Otomatik Yedek" var: seçilen klasöre günde bir JSON yedek, doğrulama, eskileri temizleme, "Şimdi yedekle", "Son yedeği paylaş". Yeni paket ve depolama izni yok.
- Yeni kayıt anahtarı `auto_backup`. Yedeğe girmez, yedek yüklenince değişmez.
- Kararlar:
  - "Son 6 ay", yedeği olan en yeni 6 aydır. Arada yedeksiz ay varsa daha eski bir ay da kalır. Böylece saati bir kez ileri kaymış telefon eski aylık yedekleri sildirmez.
  - Kullanıcı kaydı yoksa "Şimdi yedekle" de yedek almaz. Hedefler, ayarlar ve hazır kategoriler kayıt sayılmaz.
  - Klasör seçilince 24 saat beklenmeden ilk yedek alınır.
  - Kapatınca klasör izni bırakılır, dosyalar kalır. Yeniden açınca klasör yine seçilir.
  - Bugün ekranındaki uyarı yalnızca son deneme başarısızsa çıkar; uygulamanın günlerce açılmaması uyarı sebebi değil. Kapatılırsa 3 gün sonra yeniden çıkar.
- Sınırlar: silinen klasör ancak bir sonraki yedek denemesinde fark edilir. Dosya sağlayıcı dosyaya başka bir ad verirse yedek başarısız sayılır ve o dosya silinmez.
- Testler: `auto_backup_provider_test.dart`, `auto_backup_files_test.dart`, `auto_backup_test.dart`. `flutter analyze` temiz, 400 test geçti. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Android 16 emülatöründe debug APK ile denendi: klasör seçimi, boş veri, yedek alma, silme kuralı, yeniden başlatınca iznin kalması, silinen klasör, izin kaybı, dolu disk, eski yedekli klasöre yeni kurulum, paylaşma penceresi. Emülatörde yedek geri yüklenmedi, o yalnızca testte denendi. Telefona kurulmadı, push edilmedi.
- Sıradaki iş: telefonda deneme, sonra push.

## 2026-12-24: P11, hızlı ekleme

- Besin seçme penceresinde arama, "Son yenenler" ve "Sık yenenler" var; son miktarla geliyorlar. Yeni öğünün türü saate göre seçiliyor. Öğün menüsünde "Kopyala", ekle penceresinde "Dünkü öğünlerden" var, ikisi de geri alınabiliyor.
- Yeni kayıt anahtarı yok, eski kayıtların biçimi değişmedi.
- Kararlar:
  - Bir besin iki listede birden görünmez: önce "Son yenenler", kalanlardan en az 2 kez yenenler "Sık yenenler". Son 30 günde 8'den az farklı besin varsa "Sık yenenler" çıkmaz.
  - Son yenenler güne ve öğün saatine göre sıralanır, kaydın girildiği ana göre değil. İleri tarihli kayıtlar sayılmaz.
  - Arama kütüphanede ve son 30 günün kayıtlarında çalışır. Aramada da son miktar gelir, satırda miktar ve kalorisi yazar. Kategoriden seçince miktar eskisi gibi 1 porsiyon.
  - Kütüphane boşken de son 30 günde kayıt varsa "Besinlerimden seç" görünür. Kütüphanede olmayan besin saat simgesiyle ayrılır.
  - Taslaktan gelen tür elle seçilmiş sayılır, saat değişince de değişmez.
  - "Dünkü öğünlerden" seçili günden önceki günü gösterir, altında tarihi yazar.
  - Kopyada favori işareti ve barkod da kalır, kayıt zamanı yenidir. "Geri al" 6 saniye durur.
- Sınırlar: P2'den (2026-12-23) önce miktarı 1'den farklı kaydedilmiş tek besinlerde özel besin öğeleri çarpılmamıştı; böyle bir kayıttan çıkarılan 1 porsiyonluk lif gibi değerler düşük kalır. Adı aynı ama içeriği farklı iki besin tek besin sayılır.
- Testler: `test/screens/quick_add_test.dart`, `test/utils/food_history_test.dart`. `flutter analyze` temiz, 362 test geçti. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Etiket düzeltmesi ve P11 yerelde; push edilmedi, telefona kurulmadı, emülatörde denenmedi.
- Sıradaki iş: telefonda deneme, sonra push ve otomatik yedek.

## 2026-12-24: Porsiyon gramı etiketi

- P10 telefonda denendi, sorun çıkmadı; main push edildi. GitHub'daki "Analyze and test" akışı geçti.
- Değerlerin 1 porsiyon için girildiği formlarda alanın adı "Bu değerler kaç g için?" oldu. Toplam gösteren öğün düzenlemede "1 porsiyon = … g" kaldı.
- Gramı bilinen bir besinde yalnızca bu alan değişirse altında "Değerler değişmedi, … g için geçerli sayılacak" yazıyor. Kaydı engellemiyor. Kalori ya da makrolardan biri de düzeltilince ya da gram eski haline dönünce uyarı kayboluyor.
- Etiket yarım satıra sığmadığı için gruptaki besin ve tarif malzemesi formunda alan kendi satırına alındı.
- Testler: `grams_test.dart` ekleri. `flutter analyze` temiz, 333 test geçti. Yerelde, push edilmedi.

## 2026-12-24: P10, gramla giriş

- Miktar artık porsiyon ya da gram olarak girilebiliyor. Kayıtta miktar yine porsiyon çarpanı, yanında isteğe bağlı `servingGrams` var. Eski kayıtlar, yedekler ve taslaklar değişmeden açılıyor; yedek sürümü 2 kaldı.
- Kayıtlı tek besinli öğün düzenlenirken miktar da değişiyor; kalori, makrolar ve özel besin öğeleri gizli olanlarla birlikte oranlanıyor.
- Kararlar:
  - Yeni eklenen besinde gram yalnızca 1 porsiyon 100 g ise seçili gelir, diğerlerinde porsiyon. Kayıtlı bir miktar açılırken, listede gram yazdığı için gram seçili gelir.
  - "1 porsiyon = … g" değişince miktar (çarpan) korunur, gram yeniden hesaplanır. Bu değişiklik kaydedilmiş toplamları etkilemez.
  - Tariften eklemenin taslağında, tarifteki porsiyon gramı sonradan değiştiyse yazılan gram korunur.
  - Birimi yazmayan `serving_quantity` kullanılmaz.
  - Gramda üst sınır 99999,99 g; porsiyondaki 999,99 sınırı aynı.
- Sınırlar: "1 porsiyon" gramını değiştirmek besin değerlerini çevirmez (100 g'lık değerler 30 g'a kendiliğinden inmez). Sıvılarda da "g" yazıyor. Yalnızca birim değiştirip formu kapatmak da taslak bırakır.
- Testler: `test/screens/grams_test.dart`, `test/utils/quantity_controller_test.dart`, `test/models/serving_grams_test.dart`. `flutter analyze` temiz, 328 test geçti. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Bu iş ve taslak düzeltmesi yerelde; push edilmedi, telefona kurulmadı, emülatörde denenmedi.
- Sıradaki iş: telefonda deneme, sonra hızlı ekleme.

## 2026-12-24: Taslak ve kalan hak pürüzleri

- B-22, P8 ve P9 telefonda denendi, sorun çıkmadı; main push edildi. GitHub'daki "Analyze and test" akışı geçti.
- Gruptaki besin formunda boş miktar şeritte de 1 sayılıyor, kayıttaki gibi.
- Form açılırken taslağın `newId`'si zaten kayıtlı bir öğüne, tarife ya da besine aitse taslak yüklenmiyor ve siliniyor. Önceden yalnızca uygulama açılışında bakılıyordu.
- Testler: `drafts_test.dart` ve `remaining_card_test.dart` ekleri.

## 2026-12-24: P9, taslakların saklanması

- Öğün, öğün grubu, tariften ekleme, tarif ve kayıtlı besin formları kaydedilmeden kapanınca içerik saklanıyor; aynı form aynı gün için açılınca dolu geliyor. "Temizle" formun içinden geri alınabiliyor.
- Ana ekranda "Yarım kalan" kartı var. Öğünü artık olmayan düzenleme taslakları da orada çıkıyor ve yeni öğün olarak kaydediliyor.
- Kararlar: grupta yarım kalan besin varken grup kaydedilmiyor, önce tamamlanması ya da silinmesi isteniyor. Bir grupta birden çok yarım besin olabiliyor. Kayıtlı besinlerden seçilip penceresi kapatılan besin de yarım sayılıyor.
- Diske yazılamayan öğün, besin ya da tarif artık sessizce geçilmiyor: form açık kalıyor ve mesaj çıkıyor.
- Tarif ya da kayıtlı besin silinince düzenleme taslağı da siliniyor.
- Sınırlar: tarif formundaki malzeme penceresinin yarım hali saklanmıyor. AI kartındaki metin ve fotoğraf da saklanmıyor. Silinmiş bir besinin ya da tarifin düzenleme taslağı yedek yüklenince ulaşılamaz kalır, 7 gün sonra silinir.
- Testler: `test/screens/drafts_test.dart`. `flutter analyze` temiz, 281 test geçti. `graphify` komutu bulunamadığı için graf güncellenmedi.
- P8 ve P9 yerelde; push edilmedi, telefona kurulmadı, emülatörde denenmedi.
- Sıradaki iş: telefonda deneme, sonra gramla giriş.

## 2026-12-24: P8, eklerken kalan haklar

- Tek besin, öğün grubu, gruptaki besin ve tariften ekleme formlarının üstünde sabit bir şerit var: şu an kalan ve ekleyince kalan kalori ile takibi açık makrolar. Aşılan hedef hata renginde yazılıyor.
- Hesap formun gününe ve o günün hedefine göre. Düzenlenen öğünün eski değeri kalandan düşülmüyor. Cheat day'de şerit gizli.
- Şerit altta değil üstte: klavye ve alttaki mesajlar onu örtmüyor. Dar ekranda alt satıra iniyor.
- Boş miktar istendiği gibi 0 sayılıyor. Gruptaki besin formu ise boş miktarı eskisi gibi 1 olarak kaydediyor.
- Testler: `test/screens/remaining_card_test.dart`. Emülatörde ya da telefonda denenmedi.

## 2026-12-23: CSV biçimi (B-22)

- Uygulama dili İngilizce değilse CSV noktalı virgülle ayrılıyor ve ondalıkta virgül kullanıyor. İngilizcede biçim aynı. BOM, sütun sırası ve tırnaklama korundu.
- P6, B-21 ve P7 telefonda denendi, sorun çıkmadı; main push edildi. GitHub'daki "Analyze and test" akışı ilk çalışmasında geçti.
- Testler: `csv_export_test.dart` ekleri. Dosya gerçek Excel'de açılarak denenmedi.
- `flutter analyze` temiz, 244 test geçti. B-22 yerelde; push edilmedi, telefona kurulmadı.
- Sıradaki iş: CSV'yi Türkçe Excel'de deneme, sonra push.

## 2026-12-23: P7, küçük hatalar, temizlik, CI (B-19, B-20, B-12'nin test kısmı)

- B-19'daki bütün maddeler düzeltildi. CSV'nin sonuna her özel besin öğesi için bir sütun eklendi, eski sütunların sırası aynı.
- Kullanılmayan kod silindi, tekrar eden yardımcılar birleştirildi. Barkod akışı iki ekranda ayrı kaldı, büyük dosyalar bölünmedi.
- `graphify-out/cache` izlenmiyor, diskte duruyor. `graphify` komutu bulunamadığı için graf güncellenmedi.
- Her push'ta `flutter analyze` ve `flutter test` çalışacak. Akış henüz GitHub'da çalışmadı, ilk push'ta görülecek.
- iOS adımı ertelendi: uygulama Android'de kullanılıyor.
- Testler: `small_fixes_test.dart`, `csv_export_test.dart`, `name_order_test.dart`. Yaz saati düzeltmesi Türkiye saatinde denenemedi, yalnızca takvim hesabı test edildi.
- `flutter analyze` temiz, 241 test geçti. P6, B-21 ve P7 yerelde; push edilmedi, telefona kurulmadı.
- Sıradaki iş: telefonda deneme, sonra push.

## 2026-12-23: Güvenlik kopyaları (B-21)

- Ayarlar'ın altında "Güvenlik Kopyaları" bölümü var: tarihiyle liste, paylaşma ve onaylı geri yükleme (mevcut güvenli yükleme akışı).
- Yeni bir yükleme başarıyla bitince en yeni 3 kopya kalıyor. Reddedilen ya da yarıda kalan yükleme hiçbir kopyayı silmiyor.
- Aynı saniyede alınan iki kopya artık birbirinin üzerine yazılmıyor.
- Yeni kopyalar boş bölümleri de içeriyor, geri dönünce yüklenen yedeğin kayıtları arada kalmıyor. Bu değişiklikten önce alınmış kopyalarda boş bölümler yazılı değil.
- Testler: `test/services/safety_copies_test.dart`, `startup_and_restore_test.dart` ekleri.

## 2026-12-23: P6, kilo geçmişi ve Antrenman sekmesi (B-15, B-16)

- P5 telefonda denendi, sorun çıkmadı; main push edildi. P6 yerelde.
- Ayarlar'daki kilo bölümünden "Kilo Geçmişi" açılıyor: geçmiş güne ekleme, düzeltme (tarih dahil) ve onaylı silme. Her günün tek kaydı var; dolu bir gün seçilirse form uyarıyor.
- Kilo grafiği günleri gerçek aralığıyla çiziyor. Eşit olmayan aralıklarda taşmaması için çizgi artık düz.
- Antrenman takibi kapanınca sekme gizleniyor, açılınca kayıtlarla birlikte dönüyor.
- Testler: `test/screens/weight_history_test.dart`, `test/screens/navigation_test.dart`.

## 2026-12-23: P5, öğün grubu ve barkod (B-13, B-14, B-17, B-18)

- P1-P4 telefonda denendi, sorun çıkmadı; main push edildi. P5 yerelde, push edilmedi.
- Öğün grubundaki besin formu barkod değerinin 100 g mı 1 porsiyon mu olduğunu gösteriyor. Barkod hataları da formun içinde görünüyor; form klavye açıkken kaydırılabiliyor.
- Özel besin öğeleri kayıtlı besinden gruba ve tarife, tariften öğüne taşınıyor ve miktarla çarpılıyor. Bu formlarda alanları yok, yalnızca taşınıyorlar.
- Eski grup ve tarif kayıtları değişmedi. Eski bir tarifte lif gibi değerlerin sayılması için malzeme yeniden eklenmeli.
- Open Food Facts: 404 "bulunamadı"; 429, 5xx ve okunamayan yanıt "veritabanına ulaşılamıyor". Metin olarak gelen sayılar okunuyor.
- Testler: `test/screens/meal_group_test.dart`, servis ve model testlerine ekler. `flutter analyze` temiz, 207 test geçti.
- Sıradaki iş: P5'i telefonda deneme, sonra push ve P6.

## 2026-12-23: P4, yedek yükleme ve bozuk kayıt (B-01, B-02)

- Yedek yüklenince üç provider da yenileniyor. Yükleme sırasında ekran kilitli.
- Yedek yazılmadan önce tamamı doğrulanıyor ve mevcut verinin kopyası uygulama belgeler klasörüne alınıyor. Yazma hatasında eski değerlere dönülüyor.
- Daha yeni sürümün yedeği anlaşılır bir mesajla reddediliyor. Sürüm 1 ve 2 çalışıyor.
- Bozuk tek kayıt açılışı durdurmuyor; ham hali `corrupt_records` anahtarında saklanıyor ve bir kez bildiriliyor.
- Açılış hata ekranı telefonun dilinde ve ham veriyi dışa aktarabiliyor.
- Güvenlik kopyaları otomatik silinmiyor ve uygulama içinden açılamıyor; gerekirse ayrıca ele alınmalı.
- Testler: `test/services/backup_safety_test.dart`, `test/screens/startup_and_restore_test.dart`.
- Gerçek cihazda ya da emülatörde deneme yapılmadı. Sıradaki iş: telefonda elle deneme, sonra push ve P5.

## 2026-12-23: P3, gün geçişi ve hedef (B-05, B-10)

- Uygulama gece yarısında ve öne gelince yeni güne geçiyor, seriyi yeniden hesaplıyor. Bilerek seçilmiş başka bir gün değişmiyor.
- Öğün, öğün grubu, tarif ve antrenman formları açıldıkları güne yazıyor; silme onayları da öyle.
- Hedef değişikliği bugüne ve ileri tarihli kayıtlara yansıyor, geçmişe dokunmuyor.
- Testler: `test/screens/day_change_test.dart`.

## 2026-12-23: P2, öğün düzenleme (B-07, B-08, B-09)

- Favori öğünü düzenlemek kütüphaneye yazmıyor. Düzenlerken favori yeni açılırsa 1 porsiyon değeri yazılıyor.
- Takibi kapalı makrolar ve listeden çıkarılmış besin öğeleri düzenlemede korunuyor. Ekranda boşaltılan alan siliniyor.
- Yeni öğünde özel besin öğeleri miktarla çarpılıyor. Eski kayıtlar dönüştürülmedi.
- Düzenlerken başka besin seçilir ya da barkod okutulursa miktar 1'e dönüyor; önceden 1 porsiyonluk değer eski miktarla kaydediliyordu.
- Seçilen besinin görünmeyen değerleri (ör. takibi kapalı yağ) yeni öğüne de yazılıyor.
- Aynı adlı besin barkodsuz kaydedilince eski barkod korunuyor.
- Testler: `test/screens/edit_meal_test.dart`.

## 2026-12-23: P1, sayı girişi ve miktar (B-04, B-06)

- Bütün sayı alanları `lib/utils/number_input.dart` üzerinden okunuyor. Virgül ve nokta kabul ediliyor, doğrulama ile kaydetme aynı değeri kullanıyor.
- Dokunulmayan alan kayıttaki tam değeri korur (1/3 gibi miktarlar dahil). Listelerde miktar 3 ondalığa kadar görünür.
- Miktar 0 artık sessizce 1 olmuyor, form uyarıyor. Tariften eklerken okunamayan miktar uyarı veriyor; 0 ya da boş yine malzemeyi atlar.
- Öğün ve kayıtlı besin formlarında ekrandan kayan alanlar da doğrulanıyor.
- Worker miktarı 2 ondalıkla yuvarlıyor, en küçük değer 0,01. **Etkili olması için `ai_proxy` yeniden deploy edilmeli.**
- Testler: `test/utils/number_input_test.dart`, `test/screens/number_input_forms_test.dart`.

## 2026-12-23: P0, AI çalışması commit edildi

- `flutter analyze` temiz, 118 test geçti, `ai_proxy` typecheck temiz. Anahtar taramasında bir şey çıkmadı (B-03, `a2bd76f`).
- `.codex/`, `.vscode/` ve `graphify-out/` commit'e katılmadı.

## 2026-12-23: Prompt planı

- Uygulama şu an Android'de kullanılıyor. Maikrev güncellemelerde ve yedekte bugüne kadar veri kaybı yaşamadı.
- B-01'in yalnızca yedek **yüklenince** ortaya çıktığı not edildi; günlük kullanım hataları öne alındı.
- P0-P7 promptları yazıldı. Sıradaki iş: toplu prompt (P0-P4).

## 2026-12-22: İlk analiz ve haritalama

**Yapılanlar**
- `lib/`, `test/`, `ai_proxy/`, CI ve Android / iOS ayarları incelendi.
- `docs/` altında harita, sorun listesi, yol haritası ve bu günlük oluşturuldu.
- `CLAUDE.md` ve `AGENTS.md` dosyalarına dokümanları gösteren bölüm eklendi.
- Uygulama kodu değiştirilmedi, commit atılmadı.

**Doğrulama sınırı**
- Bulgular kod okumasına dayanıyor. `flutter analyze` ve `flutter test` bu oturumda çalıştırılamadı.
- Worker ayrı bir ortamda sahte Gemini yanıtıyla denendi: yetki, boş istek ve miktar yuvarlama (B-06) davranışları görüldü.

**Sıradaki iş**
- Aşama 0: yedek al, testleri çalıştır, AI çalışmasını commit et.

## Önceki dönem (git geçmişinden)

| Tarih | Gelişme |
|---|---|
| 2026-04-22 | Proje başladı: modeller, kayıt, ekranlar, seri |
| 2026-05-04 | "Besin :3" adı, miktar çarpanı, antrenman etiketleri |
| 2026-05-10 | Cheat day, barkod, su, CSV, iOS derleme akışı |
| 2026-05-17 | Open Food Facts, özel besin öğeleri, seri kuralları, ilk testler |
| 2026-05-18 | 6 dil, mağaza hazırlıkları, JSON yedek |
| 2026-05-25 | Esnek makro günü, görsel iyileştirmeler |
| 2026-07-09 / 10 | İki büyük güncelleme (commit mesajlarında ayrıntı yok) |
| 2026-08-29 | Kategori sıralaması, Full Body türü |
| 2026-09-10 | AI ile doldurma ve Worker (commit edilmedi) |
