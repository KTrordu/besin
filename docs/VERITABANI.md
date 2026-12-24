# Veritabanı ölçümü ve SQLite kararı (B-11)

Ölçüm tarihi: 24 Aralık 2026. Uygulama kodu değiştirilmedi, SQLite'a geçilmedi, paket eklenmedi.

## Kısa sonuç

- **SQLite şimdilik gerekli değil.** Bir yıllık kayıtla (günde 6 öğün) öğün ve su ekleme emülatörde yaklaşık 30 ms sürüyor, fark edilmez.
- Süreler kayıtla **doğrusal** büyüyor: her yıl, her yazmaya yaklaşık 30 ms ekliyor. Çünkü en küçük değişiklikte bütün günler yeniden yazılıyor.
- Telefon emülatörden yavaş olabilir. Karar için sınır: **telefonda su ekleme gözle görülür takılırsa ya da kayıt 2 yılı geçerse** konu yeniden açılmalı.

## Ölçümler

Emülatör: Android 16 (API 36), x86_64, profile sürüm. Milisaniye, ortanca (parantezde en yüksek). Her satır 3 çalıştırma, çalıştırma başına 15 yineleme; soğuk açılış yalnızca 3 ölçüm.

| Kayıt | Dosya | Soğuk açılışta okuma | Isınmış okuma | Öğün ekleme | Su ekleme | Yedek hazırlama | Yedek boyutu |
|---|---|---|---|---|---|---|---|
| 1 gün | 6 KB | 604 (633) | 1 (23) | 3 (7) | 3 (5) | 1 (4) | 13 KB |
| 1 yıl | 1,0 MB | 1192 (1579) | 19 (32) | 30 (55) | 32 (45) | 30 (222) | 1,0 MB |
| 3 yıl | 3,0 MB | 1406 (1409) | 64 (95) | 79 (133) | 94 (116) | 85 (108) | 3,1 MB |
| 5 yıl | 4,9 MB | 1602 (1776) | 120 (516) | 149 (301) | 163 (204) | 153 (178) | 5,2 MB |

Arayüzün donduğu en uzun süre (ortanca; bir kare 16 ms):

| Kayıt | Okuma | Öğün ekleme | Su ekleme | Yedek |
|---|---|---|---|---|
| 1 gün | 4 | 4 | 3 | 3 |
| 1 yıl | 20 | 13 | 13 | 7 |
| 3 yıl | 60 | 38 | 37 | 10 |
| 5 yıl | 111 | 73 | 70 | 13 |

Nasıl okunmalı:

- "Öğün / su ekleme" diske yazılana kadar geçen süredir. Donma yalnızca bunun JSON'a çevirme kısmıdır; disk yazması arka plandadır.
- 1 yılda donma bir karenin altında, 3 yılda 2-3 kare, 5 yılda 4-5 kare. Yani bugün sorun yok, 3 yıldan sonra hafif takılma beklenir.
- Soğuk açılış süresi uygulamanın kendi başlangıcını da içerir (boş kayıtla bile 0,6 saniye). Kayıtların payı 5 yılda yaklaşık 1 saniye.
- Yedek hazırlama arka planda yapıldığı için arayüzü dondurmuyor. Klasöre yazma süresi ölçülmedi.
- **Sınırlar:** yalnızca emülatörde ölçüldü. Telefonun gerçek süreleri bilinmiyor; bellek ve işlemci farkı yüzünden birkaç kat yavaş çıkabilir. Bilgisayar meşgulken yapılan ilk iki ölçüm 2-20 kat yüksek ve tutarsızdı, kullanılmadı.

Yineleme:

```
flutter build apk --profile --target-platform android-x64 -t tool/olcum/olcum.dart
adb -s emulator-XXXX install -r build/app/outputs/flutter-apk/app-profile.apk
python tool/olcum/olcum.py emulator-XXXX --yil 0 1 3 5 --tekrar 3
```

Betikler `tool/olcum/` altında, yalnızca sahte veri kullanır ve yalnızca `emulator-` ile başlayan cihazda çalışır. **Emülatördeki uygulamanın kayıtlarının üzerine yazar.**

## Önce denenebilecek küçük adımlar

SQLite'tan önce, daha az riskle:

1. JSON'a çevirmeyi arka plana almak (`compute`): donmayı azaltır, kayıt biçimi değişmez. Art arda yazmaların sırası korunmalı.
2. Günleri yıllara bölmek (`daily_logs_2026` gibi): her yazma yalnızca o yılı yazar, süre 1 yıllık düzeyde kalır. **Kayıt biçimi değişir**, bu yüzden bu gece yapılmadı; geçiş ve geri dönüş planı ister.

Öneri: sınır aşılırsa önce 1, yetmezse 2 ya da SQLite.

## SQLite'a geçilirse

### Plan

1. Paket seçimi (`sqflite` ya da `drift`) ayrı karar. Yedek biçimi (JSON, sürüm 2) **değişmez**: eski yedekler yüklenir, yeni yedek eski sürümde de açılır.
2. Depolama zaten tek yerde (`StorageService`); provider'lar değişmeden altı değiştirilir. Yalnızca günler, öğünler, kilolar ve antrenmanlar taşınır; ayarlar `shared_preferences` içinde kalır.
3. İlk açılışta geçiş: güvenlik kopyası al → tek işlemde (transaction) tabloya yaz → geri oku ve eskisiyle gün gün, öğün öğün karşılaştır → yalnızca eşitse "geçildi" işareti koy.
4. Eski JSON silinmez. En az iki sürüm boyunca dokunulmadan durur.
5. Geçiş ayrı bir sürümde çıkar, başka özellikle karıştırılmaz.

### Geri dönüş

- Geçiş yarıda kalırsa ya da karşılaştırma tutmazsa: işaret konmaz, yarım veritabanı silinir, uygulama eski JSON ile açılır.
- Geçişten sonra sorun çıkarsa: Ayarlar'dan alınan JSON yedeği eski sürüme yüklenir. Yalnızca eski JSON'a dönülürse **geçişten sonraki kayıtlar kaybolur**, bu yüzden önce yedek alınmalı.

### Riskler

| Risk | Önlem |
|---|---|
| Geçişte kayıt kaybı | Güvenlik kopyası, tek işlem, birebir karşılaştırma, eski JSON'un saklanması |
| Okunamayan eski kayıtlar | Şimdiki "atla ve say" davranışı korunmalı, ham hali saklanmalı |
| `WorkoutType` / `MealType` sıra numaraları | Aynı numaralar yazılmalı, yeni değer yalnızca sona |
| `Meal` toplam, `MealItem` 1 porsiyon | Sütun adlarında belirtilmeli, testle korunmalı |
| Yarış durumu: geçiş sırasında kayıt | Geçiş bitmeden arayüz açılmamalı |
| Yedek ve otomatik yedek | Yedek üretimi veritabanından okumaya geçer, aynı JSON'u verdiği testle gösterilmeli |
| Yeni paket ve yerel kod | iOS derlemesi ve APK boyutu yeniden denetlenmeli |
