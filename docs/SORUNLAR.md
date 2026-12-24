# Sorunlar

Son güncelleme: 2026-12-24. Kaynak: kodun okunarak incelenmesi (B-01 - B-22: 2026-12-22, uygulama çalıştırılmadan). Düzeltmeden önce her madde için sorunu gösteren bir test yazılır. Çözülmüş maddelerin açıklaması ve satır numaraları bulundukları günü anlatır.

Durum: `Açık`, `Yapılıyor`, `Çözüldü (tarih, commit)`. Numaralar değişmez, çözülen madde silinmez. Yollar `lib/` altına göredir.

## Özet

| No | Önem | Sorun | Durum |
|---|---|---|---|
| B-01 | Kritik | Yedek yükleyince besinler, tarifler ve antrenmanlar yenilenmiyor, sonra üzerine yazılabiliyor | Çözüldü (2026-12-23, P4) |
| B-02 | Kritik | Tek bir bozuk kayıt uygulamayı açılmaz hale getiriyor | Çözüldü (2026-12-23, P4) |
| B-03 | Kritik | AI özelliği commit edilmemiş, yalnızca bu bilgisayarda | Çözüldü (2026-12-23, a2bd76f) |
| B-04 | Yüksek | Bazı alanlar virgüllü sayıyı kabul etmiyor | Çözüldü (2026-12-23, P1) |
| B-05 | Yüksek | Gece yarısından sonra uygulama eski günde kalıyor | Çözüldü (2026-12-23, P3) |
| B-06 | Yüksek | Düzenlerken miktar tek ondalığa yuvarlanıyor (0,25 -> 0,3) | Çözüldü (2026-12-23, P1) |
| B-07 | Yüksek | Favori öğünü düzenlemek kayıtlı besinin porsiyon değerini bozuyor | Çözüldü (2026-12-23, P2) |
| B-08 | Yüksek | Takibi kapalı makro, öğün düzenlenince sıfırlanıyor | Çözüldü (2026-12-23, P2) |
| B-09 | Yüksek | Özel besin öğeleri miktarla çarpılmıyor | Çözüldü (2026-12-23, P2) |
| B-10 | Yüksek | Hedef değişikliği, kaydı başlamış bugüne yansımıyor | Çözüldü (2026-12-23, P3) |
| B-11 | Orta | Bütün günler tek metin olarak saklanıyor | Açık |
| B-12 | Orta | GitHub'dan çıkan iOS sürümünde AI yok, testler çalışmıyor | Kısmen (2026-12-23, P7): testler her push'ta çalışıyor, iOS akışı ertelendi |
| B-13 | Orta | Öğün grubunda barkodun 100 g için olduğu söylenmiyor | Çözüldü (2026-12-23, P5) |
| B-14 | Orta | Öğün grubu ve tariflerde özel besin öğeleri kayboluyor | Çözüldü (2026-12-23, P5) |
| B-15 | Orta | Kilo yalnızca bugüne girilebiliyor, silinemiyor | Çözüldü (2026-12-23, P6) |
| B-16 | Orta | Antrenman takibi kapalıyken Antrenman sekmesi duruyor | Çözüldü (2026-12-23, P6) |
| B-17 | Orta | Barkod hataları yanlış mesaj gösteriyor | Çözüldü (2026-12-23, P5) |
| B-18 | Orta | Bazı uyarılar açık pencerenin arkasında kalıyor | Çözüldü (2026-12-23, P5) |
| B-19 | Düşük | Küçük hatalar | Çözüldü (2026-12-23, P7) |
| B-20 | Düşük | Kod ve repo temizliği | Çözüldü (2026-12-23, P7), iki parça bilerek kaldı |
| B-21 | Orta | Yedek yüklemeden önce alınan güvenlik kopyası uygulama içinden açılamıyor ve eski kopyalar birikiyor | Çözüldü (2026-12-23) |
| B-22 | Düşük | CSV Türkçe Excel'de tek sütuna yığılıyor, ondalıklı sayılar tarihe dönebiliyor | Çözüldü (2026-12-23) |
| B-23 | Yüksek | Barkod ya da AI ile değiştirilen besin, önceki besinin özel besin öğeleriyle kaydediliyor | Çözüldü (2026-12-24, G2) |
| B-24 | Orta | Barkod araması ağ hatasıyla bitince öğünün eski barkodu siliniyor | Çözüldü (2026-12-24, G2) |
| B-25 | Düşük | Seri 366 günde duruyor | Çözüldü (2026-12-24, G2) |
| B-26 | Orta | Kategorisi artık olmayan besin hiçbir listede görünmüyor ve düzenlenemiyor | Çözüldü (2026-12-24, G2) |
| B-27 | Düşük | Oklarla 2020 öncesine ya da bir yıldan ileriye gidilince takvim açılmıyor | Çözüldü (2026-12-24, G2) |
| B-28 | Orta | Silinemeyen öğün için uyarı çıkmıyor | Çözüldü (2026-12-24, G2) |
| B-29 | Düşük | İstatistik ekranı açıkken gün değişirse grafiklerde eski günler kalıyor | Çözüldü (2026-12-24, G2) |
| B-30 | Orta | Büyük yazı tipinde grafik yazıları iki kez büyüyor, istatistik başlıkları taşıyor | Çözüldü (2026-12-24, G2) |
| B-31 | Düşük | Yedekten gelen 0 hedef istatistik ekranını bozuyor | Çözüldü (2026-12-24, G2) |
| B-32 | Orta | Su, antrenman türü, cheat day, hedef, kilo ve ayarlar diske yazılamazsa kullanıcı fark etmiyor | Çözüldü (2026-12-24, P13) |
| B-33 | Düşük | 0 kalorili tarif öğün olarak eklenemiyor | Çözüldü (2026-12-24, P13) |
| B-34 | Düşük | Bugün ekranındaki seri animasyonu seri 0 iken de sürekli çalışıyor | Düzeltildi (seri varken yine hareketli) |
| B-35 | Düşük | Seri sayısı değişince Bugün ekranı debug sürümde kırmızı hataya düşüyor | Düzeltildi |
| B-36 | Düşük | Dar ekran ve büyük yazıda taşan yerler | Düzeltildi |
| B-37 | Orta | Aynı adla besin kaydetmek kütüphanedeki eski değerleri uyarısız değiştiriyor | Çözüldü (2026-12-24, P13) |
| B-38 | Düşük | Kategori adı penceresi kapanırken debug sürümde hata veriyor | Çözüldü (2026-12-24, P13) |
| B-39 | Düşük | Pişirdiklerim'den eklenen öğünlerin malzemeleri Son yenenler ve Sık yenenler'i dolduruyor, son miktarları da bozuyor | Çözüldü (2026-12-24) |

