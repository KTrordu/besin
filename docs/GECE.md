# Gece çalışması, 2026-12-24

Dal: `gece-2026-12-24` (P12, `4b01e99` üzerinden). Push edilmedi, `main` değişmedi. Başlangıçta analyze temiz, 400 test geçiyordu.

Oturum kesilirse: aşağıdaki ilk "bitti" olmayan işten devam et.

Ortam: denemeler yalnızca geçici bir emülatörde (`gece`, API 36, `emulator-5582`) sahte veriyle yapıldı. Kayıtlı emülatörde yer kalmadığı için ona dokunulmadı. Gerçek telefon bağlı değildi.

## G1: Küçük düzeltmeler - bitti

- **Yedek kuralı:** en yeni 7 **gün** sayılıyor, her günün yalnızca son yedeği kalıyor. Az önce alınan yedek ve son 6 ayın son yedekleri duruyor.
- **Emülatör:** 60 gün, 360 öğün otomatik yedeklendi, veriler başka sahte kayıtlarla değiştirildi, "Geri Yükle (JSON)" ile yedek yüklendi. Günler, kilolar, hedefler, besinler ve kategoriler birebir aynı döndü. Aynı gün ikinci yedek alınınca klasörde yalnızca yenisi kaldı.
- **CI:** `actions/checkout@v7` (Node 24). `subosito/flutter-action@v2` zaten uyarı vermeyen sürümleri kullanıyor.
- **Karar:** aynı günün iki yedeği de dursun diyen iki eski test yeni kurala göre değiştirildi; ikisi de artık klasördeki dosyaları tek tek denetliyor.
- **Karar:** iOS akışındaki `checkout@v4` ve `upload-artifact@v4` kapsam dışı bırakıldı (B-12).
- **Denenmeyen:** CI akışı push edilmediği için GitHub'da çalışmadı.
- Test: analyze temiz, 402 test geçti. Commit: `fix: otomatik yedekte gün sayımı`.

## G2: Hata taraması - bitti

- `lib/` okundu, 11 yeni madde yazıldı (B-23 - B-33). 9'u önce başarısız testle gösterildi ve düzeltildi, 2'si (B-32, B-33) yalnızca yazıldı. Şüpheliler SORUNLAR.md'de ayrı listede.
- **Karar:** B-32 (yazılamayan su, hedef, kilo ve ayarlar) çok sayıda ekranı ilgilendirdiği için düzeltilmedi.
- **Denenmeyen:** B-23'ün AI yolu (test ortamında AI adresi tanımlı değil).
- Test: analyze temiz, 412 test geçti. Commit: `fix: gece taramasında bulunan hatalar`.

## G3: Su hedefi ve bardak boyu - bitti

- Ayarlar > Günlük Hedefler'de "Su (ml)" ve "Bardak (ml)" alanları, aynı "Hedefleri Kaydet" düğmesiyle kaydediliyor. Bugün kartı, istatistik ve metinler yeni değerleri kullanıyor.
- Yedeğe giriyor (`waterGoalMl`, `waterGlassMl`). Bu alanlar olmayan eski yedek yüklenince mevcut değerler kalıyor.
- **Karar:** hedef 100 - 10000, bardak 10 - 2000 ml, yalnızca tam sayı.
- **Karar:** su hedefi günlere kopyalanmıyor; değişince geçmiş günler de yeni hedefe göre sayılır. Gün başına saklamak kayıt biçimini değiştirirdi.
- Dar ekran ve büyük yazıda Bugün ekranındaki kalori, makro, su ve cheat day satırlarının taşması da düzeltildi.
- Yeni not: B-34 (seri animasyonu hiç durmuyor), düzeltilmedi.
- Test: analyze temiz, 419 test geçti. Commit: `feat: su hedefi ve bardak boyu`.

## G4: Öğünü başka güne taşı - bitti