## Kritik

### B-01 Yedek yükleme eksik yenileniyor
`providers/nutrition_provider.dart:226` yükleme sonrası yalnızca kendi `init()` metodunu çağırıyor. `FoodLibraryProvider` ve `WorkoutProvider` bellekte eski veriyi tutuyor. Yedekteki besinler ve antrenmanlar yeniden başlatana kadar görünmüyor; **yeniden başlatmadan bir besin ya da egzersiz eklenirse eski liste yedeğin üzerine yazılıyor.**
- Ne zaman olur: yalnızca Ayarlar'dan JSON yedeği **yüklenince**. Uygulamayı güncellemek ya da yedek almak bu sorunu tetiklemez.
- Geçici önlem: yedek yükledikten sonra başka bir şey yapmadan uygulamayı kapatıp aç.
- Çözüm: yüklemeden sonra üç provider'ı da yenile.

### B-02 Bozuk kayıt uygulamayı kilitliyor
`main.dart:32-40` herhangi bir okuma hatasında "yeniden başlatın" ekranını gösteriyor, ama yeniden başlatmak aynı hatayı verir. Ekranda veriyi dışa aktarma ya da kurtarma yolu yok. `importDataFromJson` yalnızca `version` alanına bakıp içeriği doğrulamadan yazdığı için hatalı bir yedek dosyası da bu duruma sokabilir.
- Çözüm: yedeği önce modellerle çözümle, sonra yaz; yüklemeden önce mevcut verinin kopyasını al; bozuk günü atlayıp ham halini sakla; hata ekranına "ham veriyi dışa aktar" ekle.

### B-03 Commit edilmemiş AI çalışması
Son commit 29 Ağustos 2026. AI özelliği 10 Eylül 2026 tarihli ve commit edilmemiş. İzlenmeyenler: `ai_proxy/`, `services/ai_food_service.dart`, `widgets/ai_prompt_card.dart`, `test/services/ai_food_service_test.dart`, `AGENTS.md`. Değişenler arasında iki öğün ekranı, altı dil dosyası, `pubspec.yaml`, `pubspec.lock` ve `Info.plist` var.
- Çözüm: `flutter analyze` ve `flutter test` geçtikten sonra commit ve push.

## Yüksek

### B-04 Virgüllü sayılar
Besin ekleme formunda kalori, makrolar ve özel besin öğeleri (`screens/add_edit_meal_screen.dart:147, 230-239, 661, 675`), ayarlarda hedefler ve kilo (`screens/settings_screen.dart:68-71, 269, 682`) virgülü noktaya çevirmiyor. "72,5" geçersiz sayılıyor. Miktar alanı ve öğün grubu formu çeviriyor. Kayıtlı besin ekranında ana değerler çevriliyor, özel besin öğeleri çevrilmiyor: "2,5" doğrulamadan geçiyor ama sessizce kaydedilmiyor. Ondalık tuşu yalnızca virgül olan telefon klavyelerinde bu alanlara ondalık girilemez.
- Çözüm: tek bir `parseDecimal` yardımcısı, bütün formlarda.

### B-05 Gece yarısı
Seçili tarih uygulama açılırken bir kez belirleniyor ve öne gelişte denetlenmiyor (kodda yaşam döngüsü dinleyicisi yok). Uygulama arka planda kalırsa sabah eklenen kahvaltı düne yazılır. `NutritionProvider` ve `WorkoutProvider` ikisinde de var.
- Çözüm: uygulama öne gelince gün değiştiyse ve seçili gün eski "bugün" ise yeni güne geç, seriyi yeniden hesapla.

### B-06 Miktar yuvarlanıyor
`_formatNum` tek ondalık yazıyor ve düzenleme alanlarını doldurmak için de kullanılıyor: `add_meal_group_screen.dart:417`, `recipe_edit_screen.dart:262`, `use_recipe_sheet.dart:43`. 0,25 -> 0,3, 0,75 -> 0,8, 1,25 -> 1,3. Tariften eklerken hiç dokunmasan bile öğün yuvarlanmış miktarla kaydedilir; çeyrek porsiyonda fark %20. Worker'daki `num()` da AI miktarını aynı şekilde yuvarlıyor (doğrulandı: 0,25 -> 0,3).
- Çözüm: miktar için en az iki ondalık, gösterim ile düzenleme biçimini ayır.

### B-07 Favori düzenleme porsiyonu bozuyor
Düzenleme formu öğünün **toplam** değerlerini gösterir. Favori işaretliyse `_save` (`add_edit_meal_screen.dart:269-282`) bu toplamı 1 porsiyon değeri olarak kütüphaneye yazar; aynı adlı besin güncellenir. Örnek: 78 kcal'lik yumurta x2, favori işaretli kaydedilir; sonra yalnızca saati değiştirilirse kütüphanedeki yumurta 156 kcal olur.
- Çözüm: düzenlemede kütüphaneye yazma ya da değeri miktara böl.

### B-08 Kapalı makro ve silinen besin öğesi
Protein, karbonhidrat ya da yağ takibi kapalıyken bir öğün düzenlenip kaydedilirse o değer 0 olur (`add_edit_meal_screen.dart:231-239`). Listeden çıkarılmış özel besin öğeleri de aynı şekilde silinir (`:240`, `saved_food_edit_screen.dart` `_save`).
- Çözüm: ekranda gösterilmeyen değerleri eski kayıttan taşı.

### B-09 Özel besin öğeleri çarpılmıyor
Yeni öğünde kalori ve makrolar miktarla çarpılıyor, `extraNutrients` çarpılmıyor (`add_edit_meal_screen.dart:250-260`). 5 g lifli besinden 2 porsiyon eklenince lif 5 g yazılır.