- Öğün menüsünde "Taşı": takvim, taşıma, "Geri al" (6 saniye). İki gün tek `daily_logs` yazmasında kaydediliyor; yazma başarısızsa iki gün de eski haline dönüyor.
- Hedef günde aynı id (ya da o id'nin yarım kalmış düzenlemesi) varsa taşınan öğün yeni id alıyor. Geri alınca eski id'si ve listedeki yeri de dönüyor.
- Düzenleme taslağı öğünle birlikte gidiyor, geri alınca dönüyor.
- **Karar:** öğünün düzenleme formu açılınca "Geri al" bildirimi kapanıyor (kopyalamada da). Yoksa form açıkken öğün altından çekilebilirdi.
- **Bilinen sınır:** taslak ayrı anahtarda. Uygulama tam iki yazma arasında kapanırsa öğün doğru yerdedir, taslak eski günde "Yarım kalan" olarak görünür.
- Test: analyze temiz, 428 test geçti. Commit: `feat: öğünü başka güne taşı`.

## G5: Kilo eğilimi - bitti

- Kilo grafiğinde ölçümler (noktalar, ince çizgi) ve 7 günlük ortalama (kalın çizgi) var; üstte açıklama, dokununca iki değer de görünüyor.
- Ortalama, ölçüm yapılan her gün için o gün dahil son 7 takvim gününün ölçümlerinden hesaplanıyor. 7 günden uzun aradan sonra yeni ölçümle baştan başlıyor.
- **Karar:** ortalama yalnızca ölçüm günlerinde hesaplanıyor, aradaki günler düz çizgi.
- Test: analyze temiz, 434 test geçti. Commit: `feat: kiloda 7 günlük ortalama`.

## G6: Haftalık özet - bitti

- İstatistikler'in en üstünde kart: seçili hafta ile bir önceki hafta yan yana. Oklarla kayıt olan en eski haftaya kadar gidiliyor, geleceğe gidilmiyor.
- Satırlar: ortalama kalori, takip edilen makrolar, ortalama su, hedefe ulaşılan gün, kilo değişimi, antrenman günü (takip açıksa), ortalamaya giren gün sayısı. Ortalamaya nelerin katılmadığı kartın altında yazıyor.
- **Kararlar:**
  - Hedefe ulaşılan gün seri kuralını kullanır: cheat day sayılır, bugün hedef şimdiden tuttuysa o da sayılır.
  - Kilo değişimi: önceki haftanın son ölçümünden bu haftanın son ölçümüne. Önceki hafta ölçüm yoksa hafta içindeki ilk ve son ölçüm arası. İkisi de yoksa "–".
  - Antrenman günü: antrenman türü seçilmiş (dinlenme hariç) ya da egzersiz girilmiş gün.
- G5 denetiminde `startup_and_restore_test.dart` içindeki bir test yavaş makinede düştü: dosya işlemi için sabit 0,4 saniye bekliyordu. Artık sonucu bekliyor (en çok 1 dakika), beklentiler aynı.
- Test: analyze temiz, 446 test geçti. Commit: `feat: haftalık özet`.

## G7: Ana ekran widget'ı - bitti

- Kalan kalori (aşıldıysa "kcal fazla"), kalan protein (takip açıksa) ve su. Dar, geniş ve alçak düzen; açık ve koyu tema; altı dil. Dokununca uygulama açılıyor, widget hiçbir kaydı değiştirmiyor.
- Uygulama her değişiklikten sonra küçük bir özet gönderiyor (`services/today_widget.dart`). Android bunu ayrı bir dosyada tutuyor (`shared_prefs/today_widget.xml`), kayıtlarda ve yedekte izi yok. Gönderilemezse asıl kayıt etkilenmiyor, sonraki değişiklikte yeniden deneniyor.
- Özetin tarihi bugün değilse varsayılan hedefler ve 0 su gösteriliyor. Gece yarısı (telefonu uyandırmadan, en geç 10 dakika içinde), saat / saat dilimi değişince ve telefon yeniden başlayınca yenileniyor.
- **Kararlar:** uygulama güncellemeden sonra hiç açılmadıysa rakam yerine "–" görünür. Widget dili telefonun / uygulamanın Android dil ayarını izler. Hedef aşılırsa protein 0 g görünür.
- Emülatörde denenen: dar ve geniş boy, açık ve koyu tema, 1,7 kat yazı tipi, dokunma, su ekleme, öğün silme ve taşıma, gün değişimi (saat dilimiyle). G4'ün taşıma ve geri alma adımları da burada denendi.
- Son sürümle hedef değişimi, su hedefi ve bardak boyu (G3) da emülatörde denendi.
- **Emülatörde denenmeyen:** yedek yükleme sonrası güncelleme (testle denendi), tek satır yükseklik (Pixel ana ekranı buna izin vermedi; aynı düzen büyük yazı tipiyle görüldü), gerçek gece yarısı (alarmın kurulduğu görüldü), Samsung gibi başka ana ekranlar.
- Test: analyze temiz, 453 test geçti. Commit: `feat: ana ekran widget'ı`.

## Ek: B-34 ve B-35

- Emülatörde öğün taşıyıp geri alınca Bugün ekranı kırmızı hataya düştü. Neden taşıma değil: seri sayısı her değiştiğinde olan, `main`'de de bulunan bir hata (B-35). Yalnızca debug sürümde görünür. Önce testle gösterildi, sonra düzeltildi. Aynı yerdeki B-34 de kapandı.
- Test: analyze temiz, 454 test geçti. Commit: `fix: seri değişince Bugün ekranı`.

## G8: Veritabanı ölçümü - bitti

- Sonuç ve plan `docs/VERITABANI.md` içinde: SQLite şimdilik gerekli değil. 1 yılda öğün ekleme 30 ms, 5 yılda 149 ms (emülatör, profile sürüm).
- Betikler `tool/olcum/`: `sahte_veri.py`, `olcum.dart`, `olcum.py`. Uygulama kodu değişmedi, paket eklenmedi.
- **Karar:** ilk iki ölçüm bilgisayar meşgulken tutarsız çıktı, kullanılmadı; ısınmış okuma ölçümü eklenip hepsi yeniden ölçüldü.
- **Denenmeyen:** gerçek telefon; yedeğin klasöre yazılma süresi.
- Test: `lib/` ve `test/` bu commit'te değişmedi, 454 test geçerli. analyze `tool/` için temiz. Commit: `docs: veritabanı ölçümü`.

## Zaman kalırsa - bitti

- Emülatörde 320 birim genişlik, 1,5 kat yazı, koyu tema ve Almanca ile beş sekme, öğün ve besin ekleme formu gezildi. Sonra normal boy, açık tema ve Türkçeyle yeniden bakıldı; normal görünüm değişmedi.
- Düzeltilenler (B-36): öğün satırındaki kalori ve saat, Ayarlar başlıkları ve kilo özeti, öğün grubunun toplam satırı, alt menüde bölünen kelimeler, haftalık özet kartı, pasta grafiğinin açıklaması, üst üste binen eksen yazıları, "Prot..." diye kesilen makro ve su alanları, soldan taşan "Lebensmittel hinzufügen" düğmesi.
- Yeni `test/screens/layout_test.dart`: 12 ekranı altı dilde, dar ekran ve 1,6 kat yazıyla kaydırarak geziyor.
- `main`'e göre bütün fark yeniden okundu. Bulunan: widget'ın yarım saatlik yenilemesi telefonu uyandırıyordu, kapatıldı (gece yarısı alarmı yeterli).
- Bırakılanlar: çok uzun Almanca kelimeler ("Kategorienreihenfolge") büyük yazıda listede hâlâ bölünüyor; uzun başlık ve alan adları "..." ile kesiliyor. Antrenman egzersiz istatistikleri, tarif ve kilo geçmişi ekranları emülatörde değil, yalnızca yerleşim testinde gezildi.
- Debug APK derleniyor (x64). Release APK derlenmedi.
- Test: analyze temiz, 462 test geçti, dosyalar tek tek çalıştırılarak. Commit: `fix: dar ekran ve büyük yazı`.