### B-10 Hedef bugüne yansımıyor
Her gün kendi hedef kopyasını taşır. `updateDefaultGoals` yalnızca varsayılanı değiştirir. Bugün su ya da öğün eklendiyse ana ekran ve seri eski hedefle devam eder.
- Çözüm: bugünün kaydını da güncelle, geçmiş günlere dokunma.

## Orta

### B-11 Tek parça kayıt
`daily_logs` bütün geçmişi tek JSON'da tutar. Her öğünde ve her "+250 ml" dokunuşunda hepsi yeniden yazılır. Kaba tahmin: günde 6 öğünle yılda yaklaşık 550 KB. Bugün sorun olmayabilir, geçmiş büyüdükçe yavaşlar; ayrıca tek hata bütün geçmişi etkiler (B-02).
- Çözüm: SQLite'a geçiş. Önce B-01 ve B-02 bitmeli, geçişten önce otomatik yedek alınmalı.
- 24 Aralık 2026 ölçümü: 1 yıllık kayıt 1,0 MB, öğün ekleme emülatörde 30 ms; 5 yılda 149 ms. Şimdilik gerekli değil, ayrıntı `VERITABANI.md`.

### B-12 iOS derleme akışı
`.github/workflows/ios_build.yml` `AI_PROXY_URL` vermiyor, bu yüzden çıkan IPA'da AI kartı gizli. Flutter sürümü de sabit değil. Analyze ve testler ayrı akışta (`test.yml`) her push'ta çalışıyor.

### B-13 Grupta barkod birimi
Tek besin formu değerin 100 g için olduğunu gösterir, `_ItemEditorSheet` göstermez. Miktar 1 bırakılırsa 100 g kaydedilir.
- Kalıcı çözüm: gram ile giriş (yol haritasında).

### B-14 Grupta özel besin öğeleri
`MealItem` ve `RecipeIngredient` modellerinde `extraNutrients` yok. Kayıtlı besinden gruba ya da tarife eklenen lif, sodyum gibi değerler günlük toplama girmez.

### B-15 Kilo kaydı
Kilo yalnızca bugüne yazılabiliyor, düzeltilip silinemiyordu; grafik günleri eşit aralıklı çiziyordu. Çözüldü: Ayarlar'da kilo geçmişi ekranı var, grafik takvim gününe göre çiziyor.

### B-16 Antrenman sekmesi
Ayar yalnızca ana ekrandaki etiketi gizliyordu, alt menüdeki sekme her zaman duruyordu. Çözüldü: sekme de gizleniyor, kayıtlar duruyor.

### B-17 Barkod hata mesajları
Open Food Facts'in 429 ve 5xx yanıtları "ürün bulunamadı" olarak gösteriliyor. Besin değeri metin olarak gelirse dönüşüm hatası "bağlantı hatası" oluyor (`open_food_facts_service.dart:54, 67-70, 139`).

### B-18 Görünmeyen uyarılar
Öğün grubundaki besin formunda "ürün bulunamadı" ve "bağlantı hatası" mesajları alttaki sayfada çıkıyor, açık pencere üstünü kapatıyor (`add_meal_group_screen.dart:485-498`).

### B-21 Güvenlik kopyaları
Yedek yüklemeden önce alınan güvenlik kopyası (`besin_before_restore_*.json`, uygulama belgeler klasörü) uygulama içinden açılamıyor ve eski kopyalar birikiyor.
- Çözüm (2026-12-23): kopyalar Ayarlar'da listeleniyor, paylaşılıyor ve geri yükleniyor; en yeni 3 kopya kalıyor.

## Düşük

### B-19 Küçük hatalar
Hepsi çözüldü (2026-12-23, P7; barkod maddesi P2, açılış hata ekranı P4).
- Kalori grafiğinin üst sınırı hedefin 1,3 katı; daha yüksek günler taşar (`stats_screen.dart:275-279`).
- Alfabetik kategori sıralaması Türkçe değil; ç, ş, ö, ü ile başlayanlar z'den sonra gelir.
- CSV'de özel besin öğeleri yok; dosyada BOM olmadığı için Excel Türkçe harfleri bozabilir.
- ~~Aynı adlı besin barkodsuz yeniden kaydedilirse eski barkodu silinir.~~ Çözüldü (2026-12-23, P2).
- Kaydet düğmesine hızlı iki dokunuş öğünü iki kez ekleyebilir.
- Kayıtlı egzersiz uzun basınca onaysız silinir.
- Antrenman listesinde ve egzersiz grafiğinde ağırlık tek ondalıkla gösterilir (61,25 kg -> 61,3). Kayıt doğrudur, yalnızca gösterim.
- Yaz saati kullanan ülkelerde gün hesabı (`Duration(days: 1)`) kayabilir, Türkiye'yi etkilemez.
- CSV paylaşım başlığı sabit Türkçe. (Açılış hata ekranı P4'te çözüldü.)

### B-20 Temizlik
P7'de yapıldı. Bilerek bırakılanlar: büyük ekran dosyalarının bölünmesi ve iki öğün ekranındaki barkod akışı (hata gösterimi ve doldurulan alanlar farklı). Aşağıdaki liste eski durumu anlatır.
- Kullanılmayan kod: `_FavoritesBar`, `_FavoriteChip`, iki adet `_FoodPickerSheet`, yalnızca Türkçe `displayName` uzantıları.
- Aynı kod birden çok yerde: `_formatNum` / `_formatQty` 8 dosyada, `_dateKey` 2 provider'da, sayı alanı ve barkod akışı 2 ekranda, su hedefi (2000 ml) 2 yerde sabit.
- Büyük dosyalar: `stats_screen` 1327, `dashboard_screen` 1170, `add_edit_meal_screen` 935, `settings_screen` 914 satır.
- `graphify-out/` için 240 önbellek dosyası repoda izleniyor.
- `README.md` ve `pubspec.yaml` açıklaması hâlâ Flutter şablonu.
- O gün widget testi yoktu. Artık form hatalarını (B-04, B-06, B-07, B-08, B-09) `test/screens/` altındaki testler yakalıyor.

### B-22 CSV Türkçe Excel'de bozuk açılıyor
CSV Türkçe Excel'de tek sütuna yığılıyor, ondalıklı sayılar tarihe dönebiliyor. Dosya her dilde virgülle ayrılıyor ve ondalıkta nokta kullanıyordu; Türkçe Excel noktalı virgül ve ondalık virgül bekler.
- Çözüm (2026-12-23): uygulama dili İngilizce değilse sütun ayırıcı `;`, ondalık ayırıcı `,`. İngilizcede biçim aynı kaldı (`services/csv_export.dart`).

### B-39 Pişirilen yemeğin malzemeleri son yenenlerde
Pişirdiklerim'den eklenen öğünlerin malzemeleri Son yenenler ve Sık yenenler'i dolduruyor, son miktarları da bozuyor. Tencereden alınan her porsiyon bütün malzemeleri (tuz, yağ gibi) küçük miktarlarla yeniden sayıyordu.
- Çözüm (2026-12-24): `Meal.cooked` dolu öğünler `FoodHistory`'de sayılmıyor (`FoodHistory.counts`). Günlükte yalnızca böyle öğünler varsa ve kütüphane boşsa "Besinlerimden seç" de çıkmıyor. Kayıt biçimi değişmedi.
- Sınır: yemeğe bağlantısı olmadan kopyalanan öğün (yemek silinmiş ya da kalan yetmiyor) sayılmaya devam eder.

## Gece taraması (2026-12-24, G2)

`lib/` altındaki bütün kod okundu. Çözülenlerin her biri önce `test/screens/bug_scan_test.dart` içinde başarısız testle gösterildi.

- **B-23** `add_edit_meal_screen.dart`: ekranda alanı olan özel besin öğeleri yalnızca kütüphaneden seçince yenileniyordu. Barkod ve AI da artık aynı yolu (`_setExtraNutrients`) kullanıyor. AI yolu ayrıca test edilmedi.
- **B-24** Arama başlarken eski barkodun üstüne yazılıyor, hata olunca boşaltılıyordu. Artık eski barkod geri geliyor.
- **B-25** `_recalculateStreak` 365 günle sınırlıydı. Döngü zaten kayıtsız ilk günde bitiyor.
- **B-26** Bozuk kategori atlanınca, eski yedekte ya da kategori silinirken uygulama kapanınca olabilir. Böyle besinler artık "Genel" altında.
- **B-27** Seçili gün takvimin aralığını genişletiyor.
- **B-28** Silme hatası artık "Kaydedilemedi. Hiçbir şey değişmedi." gösteriyor.
- **B-29** Yeniden çizme kararı tarihe ve hedefe bakmıyordu.
- **B-30** `Text` ve `fl_chart` yazıyı kendisi büyütüyor, kod bir kez daha büyütüyordu. Eksen payları da yazıyla birlikte büyüyor.
- **B-31** Ayarlar 0 hedefe izin vermiyor; yalnızca elle değiştirilmiş yedekte olur. Sıfıra bölme kaldırıldı.
- **B-32** Öğün, besin ve tarif yazılamazsa bellek geri alınıyor ve kullanıcı uyarılıyor. `addWater`, `updateWorkoutType`, `updateCheatDay`, `updateDefaultGoals`, kilo, kategori, egzersiz ve ayarlarda bu yok; ekran yeni değeri gösterir ama yeniden açılınca kaybolur. Ayrıca Android yazılamayan değeri bellekte tutuyor: ekran geri alınsa bile sonraki başarılı kayıt onu diske taşıyordu, yedeğe de giriyordu. Bu öğün ve besin kaydında da vardı. Çözüm (P13): `HARITA.md`, "Değişiklik kuralı".
- **B-33** `use_recipe_sheet.dart` toplam 0 ise eklemeye izin vermiyordu (su, sade çay gibi). Artık miktarı 0'dan büyük en az bir malzeme yeterli.
- **B-34** `_StreakBanner` animasyonu seri 0 iken (görünmezken) de tekrar ediyordu; ekran sürekli yeniden çiziliyordu. Artık yalnızca seri varken çalışıyor.
- **B-35** Seri sayısı değişince `_StreakBanner` ikinci bir ticker kuruyordu. Debug sürümde bu hata verip bütün Bugün ekranını bozuyor; release sürümde denetim kapalı olduğu için telefonda görülmez. Aynı ticker yeniden kullanılıyor. Emülatörde öğün taşırken bulundu.
- **B-36** 320 birim genişlik ve 1,6 kat yazıda taşan yerler: öğün satırının sağındaki kalori ve saat, Ayarlar'daki bölüm başlıkları ve kilo özeti, öğün grubunun toplam satırı. Alt menüde "İstatistikler" gibi uzun kelimeler ortadan bölünüyordu. `test/screens/layout_test.dart` bütün ekranları altı dilde bu koşulda geziyor.
- **B-37** Doğrulandı: `addSavedFood` aynı adlı besinin (büyük/küçük harf fark etmez) bütün değerlerini sormadan değiştiriyordu. Artık değerler farklıysa kaydetmeden önce onay isteniyor (`confirmReplaceFood`).
- **B-38** `foods_screen.dart` ad penceresinin metin denetleyicisi, pencere kapanma animasyonu bitmeden siliniyordu. Yalnızca debug sürümde görünür. P13 testlerinde bulundu.

Şüpheli, doğrulanmadı ya da bilinçli olabilir:
- En uzun seri, yanlış girilip silinen öğünden sonra düşmez.
- Yüzdeler her dilde Türkçe biçimde (`%85`).

## Bilinen sınırlar

- AI anahtarı (`X-App-Key`) uygulama dosyasından çıkarılabilir; kişisel kullanım için kabul edilebilir, herkese açık yayından önce gerçek kimlik doğrulama gerekir. Kaynak: `ai_proxy/README.md`.
- Otomatik yedek yalnızca Android'de var ve kullanıcı klasör seçince çalışır (P12). Klasör telefonun içindeyse telefon kaybolunca yedek de gider; ara sıra başka yere gönderilmeli. iOS'ta ve otomatik yedek kapalıyken veri yalnızca elle alınmış JSON yedeğinden döner.
